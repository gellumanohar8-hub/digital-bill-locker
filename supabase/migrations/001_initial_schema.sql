-- ============================================================================
-- DIGITAL BILL LOCKER - DATABASE SCHEMA (001_initial_schema.sql)
-- ============================================================================

-- 1. PROFILES TABLE
-- References auth.users(id)
CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    full_name TEXT NOT NULL,
    email TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

-- 2. CATEGORIES TABLE
-- Stores both default system categories and user-specific custom categories
CREATE TABLE IF NOT EXISTS public.categories (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    is_default BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

-- 3. BILLS TABLE
-- Stores user bills with amounts, image paths, and payment statuses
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

-- INDEXES for optimal query performance
CREATE INDEX IF NOT EXISTS idx_bills_user_id ON public.bills(user_id);
CREATE INDEX IF NOT EXISTS idx_bills_category_id ON public.bills(category_id);
CREATE INDEX IF NOT EXISTS idx_bills_bill_date ON public.bills(bill_date DESC);
CREATE INDEX IF NOT EXISTS idx_bills_payment_status ON public.bills(payment_status);
CREATE INDEX IF NOT EXISTS idx_bills_bill_name ON public.bills(bill_name);
CREATE INDEX IF NOT EXISTS idx_categories_user_id ON public.categories(user_id);

-- TRIGGER FUNCTION: Handle New User Signup & Profile Creation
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
    );
    RETURN new;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- DROP TRIGGER IF EXISTS to avoid duplicate error
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- DEFAULT CATEGORIES SEEDING FUNCTION
-- Inserts default system categories available to all users (or seeded per-user)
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
