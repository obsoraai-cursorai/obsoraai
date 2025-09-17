-- 🔍 CHECK ALL DASHBOARD FUNCTIONS
-- Bu script dashboard'daki tüm XP ve puan toplama fonksiyonlarını kontrol eder

-- 1. Mevcut tüm RPC functions'ları listele
SELECT 
    'ALL FUNCTIONS' as check_type,
    proname as function_name,
    proargtypes::regtype[] as parameter_types,
    CASE 
        WHEN proname LIKE '%xp%' OR proname LIKE '%level%' OR proname LIKE '%badge%' OR proname LIKE '%task%' OR proname LIKE '%user%'
        THEN 'DASHBOARD FUNCTION'
        ELSE 'OTHER FUNCTION'
    END as function_category
FROM pg_proc 
WHERE pronamespace = (SELECT oid FROM pg_namespace WHERE nspname = 'public')
ORDER BY function_category DESC, proname;

-- 2. XP ve Level ile ilgili functions'ları detaylı kontrol et
SELECT 
    'XP & LEVEL FUNCTIONS' as check_type,
    proname as function_name,
    proargtypes::regtype[] as parameter_types,
    CASE 
        WHEN proname = 'award_xp' THEN 'XP AWARD - CRITICAL'
        WHEN proname = 'get_user_level_info' THEN 'USER LEVEL INFO - CRITICAL'
        WHEN proname = 'get_user_growth_metrics' THEN 'USER GROWTH - CRITICAL'
        WHEN proname = 'get_xp_distribution_stats' THEN 'XP DISTRIBUTION - CRITICAL'
        ELSE 'OTHER XP FUNCTION'
    END as importance
FROM pg_proc 
WHERE pronamespace = (SELECT oid FROM pg_namespace WHERE nspname = 'public')
AND (proname LIKE '%xp%' OR proname LIKE '%level%' OR proname LIKE '%growth%')
ORDER BY importance DESC, proname;

-- 3. Task ve Badge functions'ları kontrol et
SELECT 
    'TASK & BADGE FUNCTIONS' as check_type,
    proname as function_name,
    proargtypes::regtype[] as parameter_types,
    CASE 
        WHEN proname = 'get_user_task_status' THEN 'USER TASK STATUS - CRITICAL'
        WHEN proname = 'get_task_completion_stats' THEN 'TASK COMPLETION - CRITICAL'
        WHEN proname = 'get_badge_achievement_stats' THEN 'BADGE ACHIEVEMENT - CRITICAL'
        ELSE 'OTHER TASK/BADGE FUNCTION'
    END as importance
FROM pg_proc 
WHERE pronamespace = (SELECT oid FROM pg_namespace WHERE nspname = 'public')
AND (proname LIKE '%task%' OR proname LIKE '%badge%')
ORDER BY importance DESC, proname;

-- 4. Activity ve System functions'ları kontrol et
SELECT 
    'ACTIVITY & SYSTEM FUNCTIONS' as check_type,
    proname as function_name,
    proargtypes::regtype[] as parameter_types,
    CASE 
        WHEN proname = 'get_activity_heatmap_data' THEN 'ACTIVITY HEATMAP - CRITICAL'
        WHEN proname = 'get_system_health_status' THEN 'SYSTEM HEALTH - CRITICAL'
        WHEN proname = 'get_recent_events' THEN 'RECENT EVENTS - CRITICAL'
        WHEN proname = 'get_performance_metrics' THEN 'PERFORMANCE METRICS - CRITICAL'
        ELSE 'OTHER ACTIVITY FUNCTION'
    END as importance
FROM pg_proc 
WHERE pronamespace = (SELECT oid FROM pg_namespace WHERE nspname = 'public')
AND (proname LIKE '%activity%' OR proname LIKE '%system%' OR proname LIKE '%recent%' OR proname LIKE '%performance%')
ORDER BY importance DESC, proname;

-- 5. Eksik olan kritik functions'ları kontrol et
SELECT 
    'MISSING CRITICAL FUNCTIONS' as check_type,
    'get_user_level_info' as function_name,
    'text' as expected_parameter,
    CASE 
        WHEN EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'get_user_level_info' AND proargtypes::regtype[] = '{text}') 
        THEN 'EXISTS' 
        ELSE 'MISSING' 
    END as status
UNION ALL
SELECT 
    'MISSING CRITICAL FUNCTIONS' as check_type,
    'get_user_task_status' as function_name,
    'text' as expected_parameter,
    CASE 
        WHEN EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'get_user_task_status' AND proargtypes::regtype[] = '{text}') 
        THEN 'EXISTS' 
        ELSE 'MISSING' 
    END as status
UNION ALL
SELECT 
    'MISSING CRITICAL FUNCTIONS' as check_type,
    'award_xp' as function_name,
    'integer,text,text,text' as expected_parameter,
    CASE 
        WHEN EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'award_xp' AND proargtypes::regtype[] = '{integer,text,text,text}') 
        THEN 'EXISTS' 
        ELSE 'MISSING' 
    END as status;

-- 6. Function test - award_xp function'ı test et
SELECT 
    'FUNCTION TEST' as test_type,
    'award_xp' as function_name,
    CASE 
        WHEN EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'award_xp') 
        THEN 'EXISTS - Ready to test' 
        ELSE 'MISSING - Need to create' 
    END as status;

-- 7. Sonuç özeti
SELECT 
    'SUMMARY' as summary_type,
    COUNT(*) as total_functions,
    COUNT(CASE WHEN proname LIKE '%xp%' OR proname LIKE '%level%' OR proname LIKE '%task%' OR proname LIKE '%badge%' THEN 1 END) as dashboard_functions,
    COUNT(CASE WHEN proname = 'award_xp' THEN 1 END) as award_xp_exists,
    COUNT(CASE WHEN proname = 'get_user_level_info' THEN 1 END) as level_info_exists,
    COUNT(CASE WHEN proname = 'get_user_task_status' THEN 1 END) as task_status_exists
FROM pg_proc 
WHERE pronamespace = (SELECT oid FROM pg_namespace WHERE nspname = 'public');
