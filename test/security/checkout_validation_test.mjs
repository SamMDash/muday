import assert from 'node:assert/strict';
import test from 'node:test';

import { isUuid, normalizeCheckoutLines } from '../../apps/web/lib/checkout-validation.mjs';

const productA = 'abcdef12-abcd-4abc-8abc-abcdef123456';
const productB = '22222222-2222-4222-8222-222222222222';

test('normalizes, aggregates and sorts duplicate product lines', () => {
  const lines = normalizeCheckoutLines([
    { id: productB, quantity: 2, price: 0.01, name: 'untrusted client price' },
    { id: productA.toUpperCase(), quantity: '3', price: 0 },
    { id: productA, quantity: 4 },
  ]);

  assert.deepEqual(lines, [
    { id: productB, quantity: 2 },
    { id: productA, quantity: 7 },
  ]);
});

test('rejects empty, oversized and malformed carts', () => {
  assert.throws(() => normalizeCheckoutLines([]), /bag is empty/);
  assert.throws(
    () => normalizeCheckoutLines(Array.from({ length: 51 }, () => ({ id: productA, quantity: 1 }))),
    /too many items/,
  );
  assert.throws(() => normalizeCheckoutLines([null]), /invalid item/);
});

test('rejects invalid product IDs and quantities', () => {
  assert.throws(() => normalizeCheckoutLines([{ id: 'not-a-uuid', quantity: 1 }]), /invalid product/);
  assert.throws(() => normalizeCheckoutLines([{ id: productA, quantity: 0 }]), /invalid product/);
  assert.throws(() => normalizeCheckoutLines([{ id: productA, quantity: 1.5 }]), /invalid product/);
  assert.throws(() => normalizeCheckoutLines([{ id: productA, quantity: true }]), /invalid product/);
  assert.throws(() => normalizeCheckoutLines([{ id: productA, quantity: null }]), /invalid product/);
  assert.throws(() => normalizeCheckoutLines([{ id: productA, quantity: 100 }]), /invalid product/);
});

test('rejects duplicate lines whose combined quantity exceeds the limit', () => {
  assert.throws(
    () => normalizeCheckoutLines([
      { id: productA, quantity: 60 },
      { id: productA, quantity: 40 },
    ]),
    /combined quantity greater than 99/,
  );
});

test('validates request and returned order identifiers as UUIDs', () => {
  assert.equal(isUuid(productA), true);
  assert.equal(isUuid(productA.toUpperCase()), true);
  assert.equal(isUuid('invalid'), false);
  assert.equal(isUuid(null), false);
});
