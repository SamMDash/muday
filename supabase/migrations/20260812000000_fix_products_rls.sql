-- Harden product access so sellers can only manage their own listings.

DROP POLICY IF EXISTS "Anyone can view approved products" ON public.products;
DROP POLICY IF EXISTS "Sellers can view their own products" ON public.products;
DROP POLICY IF EXISTS "Sellers can insert their own products" ON public.products;
DROP POLICY IF EXISTS "Sellers can update their own products" ON public.products;
DROP POLICY IF EXISTS "Admins can do everything with products" ON public.products;

CREATE POLICY "Anyone can view approved products" ON public.products
    FOR SELECT USING (status = 'approved');

CREATE POLICY "Sellers can view their own products" ON public.products
    FOR SELECT USING (auth.uid() = seller_id);

CREATE POLICY "Sellers can insert their own products" ON public.products
    FOR INSERT WITH CHECK (auth.uid() = seller_id);

CREATE POLICY "Sellers can update their own products" ON public.products
    FOR UPDATE USING (auth.uid() = seller_id)
    WITH CHECK (auth.uid() = seller_id);

CREATE POLICY "Sellers can delete their own products" ON public.products
    FOR DELETE USING (auth.uid() = seller_id);

CREATE POLICY "Admins can do everything with products" ON public.products
    FOR ALL
    USING (public.is_admin(auth.uid()))
    WITH CHECK (public.is_admin(auth.uid()));