-- Separate product taxonomy from the product's optional commercial brand.
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS main_category text, ADD COLUMN IF NOT EXISTS subcategory text, ADD COLUMN IF NOT EXISTS product_brand text;
ALTER TABLE public.products DISABLE TRIGGER trg_protect_product_moderation_fields;
UPDATE public.products SET main_category = coalesce(nullif(trim(main_category), ''), nullif(upper(trim(brand)), '')), subcategory = coalesce(nullif(trim(subcategory), ''), nullif(upper(trim(category)), '')) WHERE main_category IS NULL OR subcategory IS NULL;
ALTER TABLE public.products ENABLE TRIGGER trg_protect_product_moderation_fields;
CREATE INDEX IF NOT EXISTS products_main_category_idx ON public.products (main_category);
CREATE INDEX IF NOT EXISTS products_subcategory_idx ON public.products (subcategory);
CREATE INDEX IF NOT EXISTS products_product_brand_idx ON public.products (lower(product_brand)) WHERE product_brand IS NOT NULL;
COMMENT ON COLUMN public.products.main_category IS 'Top-level catalogue category; legacy products.brand is retained during migration.';
COMMENT ON COLUMN public.products.subcategory IS 'Product subcategory; legacy products.category is retained during migration.';
COMMENT ON COLUMN public.products.product_brand IS 'Optional actual brand name, distinct from catalogue category.';