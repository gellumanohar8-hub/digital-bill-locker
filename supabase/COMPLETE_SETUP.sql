-- ============================================================================
-- DIGITAL BILL LOCKER - COMPLETE ALL-IN-ONE SETUP SCRIPT
-- Paste and run this ENTIRE file once in Supabase Dashboard > SQL Editor
-- ============================================================================

-- 1. CREATE TABLES
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    full_name TEXT NOT NULL,
    email TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

CREATE TABLE IF NOT EXISTS public.categories (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    is_default BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

CREATE TABLE IF NOT EXISTS public.bills (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    category_id UUID REFERENCES public.categories(id) ON DELETE SET NULL,
    bill_name TEXT NOT NULL,
    image_path TEXT NOT NULL,
    vendor_name TEXT,
    bill_date DATE NOT NULL,
    total_amount NUMERIC(12,2) NOT NULL CHECK (total_amount > 0),
    paid_amount NUMERIC(12,2) NOT NULL DEFAULT 0.00 CHECK (paid_amount >= 0 AND paid_amount <= total_amount),
    remaining_amount NUMERIC(12,2) NOT NULL CHECK (remaining_amount >= 0),
    payment_status TEXT NOT NULL CHECK (payment_status IN ('UNPAID', 'PARTIALLY PAID', 'PAID')),
    description TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

-- 2. CREATE INDEXES
-- ----------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_bills_user_id ON public.bills(user_id);
CREATE INDEX IF NOT EXISTS idx_bills_category_id ON public.bills(category_id);
CREATE INDEX IF NOT EXISTS idx_bills_bill_date ON public.bills(bill_date DESC);
CREATE INDEX IF NOT EXISTS idx_bills_payment_status ON public.bills(payment_status);
CREATE INDEX IF NOT EXISTS idx_bills_bill_name ON public.bills(bill_name);
CREATE INDEX IF NOT EXISTS idx_categories_user_id ON public.categories(user_id);

-- 3. AUTO PROFILE TRIGGER ON AUTH USER CREATION
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger AS $$
BEGIN
    INSERT INTO public.profiles (id, full_name, email, created_at, updated_at)
    VALUES (
        new.id,
        COALESCE(new.raw_user_meta_data->>'full_name', 'Bill Locker User'),
        new.email,
        now(),
        now()
    )
    ON CONFLICT (id) DO NOTHING;
    RETURN new;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- 4. INSERT DEFAULT SYSTEM CATEGORIES
-- ----------------------------------------------------------------------------
INSERT INTO public.categories (name, is_default, user_id)
VALUES
    ('Household', true, null),
    ('Farming', true, null),
    ('Medical', true, null),
    ('Shopping', true, null),
    ('Education', true, null),
    ('Electricity & Utilities', true, null),
    ('Transportation', true, null),
    ('Business', true, null),
    ('Others', true, null)
ON CONFLICT DO NOTHING;

-- 5. ENABLE ROW LEVEL SECURITY (RLS)
-- ----------------------------------------------------------------------------
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bills ENABLE ROW LEVEL SECURITY;

-- 6. DROP EXISTING POLICIES (TO ALLOW SAFE RE-RUNS)
-- ----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Users can view their own profile" ON public.profiles;
DROP POLICY IF EXISTS "Users can update their own profile" ON public.profiles;
DROP POLICY IF EXISTS "Users can insert their own profile" ON public.profiles;

DROP POLICY IF EXISTS "Users can view default or their own categories" ON public.categories;
DROP POLICY IF EXISTS "Users can insert their own categories" ON public.categories;
DROP POLICY IF EXISTS "Users can update their own custom categories" ON public.categories;
DROP POLICY IF EXISTS "Users can delete their own custom categories" ON public.categories;

DROP POLICY IF EXISTS "Users can view their own bills" ON public.bills;
DROP POLICY IF EXISTS "Users can insert their own bills" ON public.bills;
DROP POLICY IF EXISTS "Users can update their own bills" ON public.bills;
DROP POLICY IF EXISTS "Users can delete their own bills" ON public.bills;

-- 7. RE-CREATE RLS POLICIES
-- ----------------------------------------------------------------------------
CREATE POLICY "Users can view their own profile" ON public.profiles FOR SELECT USING (auth.uid() = id);
CREATE POLICY "Users can update their own profile" ON public.profiles FOR UPDATE USING (auth.uid() = id);
CREATE POLICY "Users can insert their own profile" ON public.profiles FOR INSERT WITH CHECK (auth.uid() = id);

CREATE POLICY "Users can view default or their own categories" ON public.categories FOR SELECT USING (is_default = true OR auth.uid() = user_id);
CREATE POLICY "Users can insert their own categories" ON public.categories FOR INSERT WITH CHECK (auth.uid() = user_id AND is_default = false);
CREATE POLICY "Users can update their own custom categories" ON public.categories FOR UPDATE USING (auth.uid() = user_id AND is_default = false);
CREATE POLICY "Users can delete their own custom categories" ON public.categories FOR DELETE USING (auth.uid() = user_id AND is_default = false);

CREATE POLICY "Users can view their own bills" ON public.bills FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert their own bills" ON public.bills FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update their own bills" ON public.bills FOR UPDATE USING (auth.uid() = user_id);
CREATE POLICY "Users can delete their own bills" ON public.bills FOR DELETE USING (auth.uid() = user_id);

-- 8. STORAGE BUCKET & STORAGE POLICIES
-- ----------------------------------------------------------------------------
INSERT INTO storage.buckets (id, name, public)
VALUES ('bill-images', 'bill-images', false)
ON CONFLICT (id) DO UPDATE SET public = false;

ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Allow authenticated user to upload bill images in their folder" ON storage.objects;
DROP POLICY IF EXISTS "Allow authenticated user to view their own bill images" ON storage.objects;
DROP POLICY IF EXISTS "Allow authenticated user to update their own bill images" ON storage.objects;
DROP POLICY IF EXISTS "Allow authenticated user to delete their own bill images" ON storage.objects;

CREATE POLICY "Allow authenticated user to upload bill images in their folder"
    ON storage.objects FOR INSERT TO authenticated
    WITH CHECK (bucket_id = 'bill-images' AND (storage.foldername(name))[1] = auth.uid()::text);

CREATE POLICY "Allow authenticated user to view their own bill images"
    ON storage.objects FOR SELECT TO authenticated
    USING (bucket_id = 'bill-images' AND (storage.foldername(name))[1] = auth.uid()::text);

CREATE POLICY "Allow authenticated user to update their own bill images"
    ON storage.objects FOR UPDATE TO authenticated
    USING (bucket_id = 'bill-images' AND (storage.foldername(name))[1] = auth.uid()::text);

CREATE POLICY "Allow authenticated user to delete their own bill images"
    ON storage.objects FOR DELETE TO authenticated
    USING (bucket_id = 'bill-images' AND (storage.foldername(name))[1] = auth.uid()::text);

-- 9. NOTIFY POSTGREST SCHEMA CACHE RELOAD
-- ----------------------------------------------------------------------------
NOTIFY pgrst, 'reload schema';
