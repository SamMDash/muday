import test from 'node:test';
import assert from 'node:assert/strict';
import { safeInternalPath } from '../../apps/web/lib/safe-redirect.ts';

test('safeInternalPath preserves a valid local checkout destination', () => {
  assert.equal(safeInternalPath('/checkout?step=delivery'), '/checkout?step=delivery');
});

test('safeInternalPath rejects protocol-relative external destinations', () => {
  assert.equal(safeInternalPath('//attacker.example/path'), '/account');
});

test('safeInternalPath rejects absolute external URLs', () => {
  assert.equal(safeInternalPath('https://attacker.example/phish'), '/account');
});

test('safeInternalPath rejects backslash-based authority confusion', () => {
  assert.equal(safeInternalPath('/\\\\attacker.example/path'), '/account');
});

test('safeInternalPath rejects control characters', () => {
  assert.equal(safeInternalPath('/account' + String.fromCharCode(10) + 'https://attacker.example'), '/account');
});

test('safeInternalPath supports an explicit safe fallback', () => {
  assert.equal(safeInternalPath('javascript:alert(1)', '/products'), '/products');
});
