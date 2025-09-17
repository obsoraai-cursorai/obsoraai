-- 🧹 CLEAN DUPLICATE FUNCTIONS AND FIX COLUMNS

-- 1. Drop ALL existing functions to start clean
DROP FUNCTION IF EXISTS get_user_level_info(text);
DROP FUNCTION IF EXISTS get_user_level_info(uuid);
DROP FUNCTION IF EXISTS get_user_task_status(text);
DROP FUNCTION IF EXISTS get_user_task_status(uuid);
DROP FUNCTION IF EXISTS get_user_growth_metrics(text);
DROP FUNCTION IF EXISTS get_user_growth_metrics(uuid);
DROP FUNCTION IF EXISTS get_xp_distribution_stats();
DROP FUNCTION IF EXISTS get_task_completion_stats();
DROP FUNCTION IF EXISTS get_badge_achievement_stats();
DROP FUNCTION IF EXISTS get_activity_heatmap_data();
DROP FUNCTION IF EXISTS get_system_health_status();
DROP FUNCTION IF EXISTS get_recent_events();
DROP FUNCTION IF EXISTS get_webhook_status_info();
DROP FUNCTION IF EXISTS get_performance_metrics();

-- 2. Check and fix column names - only rename if they exist
DO $$
BEGIN
    -- Check if 'active' column exists in badges table
    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'badges' AND column_name = 'active') THEN
        ALTER TABLE badges RENAME COLUMN active TO is_active;
    END IF;
    
    -- Check if 'active' column exists in tasks table
    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'tasks' AND column_name = 'active') THEN
        ALTER TABLE tasks RENAME COLUMN active TO is_active;
    END IF;
    
    -- Check if 'active' column exists in task_categories table
    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'task_categories' AND column_name = 'active') THEN
        ALTER TABLE task_categories RENAME COLUMN active TO is_active;
    END IF;
END $$;

-- 3. Recreate functions with correct parameter types (TEXT only)
CREATE OR REPLACE FUNCTION get_user_level_info(p_user_id text)
RETURNS TABLE(
    user_id UUID,
    current_level INTEGER,
    total_xp_earned INTEGER,
    next_level_xp INTEGER,
    level_progress NUMERIC
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        ul.user_id,
        ul.current_level,
        ul.total_xp_earned,
        COALESCE(l.xp_required, 0)::INTEGER,
        CASE 
            WHEN l.xp_required > 0 THEN 
                ROUND(((ul.total_xp_earned::NUMERIC / l.xp_required::NUMERIC) * 100), 2)
            ELSE 0 
        END::NUMERIC
    FROM user_levels ul
    LEFT JOIN levels l ON l.level_number = ul.current_level + 1
    WHERE ul.user_id = p_user_id::UUID;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION get_user_task_status(p_user_id text)
RETURNS TABLE(
    task_id INTEGER,
    completed BOOLEAN,
    completed_at TIMESTAMP WITH TIME ZONE,
    xp_earned INTEGER
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        ut.task_id,
        ut.completed_at IS NOT NULL,
        ut.completed_at,
        COALESCE(ut.xp_earned, 0)::INTEGER
    FROM user_tasks ut
    WHERE ut.user_id = p_user_id::UUID;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION get_user_growth_metrics(p_user_id text)
RETURNS TABLE(
    total_xp INTEGER,
    level_count INTEGER,
    task_completion_rate NUMERIC,
    streak_days INTEGER
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        COALESCE(ul.total_xp_earned, 0)::INTEGER,
        COALESCE(ul.current_level, 0)::INTEGER,
        CASE 
            WHEN (SELECT COUNT(*) FROM tasks WHERE is_active = true) > 0 THEN
                ROUND(((SELECT COUNT(*) FROM user_tasks WHERE user_id = p_user_id::UUID AND completed_at IS NOT NULL)::NUMERIC / 
                       (SELECT COUNT(*) FROM tasks WHERE is_active = true)::NUMERIC) * 100, 2)
            ELSE 0 
        END::NUMERIC,
        COALESCE(ds.current_streak, 0)::INTEGER
    FROM user_levels ul
    LEFT JOIN daily_streaks ds ON ds.user_id = ul.user_id
    WHERE ul.user_id = p_user_id::UUID;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 4. Verify the cleanup
SELECT 'Functions cleaned successfully!' as status;

-- 5. Check if duplicates still exist
SELECT 
    proname as function_name,
    proargtypes::regtype[] as parameter_types
FROM pg_proc 
WHERE proname IN (
    'get_user_level_info',
    'get_user_task_status', 
    'get_user_growth_metrics'
)
ORDER BY proname;
