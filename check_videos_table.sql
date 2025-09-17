-- Check current videos table structure
-- Run this in Supabase SQL Editor first

-- Show current table structure
SELECT 
    column_name, 
    data_type, 
    is_nullable, 
    column_default,
    ordinal_position
FROM information_schema.columns 
WHERE table_name = 'videos' 
ORDER BY ordinal_position;

-- Show table constraints
SELECT 
    constraint_name,
    constraint_type,
    table_name
FROM information_schema.table_constraints 
WHERE table_name = 'videos';

-- Show sample data (first 3 rows)
SELECT * FROM videos LIMIT 3;
