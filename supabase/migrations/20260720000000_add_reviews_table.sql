-- Reviews and comment actions support

CREATE TABLE IF NOT EXISTS public.reviews (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    product_id UUID REFERENCES public.products(id) ON DELETE CASCADE NOT NULL,
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    user_name TEXT NOT NULL,
    user_image TEXT,
    rating SMALLINT NOT NULL CHECK (rating >= 1 AND rating <= 5),
    title TEXT NOT NULL,
    comment TEXT NOT NULL,
    helpful_count INTEGER NOT NULL DEFAULT 0,
    helpful_marked_by UUID[] NOT NULL DEFAULT ARRAY[]::UUID[],
    seller_reply TEXT,
    seller_reply_at TIMESTAMPTZ,
    reports_count INTEGER NOT NULL DEFAULT 0,
    report_reasons TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[],
    is_verified_purchase BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (product_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_reviews_product_created_at
    ON public.reviews (product_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_reviews_user_product
    ON public.reviews (user_id, product_id);

ALTER TABLE public.reviews ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Anyone can view reviews" ON public.reviews
    FOR SELECT USING (true);

CREATE POLICY "Authenticated users can insert reviews" ON public.reviews
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own reviews" ON public.reviews
    FOR UPDATE USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete their own reviews" ON public.reviews
    FOR DELETE USING (auth.uid() = user_id);

CREATE OR REPLACE FUNCTION public.set_review_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_set_review_updated_at ON public.reviews;
CREATE TRIGGER trigger_set_review_updated_at
    BEFORE UPDATE ON public.reviews
    FOR EACH ROW
    EXECUTE FUNCTION public.set_review_updated_at();

CREATE OR REPLACE FUNCTION public.increment_review_helpful_count(r_id UUID)
RETURNS VOID AS $$
DECLARE
    current_user_id UUID := auth.uid();
    existing_markers UUID[];
BEGIN
    IF current_user_id IS NULL THEN
        RAISE EXCEPTION 'Authentication required';
    END IF;

    SELECT COALESCE(helpful_marked_by, ARRAY[]::UUID[])
    INTO existing_markers
    FROM public.reviews
    WHERE id = r_id;

    IF existing_markers IS NULL THEN
        RAISE EXCEPTION 'Review not found';
    END IF;

    IF current_user_id = ANY(existing_markers) THEN
        UPDATE public.reviews
        SET helpful_count = GREATEST(helpful_count - 1, 0),
            helpful_marked_by = array_remove(COALESCE(helpful_marked_by, ARRAY[]::UUID[]), current_user_id),
            updated_at = NOW()
        WHERE id = r_id;
    ELSE
        UPDATE public.reviews
        SET helpful_count = helpful_count + 1,
            helpful_marked_by = array_append(COALESCE(helpful_marked_by, ARRAY[]::UUID[]), current_user_id),
            updated_at = NOW()
        WHERE id = r_id;
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE OR REPLACE FUNCTION public.set_review_reply(r_id UUID, reply_text TEXT)
RETURNS VOID AS $$
BEGIN
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'Authentication required';
    END IF;

    UPDATE public.reviews
    SET seller_reply = NULLIF(TRIM(reply_text), ''),
        seller_reply_at = NOW(),
        updated_at = NOW()
    WHERE id = r_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE OR REPLACE FUNCTION public.report_review(r_id UUID, reason TEXT)
RETURNS VOID AS $$
BEGIN
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'Authentication required';
    END IF;

    UPDATE public.reviews
    SET reports_count = reports_count + 1,
        report_reasons = array_append(COALESCE(report_reasons, ARRAY[]::TEXT[]), NULLIF(TRIM(reason), '')),
        updated_at = NOW()
    WHERE id = r_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;