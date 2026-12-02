-- ============================================================================
-- DIGITAL BILL LOCKER - STORAGE POLICIES (003_storage_policies.sql)
-- ============================================================================

-- 1. CREATE PRIVATE BUCKET: bill-images
-- Note: You can create this bucket in the Supabase Dashboard > Storage > New Bucket,
-- name: 'bill-images', and set Public Bucket: OFF (Private).
INSERT INTO storage.buckets (id, name, public)
VALUES ('bill-images', 'bill-images', false)
ON CONFLICT (id) DO UPDATE SET public = false;

-- Enable RLS on storage.objects
ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;

-- 2. UPLOAD POLICY: Users can only upload into their own folder: user_id/*
CREATE POLICY "Allow authenticated user to upload bill images in their folder"
    ON storage.objects
    FOR INSERT
    TO authenticated
    WITH CHECK (
        bucket_id = 'bill-images' AND
        (storage.foldername(name))[1] = auth.uid()::text
    );

-- 3. SELECT / VIEW POLICY: Users can only view images in their own folder: user_id/*
CREATE POLICY "Allow authenticated user to view their own bill images"
    ON storage.objects
    FOR SELECT
    TO authenticated
    USING (
        bucket_id = 'bill-images' AND
        (storage.foldername(name))[1] = auth.uid()::text
    );

-- 4. UPDATE POLICY: Users can update/replace images in their own folder
CREATE POLICY "Allow authenticated user to update their own bill images"
    ON storage.objects
    FOR UPDATE
    TO authenticated
    USING (
        bucket_id = 'bill-images' AND
        (storage.foldername(name))[1] = auth.uid()::text
    );

-- 5. DELETE POLICY: Users can delete images in their own folder
CREATE POLICY "Allow authenticated user to delete their own bill images"
    ON storage.objects
    FOR DELETE
    TO authenticated
    USING (
        bucket_id = 'bill-images' AND
        (storage.foldername(name))[1] = auth.uid()::text
    );
