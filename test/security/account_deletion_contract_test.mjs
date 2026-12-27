import assert from "node:assert/strict";
import fs from "node:fs";
import test from "node:test";

const source = fs.readFileSync(
  new URL("../../supabase/functions/delete-account/index.ts", import.meta.url),
  "utf8",
);

test("account deletion requires an authenticated requester", () => {
  assert.match(source, /await userClient\.auth\.getUser\(\)/);
  assert.match(source, /if \(authError \|\| !requester\)/);
});

test("only an administrator may request deletion of another user", () => {
  assert.match(source, /if \(targetUserId !== requester\.id\)/);
  assert.match(source, /requesterProfile\?\.role\?\.toString\(\)\.toLowerCase\(\) !== "admin"/);
});

test("order anonymization failure prevents successful account deletion", () => {
  assert.match(source, /if \(orderAnonError\)\s*\{[\s\S]*?throw new Error\("Account deletion could not be completed\."\)/);
});

test("any configured personal-data cleanup failure stops deletion", () => {
  assert.match(source, /if \(error\)\s*\{[\s\S]*?throw new Error\("Account deletion could not be completed\."\)/);
  assert.doesNotMatch(source, /error\.message\.toLowerCase\(\)\.includes\("does not exist"\)/);
});

test("cleanup targets only real schema tables and relies on parent JSONB rows", () => {
  const cleanupBlock = source.match(/const cleanupTables = \[([\s\S]*?)\] as const/)?.[1] ?? "";
  assert.match(cleanupBlock, /"carts", "user_id"/);
  assert.match(cleanupBlock, /"wishlists", "user_id"/);
  assert.doesNotMatch(cleanupBlock, /"cart_items"|"user_addresses"/);
});

test("auth identity is deleted only after personal-data cleanup succeeds", () => {
  const cleanupPosition = source.indexOf("for (const [table, column] of cleanupTables)");
  const authDeletePosition = source.indexOf("serviceClient.auth.admin.deleteUser(targetUserId)");
  assert.ok(cleanupPosition >= 0);
  assert.ok(authDeletePosition > cleanupPosition);
});

test("account deletion errors returned to clients do not expose provider/database details", () => {
  assert.match(source, /error: "Account deletion could not be completed\. Please contact support@muday\.com\."/);
  assert.doesNotMatch(source, /error: error instanceof Error \? error\.message/);
});

test("historical orders can be retained after account ownership is anonymized", () => {
  const migration = fs.readFileSync(
    new URL("../../supabase/migrations/20261227120000_allow_anonymized_order_ownership.sql", import.meta.url),
    "utf8",
  );
  assert.match(migration, /ALTER COLUMN user_id DROP NOT NULL/i);
  assert.match(source, /\.update\(\{ user_id: null \}\)/);
});
