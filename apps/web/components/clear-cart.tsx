'use client';

import { useEffect } from 'react';
import { useCart } from '@/components/cart-provider';

export function ClearCartOnMount({ enabled }: { enabled: boolean }) {
  const { clear } = useCart();

  useEffect(() => {
    if (enabled) clear();
  }, [enabled, clear]);

  return null;
}
