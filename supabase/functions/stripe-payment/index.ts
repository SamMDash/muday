import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.39.7";
import Stripe from "https://esm.sh/stripe@14.18.0?target=deno";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, stripe-signature",
};

const jsonResponse = (body: Record<string, unknown>, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });

// Supported currencies for Stripe processing
const STRIPE_SUPPORTED_CURRENCIES = new Set(["usd", "eur", "gbp", "cad"]);

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return jsonResponse({ error: "Method not allowed." }, 405);
  }

  try {
    // Product payments remain disabled until MUDAY explicitly enables them.
    // Signed webhooks are still allowed through so existing transactions can
    // be reconciled if the feature is disabled after launch.
    const isWebhookRequest = req.headers.has("stripe-signature");
    const productPaymentsEnabled =
      Deno.env.get("PRODUCT_PAYMENTS_ENABLED")?.trim().toLowerCase() === "true";
    const stripeEnabled =
      Deno.env.get("STRIPE_ENABLED")?.trim().toLowerCase() === "true";

    if (!isWebhookRequest && (!productPaymentsEnabled || !stripeEnabled)) {
      return jsonResponse({
        error: "Online product payments are currently disabled.",
        code: "PRODUCT_PAYMENTS_DISABLED",
      }, 503);
    }

    const stripeKey = Deno.env.get("STRIPE_SECRET_KEY");
    if (!stripeKey) {
      console.error("STRIPE_SECRET_KEY is not configured.");
      return jsonResponse({ error: "Stripe gateway is not configured on this server." }, 503);
    }

    const stripe = new Stripe(stripeKey, {
      apiVersion: "2023-10-16",
      httpClient: Stripe.createFetchHttpClient(),
    });

    const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
    const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";

    if (!supabaseUrl || !serviceRoleKey) {
      return jsonResponse({ error: "Server database configuration error." }, 500);
    }

    const serviceClient = createClient(supabaseUrl, serviceRoleKey, {
      auth: { autoRefreshToken: false, persistSession: false },
    });

    // =========================================================================
    // WEBHOOK HANDLING: Signed, Idempotent Webhook Processing
    // =========================================================================
    const stripeSignature = req.headers.get("stripe-signature");
    const webhookSecret = Deno.env.get("STRIPE_WEBHOOK_SECRET");

    if (stripeSignature && !webhookSecret) {
      return jsonResponse({
        error: "Stripe webhook verification is not configured.",
        code: "STRIPE_WEBHOOK_UNCONFIGURED",
      }, 503);
    }

    if (stripeSignature && webhookSecret) {
      const rawBody = await req.text();
      let event: Stripe.Event;

      try {
        event = await stripe.webhooks.constructEventAsync(
          rawBody,
          stripeSignature,
          webhookSecret,
        );
      } catch (err) {
        console.error("Webhook signature verification failed:", err);
        return jsonResponse(
          { error: `Webhook signature verification failed: ${err instanceof Error ? err.message : String(err)}` },
          400,
        );
      }

      if (event.type === "payment_intent.succeeded") {
        const paymentIntent = event.data.object as Stripe.PaymentIntent;
        const orderId = paymentIntent.metadata?.orderId;
        const userId = paymentIntent.metadata?.userId;
        const currency = paymentIntent.currency;
        const amount = paymentIntent.amount / 100;

        // Finding B: A successful payment without orderId must NOT be silently acknowledged as fulfilled
        if (!orderId || typeof orderId !== "string" || orderId.trim() === "") {
          console.error(
            `Webhook error: payment_intent.succeeded event ${event.id} (PI: ${paymentIntent.id}) is missing mandatory metadata.orderId. Payment cannot be fulfilled without an associated physical product order.`,
          );

          // Durably record reconciliation record before returning response
          const { data: recData, error: recError } = await serviceClient.rpc(
            "record_stripe_reconciliation_event",
            {
              p_event_id: event.id,
              p_event_type: event.type,
              p_stripe_object_id: paymentIntent.id,
              p_order_id: null,
              p_user_id: userId || null,
              p_amount: amount,
              p_currency: currency,
              p_failure_reason: `Missing mandatory metadata.orderId for PaymentIntent ${paymentIntent.id}`,
              p_diagnostic_data: {
                paymentIntentId: paymentIntent.id,
                amount,
                currency,
                metadataKeys: Object.keys(paymentIntent.metadata || {}),
                missingField: "orderId",
              },
            },
          );

          if (recError) {
            console.error("CRITICAL: Failed to durably record Stripe reconciliation event:", recError);
            return jsonResponse(
              {
                error: "Failed to persist reconciliation state for missing orderId. Webhook delivery will be retried.",
                paymentIntentId: paymentIntent.id,
              },
              500,
            );
          }

          return jsonResponse(
            {
              error: `Missing orderId metadata for successful PaymentIntent ${paymentIntent.id}. Physical product order reconciliation required.`,
              paymentIntentId: paymentIntent.id,
              reconciliationId: recData?.reconciliation_id,
              requiresReconciliation: true,
            },
            400,
          );
        }

        // Finding A: Purchaser identity must be strictly verified
        if (!userId || typeof userId !== "string" || userId.trim() === "") {
          console.error(
            `Webhook error: payment_intent.succeeded event ${event.id} (PI: ${paymentIntent.id}) is missing mandatory metadata.userId. Purchaser identity cannot be verified.`,
          );

          // Durably record reconciliation record before returning response
          const { data: recData, error: recError } = await serviceClient.rpc(
            "record_stripe_reconciliation_event",
            {
              p_event_id: event.id,
              p_event_type: event.type,
              p_stripe_object_id: paymentIntent.id,
              p_order_id: orderId,
              p_user_id: null,
              p_amount: amount,
              p_currency: currency,
              p_failure_reason: `Missing mandatory metadata.userId for PaymentIntent ${paymentIntent.id}`,
              p_diagnostic_data: {
                paymentIntentId: paymentIntent.id,
                orderId,
                amount,
                currency,
                metadataKeys: Object.keys(paymentIntent.metadata || {}),
                missingField: "userId",
              },
            },
          );

          if (recError) {
            console.error("CRITICAL: Failed to durably record Stripe reconciliation event:", recError);
            return jsonResponse(
              {
                error: "Failed to persist reconciliation state for missing userId. Webhook delivery will be retried.",
                paymentIntentId: paymentIntent.id,
              },
              500,
            );
          }

          return jsonResponse(
            {
              error: `Missing userId metadata for successful PaymentIntent ${paymentIntent.id}. Purchaser identity verification required.`,
              paymentIntentId: paymentIntent.id,
              reconciliationId: recData?.reconciliation_id,
              requiresReconciliation: true,
            },
            400,
          );
        }

        console.log(`Processing Stripe webhook event ${event.id} for order ${orderId} (User: ${userId}).`);
        // Transactional event deduplication and fulfillment in a single PostgreSQL function
        const { data: eventResult, error: fulfillError } = await serviceClient.rpc(
          "record_and_fulfill_stripe_event",
          {
            p_event_id: event.id,
            p_event_type: event.type,
            p_order_id: orderId,
            p_payment_intent_id: paymentIntent.id,
            p_payment_method: "card",
            p_amount: amount,
            p_currency: currency,
            p_user_id: userId,
          },
        );

        if (fulfillError) {
          console.error("Webhook record_and_fulfill_stripe_event failed:", fulfillError);

          // Durably persist reconciliation record for fulfillment failures (stock, mismatch, etc.)
          const { data: recData, error: recError } = await serviceClient.rpc(
            "record_stripe_reconciliation_event",
            {
              p_event_id: event.id,
              p_event_type: event.type,
              p_stripe_object_id: paymentIntent.id,
              p_order_id: orderId,
              p_user_id: userId,
              p_amount: amount,
              p_currency: currency,
              p_failure_reason: `Order fulfillment failed: ${fulfillError.message}`,
              p_diagnostic_data: {
                paymentIntentId: paymentIntent.id,
                orderId,
                userId,
                amount,
                currency,
                errorMessage: fulfillError.message,
              },
            },
          );

          if (recError) {
            console.error("CRITICAL: Failed to persist reconciliation record for fulfillment error:", recError);
          }

          return jsonResponse(
            {
              error: `Order fulfillment failed: ${fulfillError.message}`,
              reconciliationId: recData?.reconciliation_id,
              requiresReconciliation: true,
            },
            500,
          );
        }

        if (eventResult?.duplicate) {
          console.log(`Webhook event ${event.id} was already processed previously.`);
          return jsonResponse({ received: true, duplicate: true }, 200);
        }

        return jsonResponse({ received: true, fulfilled: true, orderId }, 200);
      }

      return jsonResponse({ received: true }, 200);
    }

    // =========================================================================
    // API ACTIONS: create-payment-intent, confirm-payment
    // =========================================================================
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return jsonResponse({ error: "Missing authorization header." }, 401);
    }

    const userClient = createClient(supabaseUrl, supabaseAnonKey, {
      global: { headers: { Authorization: authHeader } },
    });

    const {
      data: { user },
      error: authError,
    } = await userClient.auth.getUser();

    if (authError || !user) {
      return jsonResponse({ error: "Unauthorized." }, 401);
    }

    const body = await req.json().catch(() => ({}));
    const { action, orderId, paymentIntentId } = body;

    if (!orderId || typeof orderId !== "string") {
      return jsonResponse({ error: "Missing or invalid orderId." }, 400);
    }

    // 1. Fetch authoritative order from database
    const { data: order, error: orderError } = await serviceClient
      .from("orders")
      .select("*")
      .eq("id", orderId)
      .maybeSingle();

    if (orderError || !order) {
      return jsonResponse({ error: "Order not found." }, 404);
    }

    // 2. Ownership verification
    if (order.user_id !== user.id) {
      return jsonResponse({ error: "Forbidden: You do not own this order." }, 403);
    }

    // =========================================================================
    // ACTION: create-checkout-session (Next.js web hosted checkout)
    // =========================================================================
    if (action === "create-checkout-session") {
      if (order.payment_method !== "card") {
        return jsonResponse({ error: "This order was not created for card payment." }, 400);
      }
      if (order.is_paid === true) {
        return jsonResponse({ error: "Order has already been paid." }, 400);
      }
      if (order.status === "cancelled") {
        return jsonResponse({ error: "Cannot process payment for a cancelled order." }, 400);
      }

      const orderCurrency = (order.currency ?? "ETB").toLowerCase();
      if (!STRIPE_SUPPORTED_CURRENCIES.has(orderCurrency)) {
        return jsonResponse({
          error: `Currency ${orderCurrency.toUpperCase()} is not supported for international card checkout.`,
          code: "UNSUPPORTED_CURRENCY",
        }, 400);
      }

      const authoritativeTotal = Number(order.total_price);
      if (!Number.isFinite(authoritativeTotal) || authoritativeTotal <= 0) {
        return jsonResponse({ error: "Invalid order total in database." }, 400);
      }

      const amountInCents = Math.round(authoritativeTotal * 100);
      const appBaseUrl = Deno.env.get("APP_BASE_URL")?.trim();
      if (!appBaseUrl) {
        return jsonResponse({
          error: "APP_BASE_URL is not configured for hosted checkout.",
          code: "STRIPE_WEB_CHECKOUT_UNCONFIGURED",
        }, 503);
      }

      let baseUrl: URL;
      try {
        baseUrl = new URL(appBaseUrl);
        if (
          baseUrl.protocol !== "https:" &&
          !(baseUrl.protocol === "http:" && baseUrl.hostname === "localhost")
        ) {
          throw new Error("APP_BASE_URL must use HTTPS.");
        }
      } catch (_) {
        return jsonResponse({ error: "APP_BASE_URL must be a valid HTTPS URL." }, 500);
      }

      // Reuse an open session to avoid creating multiple checkout attempts.
      const existingPaymentResult = order.payment_result as Record<string, unknown> | null;
      const existingSessionId = existingPaymentResult?.checkoutSessionId;
      if (typeof existingSessionId === "string" && existingSessionId.startsWith("cs_")) {
        try {
          const existingSession = await stripe.checkout.sessions.retrieve(existingSessionId);
          if (existingSession.status === "open" && existingSession.url) {
            return jsonResponse({
              url: existingSession.url,
              checkoutSessionId: existingSession.id,
              reused: true,
            }, 200);
          }
          if (existingSession.status === "complete" || existingSession.payment_status === "paid") {
            return jsonResponse({
              error: "A checkout session has already completed. Wait for server confirmation before retrying.",
              code: "CHECKOUT_ALREADY_COMPLETED",
              checkoutSessionId: existingSession.id,
            }, 409);
          }
          if (existingSession.status !== "expired") {
            return jsonResponse({
              error: "The previous checkout session is not confirmed expired. No replacement session was created.",
              code: "CHECKOUT_SESSION_STATE_UNRESOLVED",
              checkoutSessionId: existingSession.id,
            }, 409);
          }
        } catch (error) {
          console.error("Could not verify the existing Checkout Session; refusing to create another:", error);
          return jsonResponse({
            error: "The previous checkout session could not be verified. Retry later; no replacement session was created.",
            code: "EXISTING_CHECKOUT_SESSION_UNVERIFIABLE",
          }, 503);
        }
      }

      const previousCheckoutAttempt = Number(existingPaymentResult?.checkoutAttempt ?? 0);
      const checkoutAttempt =
        (Number.isFinite(previousCheckoutAttempt) ? Math.max(0, previousCheckoutAttempt) : 0) + 1;
      const session = await stripe.checkout.sessions.create(
        {
          mode: "payment",
          payment_method_types: ["card"],
          line_items: [{
            quantity: 1,
            price_data: {
              currency: orderCurrency,
              unit_amount: amountInCents,
              product_data: {
                name: `MUDAY order #${order.id.slice(0, 8)}`,
                description: "Physical goods order placed on MUDAY.",
              },
            },
          }],
          metadata: {
            orderId: order.id,
            userId: user.id,
          },
          payment_intent_data: {
            metadata: {
              orderId: order.id,
              userId: user.id,
              authoritativeAmount: String(authoritativeTotal),
              currency: orderCurrency,
            },
          },
          success_url: `${baseUrl.origin}/orders/${order.id}?payment=success&session_id={CHECKOUT_SESSION_ID}`,
          cancel_url: `${baseUrl.origin}/orders/${order.id}?payment=cancelled`,
        },
        {
          idempotencyKey: `create_checkout_${order.id}_${amountInCents}_${checkoutAttempt}`,
        },
      );

      if (!session.url) {
        return jsonResponse({ error: "Stripe did not return a hosted checkout URL." }, 502);
      }

      // Do not use the Checkout Session ID as payment_result.id: the database
      // fulfillment RPC reserves that field for the verified PaymentIntent ID.
      const { error: saveSessionError } = await serviceClient
        .from("orders")
        .update({
          payment_result: {
            ...(existingPaymentResult ?? {}),
            checkoutSessionId: session.id,
            checkoutAttempt,
            status: session.status,
            amount: authoritativeTotal,
            currency: orderCurrency,
          },
        })
        .eq("id", order.id)
        .eq("user_id", user.id);

      if (saveSessionError) {
        console.error("Failed to persist Stripe Checkout session:", saveSessionError);
        return jsonResponse({ error: "Could not save checkout session details." }, 500);
      }

      return jsonResponse({
        url: session.url,
        checkoutSessionId: session.id,
        amount: authoritativeTotal,
        currency: orderCurrency,
      }, 200);
    }

    // =========================================================================
    // ACTION: create-payment-intent
    // =========================================================================
    if (action === "create-payment-intent") {
      if (order.payment_method !== "card") {
        return jsonResponse({ error: "This order was not created for card payment." }, 400);
      }
      if (order.is_paid === true) {
        return jsonResponse({ error: "Order has already been paid." }, 400);
      }

      if (order.status === "cancelled") {
        return jsonResponse({ error: "Cannot process payment for a cancelled order." }, 400);
      }

      // 3. Currency Validation
      const orderCurrency = (order.currency ?? "ETB").toLowerCase();

      if (orderCurrency === "etb") {
        return jsonResponse(
          {
            error:
              "Currency ETB (Ethiopian Birr) is not directly supported by Stripe card processing. " +
              "Domestic orders must be paid via domestic gateways (e.g. Telebirr/CBE) or converted via an approved forex rate.",
            code: "UNSUPPORTED_CURRENCY",
          },
          400,
        );
      }

      if (!STRIPE_SUPPORTED_CURRENCIES.has(orderCurrency)) {
        return jsonResponse(
          {
            error: `Currency ${orderCurrency.toUpperCase()} is not supported by the payment gateway.`,
            code: "UNSUPPORTED_CURRENCY",
          },
          400,
        );
      }

      // 4. Compute authoritative total from order record (client amount is never trusted)
      const authoritativeTotal = Number(order.total_price);
      if (isNaN(authoritativeTotal) || authoritativeTotal <= 0) {
        return jsonResponse({ error: "Invalid order total in database." }, 400);
      }

      const amountInCents = Math.round(authoritativeTotal * 100);

      // 5. Prevent duplicate charges: never create a replacement until the previous
      // PaymentIntent has been authoritatively retrieved and confirmed canceled.
      const existingPaymentResult = order.payment_result as Record<string, unknown> | null;
      if (existingPaymentResult?.id && typeof existingPaymentResult.id === "string") {
        let existingPi: Stripe.PaymentIntent;
        try {
          existingPi = await stripe.paymentIntents.retrieve(existingPaymentResult.id);
        } catch (error) {
          console.error("Could not verify the existing PaymentIntent; refusing to create another:", error);
          return jsonResponse({
            error: "The previous payment attempt could not be verified. Retry confirmation or contact support; no replacement payment was created.",
            code: "EXISTING_PAYMENT_INTENT_UNVERIFIABLE",
          }, 503);
        }

        const matchesOrder =
          existingPi.amount === amountInCents &&
          existingPi.currency.toLowerCase() === orderCurrency &&
          existingPi.metadata?.orderId === order.id &&
          existingPi.metadata?.userId === user.id;

        if (!matchesOrder) {
          return jsonResponse({
            error: "The existing payment attempt does not match this order. A replacement was blocked for manual review.",
            code: "EXISTING_PAYMENT_INTENT_MISMATCH",
          }, 409);
        }

        const reusableStatuses = new Set([
          "requires_payment_method",
          "requires_confirmation",
          "requires_action",
        ]);
        if (reusableStatuses.has(existingPi.status)) {
          if (!existingPi.client_secret) {
            return jsonResponse({
              error: "The existing payment attempt cannot be resumed safely. No replacement payment was created.",
              code: "EXISTING_PAYMENT_INTENT_NOT_RESUMABLE",
            }, 409);
          }
          return jsonResponse({
            clientSecret: existingPi.client_secret,
            paymentIntentId: existingPi.id,
            amount: authoritativeTotal,
            currency: orderCurrency,
            reused: true,
          }, 200);
        }

        if (existingPi.status !== "canceled") {
          // In particular, succeeded/processing/requires_capture must never
          // produce another charge while webhook or manual confirmation catches up.
          return jsonResponse({
            error: "A previous payment attempt is not canceled. Wait for its confirmation or contact support; no second payment was created.",
            code: "PAYMENT_CONFIRMATION_PENDING",
            paymentIntentId: existingPi.id,
            paymentStatus: existingPi.status,
          }, 409);
        }
        // A confirmed canceled PaymentIntent is the only state that permits a new attempt.
      }

      // 6. Create PaymentIntent strictly bound to this order, user, and currency.
      // The attempt counter allows a new intent after a previous one is canceled
      // while keeping retries of the same request idempotent.
      const previousPaymentAttempt = Number(existingPaymentResult?.paymentAttempt ?? 0);
      const paymentAttempt =
        (Number.isFinite(previousPaymentAttempt) ? Math.max(0, previousPaymentAttempt) : 0) + 1;
      const idempotencyKey = `create_pi_${order.id}_${amountInCents}_${paymentAttempt}`;
      const paymentIntent = await stripe.paymentIntents.create(
        {
          amount: amountInCents,
          currency: orderCurrency,
          metadata: {
            userId: user.id,
            orderId: order.id,
            authoritativeAmount: String(authoritativeTotal),
            currency: orderCurrency,
          },
        },
        {
          idempotencyKey,
        },
      );

      // Save pending PaymentIntent ID to order payment_result (do not ignore errors)
      const { error: saveError } = await serviceClient
        .from("orders")
        .update({
          payment_result: {
            id: paymentIntent.id,
            paymentAttempt,
            status: paymentIntent.status,
            amount: paymentIntent.amount,
            currency: paymentIntent.currency,
          },
        })
        .eq("id", order.id);

      if (saveError) {
        console.error("Failed to persist PaymentIntent details to order:", saveError);
        return jsonResponse({ error: "Failed to persist payment details to order." }, 500);
      }

      return jsonResponse({
        clientSecret: paymentIntent.client_secret,
        paymentIntentId: paymentIntent.id,
        amount: authoritativeTotal,
        currency: orderCurrency,
      }, 200);
    }

    // =========================================================================
    // ACTION: confirm-payment
    // =========================================================================
    if (action === "confirm-payment") {
      if (order.payment_method !== "card") {
        return jsonResponse({ error: "This order was not created for card payment." }, 400);
      }
      if (!paymentIntentId || typeof paymentIntentId !== "string") {
        return jsonResponse({ error: "Missing paymentIntentId." }, 400);
      }

      // Idempotency: if already paid, return success immediately
      if (order.is_paid === true) {
        return jsonResponse({ success: true, order, message: "Order is already confirmed." }, 200);
      }

      // A mobile PaymentIntent must be the exact attempt saved for this order.
      // Metadata alone is not sufficient to authorize a different provider transaction.
      const savedPaymentResult = order.payment_result as Record<string, unknown> | null;
      if (savedPaymentResult?.id !== paymentIntentId) {
        return jsonResponse({
          error: "PaymentIntent does not match the payment attempt saved for this order.",
        }, 403);
      }

      // Retrieve authoritative status directly from Stripe
      const paymentIntent = await stripe.paymentIntents.retrieve(paymentIntentId);

      // Security validations: metadata bindings
      if (paymentIntent.metadata?.orderId !== orderId) {
        return jsonResponse({
          error: "Security validation failed: PaymentIntent is not bound to this order.",
        }, 400);
      }

      if (paymentIntent.metadata?.userId !== user.id) {
        return jsonResponse({
          error: "Security validation failed: PaymentIntent user mismatch.",
        }, 403);
      }

      // Amount verification: paid amount must match order total
      const expectedCents = Math.round(Number(order.total_price) * 100);
      if (paymentIntent.amount !== expectedCents) {
        return jsonResponse({
          error: "Security validation failed: Paid amount does not match order total in database.",
        }, 400);
      }

      // Currency verification: paid currency must match order currency
      const expectedCurrency = (order.currency ?? "USD").toLowerCase();
      if (paymentIntent.currency.toLowerCase() !== expectedCurrency) {
        return jsonResponse({
          error: "Security validation failed: Paid currency does not match order currency.",
        }, 400);
      }

      // Status check
      if (paymentIntent.status === "succeeded") {
        // Atomic fulfillment via PostgreSQL RPC function: decrements inventory and updates status safely
        const { error: fulfillError } = await serviceClient.rpc("fulfill_order", {
          p_order_id: orderId,
          p_payment_intent_id: paymentIntent.id,
          p_payment_method: "card",
          p_amount: paymentIntent.amount / 100,
          p_currency: paymentIntent.currency,
          p_user_id: user.id,
        });

        if (fulfillError) {
          console.error("fulfill_order RPC error:", fulfillError);
          return jsonResponse({ error: fulfillError.message ?? "Failed to fulfill order." }, 400);
        }

        // Fetch refreshed order
        const { data: updatedOrder } = await serviceClient
          .from("orders")
          .select("*")
          .eq("id", orderId)
          .single();

        // Create user notification
        try {
          await serviceClient.from("notifications").insert({
            user_id: user.id,
            title: "Payment Confirmed",
            body: `Your payment for order #${orderId.slice(0, 8)} has been confirmed.`,
            type: "payment",
            data: { orderId, status: "processing" },
          });
        } catch (_) {
          // Non-critical
        }

        return jsonResponse({ success: true, order: updatedOrder }, 200);
      } else {
        return jsonResponse({
          success: false,
          status: paymentIntent.status,
          message: "Payment has not succeeded yet.",
        }, 400);
      }
    }

    return jsonResponse({ error: "Invalid action parameter." }, 400);
  } catch (error) {
    console.error("Stripe edge function error:", error);
    return jsonResponse(
      {
        error: error instanceof Error ? error.message : "Internal payment service error.",
      },
      500,
    );
  }
});
