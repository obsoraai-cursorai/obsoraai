-- 🔍 DATABASE'DE VİDEOLAR VAR MI KONTROL SCRIPTI

-- 1. Tüm videoları listele
SELECT 
    id,
    user_id,
    title,
    description,
    status,
    created_at,
    analysis_result IS NOT NULL as has_analysis
FROM videos 
ORDER BY created_at DESC;

-- 2. Sizin user ID'niz ile videoları kontrol et
SELECT 
    id,
    title,
    description,
    status,
    created_at,
    analysis_result IS NOT NULL as has_analysis
FROM videos 
WHERE user_id = 'da09606e-3030-4fed-bd02-4f0e0db1d793'::UUID
ORDER BY created_at DESC;

-- 3. Video sayısını kontrol et
SELECT 
    COUNT(*) as total_videos,
    COUNT(CASE WHEN user_id = 'da09606e-3030-4fed-bd02-4f0e0db1d793'::UUID THEN 1 END) as your_videos,
    COUNT(CASE WHEN analysis_result IS NOT NULL THEN 1 END) as videos_with_analysis
FROM videos;

-- 4. Son 24 saatte yüklenen videolar
SELECT 
    id,
    title,
    status,
    created_at
FROM videos 
WHERE created_at >= NOW() - INTERVAL '24 hours'
ORDER BY created_at DESC;
