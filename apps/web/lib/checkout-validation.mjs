const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/**
 * Validates and canonicalizes untrusted browser cart lines.
 * Client-supplied price/name fields are intentionally ignored.
 */
export function normalizeCheckoutLines(value) {
  if (!Array.isArray(value) || value.length === 0 || value.length > 50) {
    throw new Error('Your bag is empty or contains too many items. Review it and try again.');
  }

  const quantitiesById = new Map();
  for (const entry of value) {
    if (!entry || typeof entry !== 'object' || Array.isArray(entry)) {
      throw new Error('Your bag contains an invalid item. Refresh it and try again.');
    }

    const id = typeof entry.id === 'string' ? entry.id.trim().toLowerCase() : '';
    const rawQuantity = entry.quantity;
    const quantity =
      typeof rawQuantity === 'number'
        ? rawQuantity
        : typeof rawQuantity === 'string' && /^\d+$/.test(rawQuantity.trim())
          ? Number(rawQuantity.trim())
          : Number.NaN;
    if (!UUID_PATTERN.test(id) || !Number.isInteger(quantity) || quantity < 1 || quantity > 99) {
      throw new Error('Your bag contains an invalid product or quantity. Update it and try again.');
    }

    const combinedQuantity = (quantitiesById.get(id) ?? 0) + quantity;
    if (combinedQuantity > 99) {
      throw new Error('A piece cannot be ordered in a combined quantity greater than 99.');
    }
    quantitiesById.set(id, combinedQuantity);
  }

  return Array.from(quantitiesById, ([id, quantity]) => ({ id, quantity }))
    .sort((a, b) => a.id.localeCompare(b.id));
}

export function isUuid(value) {
  return typeof value === 'string' && UUID_PATTERN.test(value);
}
