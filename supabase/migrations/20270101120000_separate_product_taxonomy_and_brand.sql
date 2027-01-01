-- Separate product taxonomy from the product's optional commercial brand.
-- Legacy brand/category columns remain populated for backward compatibility.
alter table public.products add column if not exists main_category text, add column if not exists subcategory text, add column if not exists product_brand text;
-- Controlled schema backfill, not a client product edit.
ALTER TABLE public.products DISABLE TRIGGER trg_protect_product_moderation_fields;
update public.products set main_category = coalesce(nullif(trim(main_category), ''), nullif(upper(trim(brand)), '')), subcategory = coalesce(nullif(trim(subcategory), ''), nullif(upper(trim(category)), '')) where main_category is null or subcategory is null;
ALTER TABLE public.products ENABLE TRIGGER trg_protect_product_moderation_fields;
create index if not exists products_main_category_idx on public.products (main_category);
create index if not exists products_subcategory_idx on public.products (subcategory);
create index if not exists products_product_brand_idx on public.products (lower(product_brand)) where product_brand is not null;
comment on column public.products.main_category is 'Top-level catalogue category; legacy products.brand is retained during migration.';
comment on column public.products.subcategory is 'Product subcategory; legacy products.category is retained during migration.';
comment on column public.products.product_brand is 'Optional actual brand name, distinct from catalogue category.';
