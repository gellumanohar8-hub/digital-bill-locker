-- ============================================================================
-- DIGITAL BILL LOCKER - ROW LEVEL SECURITY (002_rls_policies.sql)
-- ============================================================================

-- Enable RLS on all tables
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bills ENABLE ROW LEVEL SECURITY;

-- ----------------------------------------------------------------------------
-- PROFILES POLICIES
-- ----------------------------------------------------------------------------
-- Users can only read their own profile
CREATE POLICY "Users can view their own profile"
    ON public.profiles
    FOR SELECT
    USING (auth.uid() = id);

-- Users can only update their own profile
CREATE POLICY "Users can update their own profile"
    ON public.profiles
    FOR UPDATE
    USING (auth.uid() = id);

-- Users can insert their own profile (in case client inserts)
CREATE POLICY "Users can insert their own profile"
    ON public.profiles
    FOR INSERT
    WITH CHECK (auth.uid() = id);

-- ----------------------------------------------------------------------------
-- CATEGORIES POLICIES
-- ----------------------------------------------------------------------------
-- Users can view global default categories AND their own custom categories
CREATE POLICY "Users can view default or their own categories"
    ON public.categories
    FOR SELECT
    USING (is_default = true OR auth.uid() = user_id);

-- Users can create their own custom categories
CREATE POLICY "Users can insert their own categories"
    ON public.categories
    FOR INSERT
    WITH CHECK (auth.uid() = user_id AND is_default = false);

-- Users can update only their own custom categories
CREATE POLICY "Users can update their own custom categories"
    ON public.categories
    FOR UPDATE
    USING (auth.uid() = user_id AND is_default = false);

-- Users can delete only their own custom categories
CREATE POLICY "Users can delete their own custom categories"
    ON public.categories
    FOR DELETE
    USING (auth.uid() = user_id AND is_default = false);

-- ----------------------------------------------------------------------------
-- BILLS POLICIES
-- ----------------------------------------------------------------------------
-- Users can only view their own bills
CREATE POLICY "Users can view their own bills"
    ON public.bills
    FOR SELECT
    USING (auth.uid() = user_id);

-- Users can only insert bills for themselves
CREATE POLICY "Users can insert their own bills"
    ON public.bills
    FOR INSERT
    WITH CHECK (auth.uid() = user_id);

-- Users can only update their own bills
CREATE POLICY "Users can update their own bills"
    ON public.bills
    FOR UPDATE
    USING (auth.uid() = user_id);

-- Users can only delete their own bills
CREATE POLICY "Users can delete their own bills"
    ON public.bills
    FOR DELETE
    USING (auth.uid() = user_id);
