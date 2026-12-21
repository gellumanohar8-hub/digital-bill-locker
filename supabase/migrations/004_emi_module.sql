-- ============================================================================
-- DIGITAL BILL LOCKER - EMI MODULE & BILL ENHANCEMENTS (004_emi_module.sql)
-- ============================================================================

-- 1. Make image_path optional on bills & add new bill management columns
ALTER TABLE public.bills ALTER COLUMN image_path DROP NOT NULL;

ALTER TABLE public.bills
    ADD COLUMN IF NOT EXISTS bill_number TEXT,
    ADD COLUMN IF NOT EXISTS due_date DATE,
    ADD COLUMN IF NOT EXISTS attachment_path TEXT,
    ADD COLUMN IF NOT EXISTS is_favorite BOOLEAN NOT NULL DEFAULT false,
    ADD COLUMN IF NOT EXISTS is_archived BOOLEAN NOT NULL DEFAULT false;

CREATE INDEX IF NOT EXISTS idx_bills_due_date ON public.bills(due_date);
CREATE INDEX IF NOT EXISTS idx_bills_is_archived ON public.bills(is_archived);
CREATE INDEX IF NOT EXISTS idx_bills_is_favorite ON public.bills(is_favorite);

-- 2. Add 'Loans & EMIs' default category if missing
INSERT INTO public.categories (name, is_default, user_id)
SELECT 'Loans & EMIs', true, null
WHERE NOT EXISTS (
    SELECT 1 FROM public.categories WHERE name = 'Loans & EMIs' AND is_default = true
);

-- 3. Create EMIS table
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

CREATE INDEX IF NOT EXISTS idx_emis_user_id ON public.emis(user_id);
CREATE INDEX IF NOT EXISTS idx_emis_next_due_date ON public.emis(next_due_date);
CREATE INDEX IF NOT EXISTS idx_emis_status ON public.emis(status);

-- 4. Enable RLS on EMIS table
ALTER TABLE public.emis ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view their own emis" ON public.emis;
DROP POLICY IF EXISTS "Users can insert their own emis" ON public.emis;
DROP POLICY IF EXISTS "Users can update their own emis" ON public.emis;
DROP POLICY IF EXISTS "Users can delete their own emis" ON public.emis;

CREATE POLICY "Users can view their own emis" ON public.emis FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert their own emis" ON public.emis FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update their own emis" ON public.emis FOR UPDATE USING (auth.uid() = user_id);
CREATE POLICY "Users can delete their own emis" ON public.emis FOR DELETE USING (auth.uid() = user_id);
