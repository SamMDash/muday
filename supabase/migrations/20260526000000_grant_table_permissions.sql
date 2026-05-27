-- Grant necessary table privileges to authenticated users
GRANT SELECT, INSERT, UPDATE, DELETE ON public.profiles TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.seller_profiles TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.buyer_profiles TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.products TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.addresses TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.payment_methods TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.carts TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.orders TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.chat_messages TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.discounts TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.attribute_definitions TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.attribute_values TO authenticated;

-- Grant SELECT privileges to anonymous users for public directories/catalogues
GRANT SELECT ON public.profiles TO anon;
GRANT SELECT ON public.seller_profiles TO anon;
GRANT SELECT ON public.products TO anon;
GRANT SELECT ON public.discounts TO anon;
GRANT SELECT ON public.attribute_definitions TO anon;
GRANT SELECT ON public.attribute_values TO anon;
