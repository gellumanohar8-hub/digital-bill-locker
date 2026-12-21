-- ============================================================================
-- DIGITAL BILL LOCKER - COMPLETE ALL-IN-ONE SETUP & UPGRADE SCRIPT
-- Safe to run on both fresh and existing Supabase projects
-- ============================================================================

-- 1. PROFILES, CATEGORIES, BILLS (BASE)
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
    image_path TEXT,
    vendor_name TEXT,
    bill_number TEXT,
    bill_date DATE NOT NULL,
    due_date DATE,
    total_amount NUMERIC(12,2) NOT NULL CHECK (total_amount > 0),
    paid_amount NUMERIC(12,2) NOT NULL DEFAULT 0.00 CHECK (paid_amount >= 0 AND paid_amount <= total_amount),
    remaining_amount NUMERIC(12,2) NOT NULL CHECK (remaining_amount >= 0),
    payment_status TEXT NOT NULL CHECK (payment_status IN ('UNPAID', 'PARTIALLY PAID', 'PAID')),
    description TEXT,
    attachment_path TEXT,
    is_favorite BOOLEAN NOT NULL DEFAULT false,
    is_archived BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

-- Ensure existing bills table has nullable image_path & new columns
ALTER TABLE public.bills ALTER COLUMN image_path DROP NOT NULL;
ALTER TABLE public.bills
    ADD COLUMN IF NOT EXISTS bill_number TEXT,
    ADD COLUMN IF NOT EXISTS due_date DATE,
    ADD COLUMN IF NOT EXISTS attachment_path TEXT,
    ADD COLUMN IF NOT EXISTS is_favorite BOOLEAN NOT NULL DEFAULT false,
    ADD COLUMN IF NOT EXISTS is_archived BOOLEAN NOT NULL DEFAULT false;

-- 2. EMIS TABLE
CREATE TABLE IF NOT EXISTS public.emis (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    emi_name TEXT NOT NULL,
    finance_company TEXT,
    loan_account_ref TEXT,
    loan_amount NUMERIC(12,2) NOT NULL CHECK (loan_amount > 0),
    emi_amount NUMERIC(12,2) NOT NULL CHECK (emi_amount > 0),
    frequency TEXT NOT NULL DEFAULT 'Monthly' CHECK (frequency IN ('Monthly', 'Weekly', 'Quarterly')),
    start_date DATE NOT NULL,
    next_due_date DATE NOT NULL,
    end_date DATE,
    total_installments INTEGER NOT NULL CHECK (total_installments > 0),
    paid_installments INTEGER NOT NULL DEFAULT 0 CHECK (paid_installments >= 0 AND paid_installments <= total_installments),
    remaining_installments INTEGER NOT NULL CHECK (remaining_installments >= 0),
    interest_rate NUMERIC(5,2),
    document_path TEXT,
    description TEXT,
    status TEXT NOT NULL DEFAULT 'Active' CHECK (status IN ('Active', 'Completed')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

-- 3. NOTIFICATION TABLES
CREATE TABLE IF NOT EXISTS public.notifications_preferences (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL UNIQUE REFERENCES auth.users(id) ON DELETE CASCADE,
    reminders_enabled BOOLEAN NOT NULL DEFAULT true,
    default_reminder_days INTEGER NOT NULL DEFAULT 1 CHECK (default_reminder_days >= 0 AND default_reminder_days <= 30),
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

CREATE TABLE IF NOT EXISTS public.notification_records (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    related_type TEXT NOT NULL CHECK (related_type IN ('bill', 'emi')),
    related_id UUID NOT NULL,
    notification_title TEXT NOT NULL,
    scheduled_at TIMESTAMPTZ NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

-- 4. INDEXES
CREATE INDEX IF NOT EXISTS idx_bills_user_id ON public.bills(user_id);
CREATE INDEX IF NOT EXISTS idx_bills_category_id ON public.bills(category_id);
CREATE INDEX IF NOT EXISTS idx_bills_bill_date ON public.bills(bill_date DESC);
CREATE INDEX IF NOT EXISTS idx_bills_due_date ON public.bills(due_date);
CREATE INDEX IF NOT EXISTS idx_bills_payment_status ON public.bills(payment_status);
CREATE INDEX IF NOT EXISTS idx_bills_is_archived ON public.bills(is_archived);
CREATE INDEX IF NOT EXISTS idx_bills_is_favorite ON public.bills(is_favorite);
CREATE INDEX IF NOT EXISTS idx_categories_user_id ON public.categories(user_id);
CREATE INDEX IF NOT EXISTS idx_emis_user_id ON public.emis(user_id);
CREATE INDEX IF NOT EXISTS idx_emis_next_due_date ON public.emis(next_due_date);
CREATE INDEX IF NOT EXISTS idx_emis_status ON public.emis(status);

-- 5. DEFAULT CATEGORIES (idempotent)
INSERT INTO public.categories (name, is_default, user_id)
SELECT v.name, true, null
FROM (VALUES
    ('Household'),
    ('Farming'),
    ('Medical'),
    ('Shopping'),
    ('Education'),
    ('Electricity & Utilities'),
    ('Transportation'),
    ('Business'),
    ('Loans & EMIs'),
    ('Others')
) AS v(name)
WHERE NOT EXISTS (
    SELECT 1 FROM public.categories c WHERE c.name = v.name AND c.is_default = true
);

-- 6. RLS POLICIES
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bills ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.emis ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications_preferences ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notification_records ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view their own emis" ON public.emis;
DROP POLICY IF EXISTS "Users can insert their own emis" ON public.emis;
DROP POLICY IF EXISTS "Users can update their own emis" ON public.emis;
DROP POLICY IF EXISTS "Users can delete their own emis" ON public.emis;
CREATE POLICY "Users can view their own emis" ON public.emis FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert their own emis" ON public.emis FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update their own emis" ON public.emis FOR UPDATE USING (auth.uid() = user_id);
CREATE POLICY "Users can delete their own emis" ON public.emis FOR DELETE USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can view their own notification preferences" ON public.notifications_preferences;
DROP POLICY IF EXISTS "Users can insert their own notification preferences" ON public.notifications_preferences;
DROP POLICY IF EXISTS "Users can update their own notification preferences" ON public.notifications_preferences;
CREATE POLICY "Users can view their own notification preferences" ON public.notifications_preferences FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert their own notification preferences" ON public.notifications_preferences FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update their own notification preferences" ON public.notifications_preferences FOR UPDATE USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can view their own notification records" ON public.notification_records;
DROP POLICY IF EXISTS "Users can insert their own notification records" ON public.notification_records;
DROP POLICY IF EXISTS "Users can delete their own notification records" ON public.notification_records;
CREATE POLICY "Users can view their own notification records" ON public.notification_records FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert their own notification records" ON public.notification_records FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can delete their own notification records" ON public.notification_records FOR DELETE USING (auth.uid() = user_id);

NOTIFY pgrst, 'reload schema';
