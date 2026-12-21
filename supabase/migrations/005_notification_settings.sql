-- ============================================================================
-- DIGITAL BILL LOCKER - NOTIFICATION PREFERENCES & RECORDS (005_notification_settings.sql)
-- ============================================================================

-- 1. Notification Preferences table
CREATE TABLE IF NOT EXISTS public.notifications_preferences (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL UNIQUE REFERENCES auth.users(id) ON DELETE CASCADE,
    reminders_enabled BOOLEAN NOT NULL DEFAULT true,
    default_reminder_days INTEGER NOT NULL DEFAULT 1 CHECK (default_reminder_days >= 0 AND default_reminder_days <= 30),
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

-- 2. Notification Records table (optional history tracking)
CREATE TABLE IF NOT EXISTS public.notification_records (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    related_type TEXT NOT NULL CHECK (related_type IN ('bill', 'emi')),
    related_id UUID NOT NULL,
    notification_title TEXT NOT NULL,
    scheduled_at TIMESTAMPTZ NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

CREATE INDEX IF NOT EXISTS idx_notif_prefs_user_id ON public.notifications_preferences(user_id);
CREATE INDEX IF NOT EXISTS idx_notif_records_user_id ON public.notification_records(user_id);

-- 3. Enable RLS
ALTER TABLE public.notifications_preferences ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notification_records ENABLE ROW LEVEL SECURITY;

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
