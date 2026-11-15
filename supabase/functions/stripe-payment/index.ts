import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.39.7'
import Stripe from 'https://esm.sh/stripe@11.1.0?target=deno'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

const jsonResponse = (data: Record<string, unknown>, status = 200) =>
  new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  })

serve(async (req) => {
  // Handle CORS preflight
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? ''
    const anonKey = Deno.env.get('SUPABASE_ANON_KEY') ?? ''
    const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
    const stripeSecretKey = Deno.env.get('STRIPE_SECRET_KEY') ?? ''

    if (!stripeSecretKey) {
      return jsonResponse({ error: 'Stripe gateway is not configured on the server.' }, 503)
    }

    const stripe = new Stripe(stripeSecretKey, {
      httpClient: Stripe.createFetchHttpClient(),
    })

    // User client to authenticate the caller
    const authHeader = req.headers.get('Authorization') ?? ''
    const userClient = createClient(supabaseUrl, anonKey, {
      global: { headers: { Authorization: authHeader } },
    })

    // Service client with admin permissions for order verification and updates
    const serviceClient = createClient(supabaseUrl, serviceRoleKey, {
      auth: { autoRefreshToken: false, persistSession: false },
    })

    // Verify authenticated user
    const { data: { user }, error: authError } = await userClient.auth.getUser()
    if (authError || !user) {
      return jsonResponse({ error: 'Unauthorized: Valid authentication required.' }, 401)
    }

    const body = await req.json().catch(() => ({}))
    const { action, orderId, paymentIntentId } = body

    if (!action) {
      return jsonResponse({ error: 'Missing action parameter.' }, 400)
    }

    // =========================================================================
    // ACTION: create-payment-intent
    // =========================================================================
    if (action === 'create-payment-intent') {
      if (!orderId) {
        return jsonResponse({ error: 'Missing required orderId parameter.' }, 400)
      }

      // 1. Fetch authoritative order from database using service client
      const { data: order, error: orderError } = await serviceClient
        .from('orders')
        .select('*')
        .eq('id', orderId)
        .maybeSingle()

      if (orderError || !order) {
        return jsonResponse({ error: 'Order not found.' }, 404)
      }

      // 2. Verify order ownership
      if (order.user_id !== user.id) {
        return jsonResponse({ error: 'Forbidden: You do not own this order.' }, 403)
      }

      // 3. Verify order is in pending, unpaid state
      if (order.is_paid === true) {
        return jsonResponse({ error: 'Order has already been paid.' }, 400)
      }

      if (order.status === 'cancelled') {
        return jsonResponse({ error: 'Cannot process payment for a cancelled order.' }, 400)
      }

      // 4. Compute authoritative total from order record (never trust client amount)
      const authoritativeTotal = Number(order.total_price)
      if (isNaN(authoritativeTotal) || authoritativeTotal <= 0) {
        return jsonResponse({ error: 'Invalid order total in database.' }, 400)
      }

      // Stripe supports USD, EUR, etc. (Stripe does not support domestic ETB accounts)
      // Standardize to USD currency
      const currency = 'usd'
      const amountInCents = Math.round(authoritativeTotal * 100)

      // 5. Create PaymentIntent strictly bound to this order and user
      const paymentIntent = await stripe.paymentIntents.create({
        amount: amountInCents,
        currency,
        metadata: {
          userId: user.id,
          orderId: order.id,
          authoritativeAmount: String(authoritativeTotal),
        },
      })

      return jsonResponse({
        clientSecret: paymentIntent.client_secret,
        paymentIntentId: paymentIntent.id,
        amount: authoritativeTotal,
        currency,
      }, 200)
    }

    // =========================================================================
    // ACTION: confirm-payment
    // =========================================================================
    if (action === 'confirm-payment') {
      if (!paymentIntentId || !orderId) {
        return jsonResponse({ error: 'Missing paymentIntentId or orderId.' }, 400)
      }

      // 1. Fetch authoritative order from database
      const { data: order, error: orderError } = await serviceClient
        .from('orders')
        .select('*')
        .eq('id', orderId)
        .maybeSingle()

      if (orderError || !order) {
        return jsonResponse({ error: 'Order not found.' }, 404)
      }

      // 2. Verify order ownership
      if (order.user_id !== user.id) {
        return jsonResponse({ error: 'Forbidden: You do not own this order.' }, 403)
      }

      // Idempotency: if already paid, return existing confirmed order
      if (order.is_paid === true) {
        return jsonResponse({ success: true, order, message: 'Order is already confirmed.' }, 200)
      }

      // 3. Retrieve authoritative payment status directly from Stripe
      const paymentIntent = await stripe.paymentIntents.retrieve(paymentIntentId)

      // 4. Bind check: Verify metadata matches this order and user (prevents replay attacks)
      if (paymentIntent.metadata?.orderId !== orderId) {
        return jsonResponse({
          error: 'Security validation failed: PaymentIntent is not bound to this order.',
        }, 400)
      }

      if (paymentIntent.metadata?.userId !== user.id) {
        return jsonResponse({
          error: 'Security validation failed: PaymentIntent user mismatch.',
        }, 403)
      }

      // 5. Amount check: Verify paid amount matches order total in database
      const expectedCents = Math.round(Number(order.total_price) * 100)
      if (paymentIntent.amount !== expectedCents) {
        return jsonResponse({
          error: 'Security validation failed: Paid amount does not match order total.',
        }, 400)
      }

      // 6. Verify status with Stripe
      if (paymentIntent.status === 'succeeded') {
        const now = new Date().toISOString()

        // Update order status using serviceClient (bypassing client-level restrictions safely)
        const { data: updatedOrder, error: updateError } = await serviceClient
          .from('orders')
          .update({
            is_paid: true,
            paid_at: now,
            status: 'processing',
            payment_result: {
              id: paymentIntent.id,
              status: paymentIntent.status,
              amount: paymentIntent.amount,
              currency: paymentIntent.currency,
              update_time: now,
            },
          })
          .eq('id', orderId)
          .select()
          .single()

        if (updateError) {
          return jsonResponse({ error: 'Failed to update order payment status in database.' }, 500)
        }

        // 7. Decrement inventory for purchased products safely
        try {
          if (Array.isArray(order.order_items)) {
            for (const item of order.order_items) {
              const productId = item.product || item.productId
              const qty = Number(item.qty || item.quantity || 1)
              if (productId && qty > 0) {
                const { data: prod } = await serviceClient
                  .from('products')
                  .select('count_in_stock')
                  .eq('id', productId)
                  .maybeSingle()

                if (prod && typeof prod.count_in_stock === 'number') {
                  const newStock = Math.max(0, prod.count_in_stock - qty)
                  await serviceClient
                    .from('products')
                    .update({ count_in_stock: newStock })
                    .eq('id', productId)
                }
              }
            }
          }
        } catch (stockError) {
          console.error('Inventory decrement error (non-fatal):', stockError)
        }

        // 8. Create user notification if notifications table exists
        try {
          await serviceClient.from('notifications').insert({
            user_id: user.id,
            title: 'Payment Confirmed',
            body: `Your payment for order #${orderId.slice(0, 8)} has been confirmed.`,
            type: 'payment',
            data: { orderId, status: 'processing' },
          })
        } catch (_) {
          // Non-fatal if notifications table is unavailable
        }

        return jsonResponse({ success: true, order: updatedOrder }, 200)
      } else {
        return jsonResponse({
          success: false,
          status: paymentIntent.status,
          message: 'Payment has not succeeded yet.',
        }, 400)
      }
    }

    return jsonResponse({ error: 'Invalid action parameter.' }, 400)
  } catch (error) {
    console.error('Stripe edge function error:', error)
    return jsonResponse({
      error: error instanceof Error ? error.message : 'Internal payment service error.',
    }, 500)
  }
})
