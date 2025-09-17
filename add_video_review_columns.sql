-- Migration: Add video review columns to videos table
-- Run this in Supabase SQL Editor

-- Add status column if it doesn't exist
DO $$ 
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'videos' AND column_name = 'status') THEN
        ALTER TABLE videos ADD COLUMN status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected', 'completed'));
        RAISE NOTICE 'Added status column to videos table';
    ELSE
        RAISE NOTICE 'status column already exists in videos table';
    END IF;
END $$;

-- Add review_notes column if it doesn't exist
DO $$ 
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'videos' AND column_name = 'review_notes') THEN
        ALTER TABLE videos ADD COLUMN review_notes TEXT;
        RAISE NOTICE 'Added review_notes column to videos table';
    ELSE
        RAISE NOTICE 'review_notes column already exists in videos table';
    END IF;
END $$;

-- Add reviewed_at column if it doesn't exist
DO $$ 
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'videos' AND column_name = 'reviewed_at') THEN
        ALTER TABLE videos ADD COLUMN reviewed_at TIMESTAMP WITH TIME ZONE;
        RAISE NOTICE 'Added reviewed_at column to videos table';
    ELSE
        RAISE NOTICE 'reviewed_at column already exists in videos table';
    END IF;
END $$;

-- Add reviewed_by column if it doesn't exist
DO $$ 
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'videos' AND column_name = 'reviewed_by') THEN
        ALTER TABLE videos ADD COLUMN reviewed_by UUID REFERENCES auth.users(id);
        RAISE NOTICE 'Added reviewed_by column to videos table';
    ELSE
        RAISE NOTICE 'reviewed_by column already exists in videos table';
    END IF;
END $$;

-- Update existing videos to have 'completed' status if they have any data
UPDATE videos 
SET status = 'completed' 
WHERE status IS NULL;

-- Show the updated table structure
SELECT column_name, data_type, is_nullable, column_default
FROM information_schema.columns 
WHERE table_name = 'videos' 
ORDER BY ordinal_position;
