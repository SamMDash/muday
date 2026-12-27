import assert from "node:assert/strict";
import fs from "node:fs";
import test from "node:test";

const requestSource = fs.readFileSync(
  new URL("../../supabase/functions/request-account-deletion/index.ts", import.meta.url), "utf8",
);
const confirmSource = fs.readFileSync(
  new URL("../../supabase/functions/delete-account/index.ts", import.meta.url), "utf8",
);
const apiSource = fs.readFileSync(
  new URL("../../lib/features/auth/services/auth_api_service.dart", import.meta.url), "utf8",
);
const settingsSource = fs.readFileSync(
  new URL("../../lib/features/profile/presentation/screens/settings_screen.dart", import.meta.url), "utf8",
);
const migration = fs.readFileSync(
  new URL("../../supabase/migrations/20261227201000_expose_account_deletion_service_objects.sql", import.meta.url), "utf8",
);

test("deletion request requires a verified authenticated email", () => {
  assert.match(requestSource, /admin\.auth\.getUser\(jwt\)/);
  assert.match(requestSource, /user\.email_confirmed_at/);
});

test("request endpoint never creates a request when Resend is not configured", () => {
  assert.match(requestSource, /Deno\.env\.get\("RESEND_API_KEY"\)/);
  assert.match(requestSource, /EMAIL_PROVIDER_NOT_CONFIGURED/);
  assert.ok(requestSource.indexOf("if (!apiKey)") < requestSource.indexOf("account_deletion_requests"));
});

test("request token is random, hashed, expires, and supersedes older pending requests", () => {
  assert.match(requestSource, /crypto\.getRandomValues/);
  assert.match(requestSource, /SHA-256/);
  assert.match(requestSource, /token_hash/);
  assert.match(requestSource, /30 \* 60 \* 1000/);
  assert.match(requestSource, /status: "cancelled"/);
});

test("email confirmation GET does not delete the account and offers app and browser paths", () => {
  assert.match(confirmSource, /req\.method===\"GET\"/);
  assert.match(confirmSource, /muday:\/\/auth\/account-deletion\/confirm/);
  assert.match(confirmSource, /method=\\"POST\\"/);
  assert.match(confirmSource, /req\.method===\"POST\"/);
});

test("confirmation token is consumed atomically and only once", () => {
  assert.match(confirmSource, /consume_account_deletion_request/);
  assert.match(confirmSource, /already been used/);
  assert.match(migration, /status = 'pending'/);
  assert.match(migration, /expires_at > now\(\)/);
  assert.match(migration, /set status = 'consumed'/);
});

test("only the service role can access deletion request records and token RPC", () => {
  assert.match(migration, /enable row level security/i);
  assert.match(migration, /revoke all on table public\.account_deletion_requests from public, anon, authenticated/i);
  assert.match(migration, /grant all on table public\.account_deletion_requests to service_role/i);
  assert.match(migration, /revoke all on function public\.consume_account_deletion_request\(text\) from public, anon, authenticated/i);
});

test("historical orders are anonymized before personal data and auth identity are removed", () => {
  const orderPosition = confirmSource.indexOf('from("orders").update({ user_id: null })');
  const profilePosition = confirmSource.indexOf('from(table).delete()');
  const authDeletePosition = confirmSource.indexOf("auth.admin.deleteUser(userId)");
  assert.ok(orderPosition >= 0 && profilePosition > orderPosition && authDeletePosition > profilePosition);
});

test("client request does not call immediate deletion and finalization requires the email token", () => {
  assert.match(apiSource, /request-account-deletion/);
  assert.match(apiSource, /'delete-account',[\s\S]*body: \{'token': token\}/);
  assert.match(settingsSource, /requestAccountDeletion\(\)/);
  assert.doesNotMatch(settingsSource, /\.deleteAccount\(\)/);
});

test("browser and app confirmation use the same one-time token", () => {
  assert.match(confirmSource, /form\.get\("token"\)/);
  assert.match(confirmSource, /body\.token/);
  assert.match(confirmSource, /consume_account_deletion_request/);
});
