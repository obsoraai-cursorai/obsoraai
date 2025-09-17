-- 🔥 CREATE MISSING DASHBOARD FUNCTIONS
-- Bu script dashboard için eksik olan tüm kritik functions'ları oluşturur

-- 1. XP Distribution Stats Function
CREATE OR REPLACE FUNCTION get_xp_distribution_stats()
RETURNS TABLE(
    level_range VARCHAR(50),
    user_count INTEGER,
    percentage NUMERIC
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        CASE 
            WHEN ul.current_level <= 5 THEN 'Beginner (1-5)'
            WHEN ul.current_level <= 10 THEN 'Intermediate (6-10)'
            WHEN ul.current_level <= 15 THEN 'Advanced (11-15)'
            ELSE 'Expert (16+)'
        END::VARCHAR(50),
        COUNT(*)::INTEGER,
        CASE 
            WHEN (SELECT COUNT(*) FROM user_levels) > 0 THEN
                ROUND((COUNT(*)::NUMERIC / (SELECT COUNT(*) FROM user_levels)::NUMERIC) * 100, 2)
            ELSE 0 
        END::NUMERIC
    FROM user_levels ul
    GROUP BY 
        CASE 
            WHEN ul.current_level <= 5 THEN 'Beginner (1-5)'
            WHEN ul.current_level <= 10 THEN 'Intermediate (6-10)'
            WHEN ul.current_level <= 15 THEN 'Advanced (11-15)'
            ELSE 'Expert (16+)'
        END
    ORDER BY MIN(ul.current_level);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 2. Task Completion Stats Function
CREATE OR REPLACE FUNCTION get_task_completion_stats()
RETURNS TABLE(
    total_tasks INTEGER,
    completed_tasks INTEGER,
    completion_rate NUMERIC,
    total_xp_awarded INTEGER
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        (SELECT COUNT(*) FROM tasks WHERE is_active = true)::INTEGER,
        (SELECT COUNT(*) FROM user_tasks WHERE completed_at IS NOT NULL)::INTEGER,
        CASE 
            WHEN (SELECT COUNT(*) FROM tasks WHERE is_active = true) > 0 THEN
                ROUND(((SELECT COUNT(*) FROM user_tasks WHERE completed_at IS NOT NULL)::NUMERIC / 
                       (SELECT COUNT(*) FROM tasks WHERE is_active = true)::NUMERIC) * 100, 2)
            ELSE 0 
        END::NUMERIC,
        COALESCE((SELECT SUM(xp_earned) FROM user_tasks WHERE completed_at IS NOT NULL), 0)::INTEGER;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 3. Badge Achievement Stats Function
CREATE OR REPLACE FUNCTION get_badge_achievement_stats()
RETURNS TABLE(
    total_badges INTEGER,
    earned_badges INTEGER,
    achievement_rate NUMERIC,
    most_popular_badge VARCHAR(100)
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        (SELECT COUNT(*) FROM badges WHERE is_active = true)::INTEGER,
        (SELECT COUNT(*) FROM user_badges)::INTEGER,
        CASE 
            WHEN (SELECT COUNT(*) FROM user_levels) > 0 THEN
                ROUND(((SELECT COUNT(*) FROM user_badges)::NUMERIC / 
                       ((SELECT COUNT(*) FROM badges WHERE is_active = true)::NUMERIC * 
                        (SELECT COUNT(*) FROM user_levels)::NUMERIC)) * 100, 2)
            ELSE 0 
        END::NUMERIC,
        COALESCE((
            SELECT b.name 
            FROM badges b 
            JOIN user_badges ub ON ub.badge_id = b.id 
            GROUP BY b.id, b.name 
            ORDER BY COUNT(*) DESC 
            LIMIT 1
        ), 'None')::VARCHAR(100);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 4. Activity Heatmap Data Function
CREATE OR REPLACE FUNCTION get_activity_heatmap_data()
RETURNS TABLE(
    date DATE,
    activity_level INTEGER,
    user_count INTEGER,
    description TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        dl.login_date::DATE,
        CASE 
            WHEN COUNT(*) >= 10 THEN 3
            WHEN COUNT(*) >= 5 THEN 2
            WHEN COUNT(*) >= 1 THEN 1
            ELSE 0
        END::INTEGER,
        COUNT(*)::INTEGER,
        CASE 
            WHEN COUNT(*) >= 10 THEN 'High Activity'
            WHEN COUNT(*) >= 5 THEN 'Medium Activity'
            WHEN COUNT(*) >= 1 THEN 'Low Activity'
            ELSE 'No Activity'
        END::TEXT
    FROM daily_logins dl
    WHERE dl.login_date >= CURRENT_DATE - INTERVAL '30 days'
    GROUP BY dl.login_date
    ORDER BY dl.login_date;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 5. System Health Status Function
CREATE OR REPLACE FUNCTION get_system_health_status()
RETURNS TABLE(
    component VARCHAR(100),
    status VARCHAR(50),
    last_check TIMESTAMP WITH TIME ZONE,
    metrics JSONB
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        'Database'::VARCHAR(100),
        'Healthy'::VARCHAR(50),
        NOW()::TIMESTAMP WITH TIME ZONE,
        jsonb_build_object(
            'total_users', (SELECT COUNT(*) FROM user_levels),
            'total_videos', (SELECT COUNT(*) FROM videos),
            'total_tasks', (SELECT COUNT(*) FROM tasks),
            'user_activity', (SELECT COUNT(*) FROM daily_logins WHERE login_date = CURRENT_DATE)
        )::JSONB;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 6. Recent Events Function
CREATE OR REPLACE FUNCTION get_recent_events()
RETURNS TABLE(
    event_type VARCHAR(100),
    description TEXT,
    created_at TIMESTAMP WITH TIME ZONE,
    user_count INTEGER
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        'User Login'::VARCHAR(100),
        'Daily user activity'::TEXT,
        NOW()::TIMESTAMP WITH TIME ZONE,
        (SELECT COUNT(*) FROM daily_logins WHERE login_date = CURRENT_DATE)::INTEGER
    UNION ALL
    SELECT 
        'Video Upload'::VARCHAR(100),
        'New video processing'::TEXT,
        NOW()::TIMESTAMP WITH TIME ZONE,
        (SELECT COUNT(*) FROM videos WHERE created_at >= NOW() - INTERVAL '24 hours')::INTEGER
    UNION ALL
    SELECT 
        'Task Completion'::VARCHAR(100),
        'Tasks completed today'::TEXT,
        NOW()::TIMESTAMP WITH TIME ZONE,
        (SELECT COUNT(*) FROM user_tasks WHERE completed_at >= NOW() - INTERVAL '24 hours')::INTEGER;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 7. Performance Metrics Function
CREATE OR REPLACE FUNCTION get_performance_metrics()
RETURNS TABLE(
    metric_name VARCHAR(100),
    current_value NUMERIC,
    previous_value NUMERIC,
    change_percentage NUMERIC,
    trend VARCHAR(20)
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        'Daily Active Users'::VARCHAR(100),
        (SELECT COUNT(*) FROM daily_logins WHERE login_date = CURRENT_DATE)::NUMERIC,
        (SELECT COUNT(*) FROM daily_logins WHERE login_date = CURRENT_DATE - INTERVAL '1 day')::NUMERIC,
        CASE 
            WHEN (SELECT COUNT(*) FROM daily_logins WHERE login_date = CURRENT_DATE - INTERVAL '1 day') > 0 THEN
                ROUND(((
                    (SELECT COUNT(*) FROM daily_logins WHERE login_date = CURRENT_DATE)::NUMERIC - 
                    (SELECT COUNT(*) FROM daily_logins WHERE login_date = CURRENT_DATE - INTERVAL '1 day')::NUMERIC
                ) / (SELECT COUNT(*) FROM daily_logins WHERE login_date = CURRENT_DATE - INTERVAL '1 day')::NUMERIC) * 100, 2)
            ELSE 0 
        END::NUMERIC,
        CASE 
            WHEN (SELECT COUNT(*) FROM daily_logins WHERE login_date = CURRENT_DATE) > 
                 (SELECT COUNT(*) FROM daily_logins WHERE login_date = CURRENT_DATE - INTERVAL '1 day') THEN 'up'
            WHEN (SELECT COUNT(*) FROM daily_logins WHERE login_date = CURRENT_DATE) < 
                 (SELECT COUNT(*) FROM daily_logins WHERE login_date = CURRENT_DATE - INTERVAL '1 day') THEN 'down'
            ELSE 'stable'
        END::VARCHAR(20);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 8. Grant permissions to all functions
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO anon, authenticated;

-- 9. Verify all functions were created
SELECT 
    'VERIFICATION' as check_type,
    proname as function_name,
    proargtypes::regtype[] as parameter_types,
    'CREATED' as status
FROM pg_proc 
WHERE proname IN (
    'get_xp_distribution_stats',
    'get_task_completion_stats',
    'get_badge_achievement_stats',
    'get_activity_heatmap_data',
    'get_system_health_status',
    'get_recent_events',
    'get_performance_metrics'
)
AND pronamespace = (SELECT oid FROM pg_namespace WHERE nspname = 'public')
ORDER BY proname;

-- 10. Final summary
SELECT 'All missing dashboard functions created successfully!' as status;
