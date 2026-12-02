-- ============================================================================
-- DIGITAL BILL LOCKER - FIX STORAGE RLS POLICY (004_fix_storage_policy.sql)
-- Run this in Supabase Dashboard > SQL Editor to allow saving bill images
-- ============================================================================

-- 1. Ensure the bill-images bucket exists and is public
INSERT INTO storage.buckets (id, name, public)
VALUES ('bill-images', 'bill-images', true)
ON CONFLICT (id) DO UPDATE SET public = true;

-- 2. Drop any previous conflicting policies on bill-images
DROP POLICY IF EXISTS "Public and Authenticated bill images" ON storage.objects;
DROP POLICY IF EXISTS "Allow authenticated user to upload bill images" ON storage.objects;
DROP POLICY IF EXISTS "Allow authenticated user to view bill images" ON storage.objects;
DROP POLICY IF EXISTS "Allow all for bill-images" ON storage.objects;

-- 3. Allow full access (upload, view, update, delete) to the bill-images bucket
CREATE POLICY "Allow all for bill-images"
ON storage.objects
FOR ALL
USING (bucket_id = 'bill-images')
WITH CHECK (bucket_id = 'bill-images');
