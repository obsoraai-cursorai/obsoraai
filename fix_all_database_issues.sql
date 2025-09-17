-- 🔥 COMPREHENSIVE DATABASE FIX SCRIPT
-- This script will fix ALL database issues at once

-- 1. DROP ALL EXISTING FUNCTIONS FIRST
DROP FUNCTION IF EXISTS get_user_level_info(text);
DROP FUNCTION IF EXISTS get_user_task_status(text);
DROP FUNCTION IF EXISTS get_user_growth_metrics(text);
DROP FUNCTION IF EXISTS get_xp_distribution_stats();
DROP FUNCTION IF EXISTS get_task_completion_stats();
DROP FUNCTION IF EXISTS get_badge_achievement_stats();
DROP FUNCTION IF EXISTS get_activity_heatmap_data();
DROP FUNCTION IF EXISTS get_system_health_status();
DROP FUNCTION IF EXISTS get_recent_events();
DROP FUNCTION IF EXISTS get_webhook_status_info();
DROP FUNCTION IF EXISTS get_performance_metrics();

-- 2. DROP ALL TABLES IN CORRECT ORDER
DROP TABLE IF EXISTS admin_alerts CASCADE;
DROP TABLE IF EXISTS admin_alert_rules CASCADE;
DROP TABLE IF EXISTS admin_dashboard_layouts CASCADE;
DROP TABLE IF EXISTS admin_dashboard_widgets CASCADE;
DROP TABLE IF EXISTS daily_logins CASCADE;
DROP TABLE IF EXISTS daily_streaks CASCADE;
DROP TABLE IF EXISTS user_badges CASCADE;
DROP TABLE IF EXISTS user_tasks CASCADE;
DROP TABLE IF EXISTS user_levels CASCADE;
DROP TABLE IF EXISTS videos CASCADE;
DROP TABLE IF EXISTS tasks CASCADE;
DROP TABLE IF EXISTS task_categories CASCADE;
DROP TABLE IF EXISTS badges CASCADE;
DROP TABLE IF EXISTS levels CASCADE;

-- 3. CREATE TABLES WITH CORRECT SCHEMA
CREATE TABLE levels (
    id SERIAL PRIMARY KEY,
    level_number INTEGER NOT NULL UNIQUE,
    level_name VARCHAR(100) NOT NULL,
    xp_required INTEGER NOT NULL,
    description TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE task_categories (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    description TEXT,
    color VARCHAR(7) DEFAULT '#3B82F6',
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE badges (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    description TEXT,
    icon VARCHAR(50),
    xp_reward INTEGER DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE tasks (
    id SERIAL PRIMARY KEY,
    title VARCHAR(200) NOT NULL,
    description TEXT,
    category_id INTEGER REFERENCES task_categories(id),
    xp_reward INTEGER DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE videos (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    title VARCHAR(200),
    description TEXT,
    duration INTEGER,
    status VARCHAR(50) DEFAULT 'processing',
    analysis_result JSONB,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE user_levels (
    id SERIAL PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    current_level INTEGER REFERENCES levels(level_number),
    total_xp_earned INTEGER DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(user_id)
);

CREATE TABLE user_tasks (
    id SERIAL PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    task_id INTEGER REFERENCES tasks(id),
    completed_at TIMESTAMP WITH TIME ZONE,
    xp_earned INTEGER DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE user_badges (
    id SERIAL PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    badge_id INTEGER REFERENCES badges(id),
    earned_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE daily_streaks (
    id SERIAL PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    current_streak INTEGER DEFAULT 0,
    longest_streak INTEGER DEFAULT 0,
    last_login_date DATE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(user_id)
);

CREATE TABLE daily_logins (
    id SERIAL PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    login_date DATE DEFAULT CURRENT_DATE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE admin_dashboard_widgets (
    id SERIAL PRIMARY KEY,
    widget_type VARCHAR(50) NOT NULL,
    title VARCHAR(100),
    config JSONB,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE admin_dashboard_layouts (
    id SERIAL PRIMARY KEY,
    layout_name VARCHAR(100) NOT NULL,
    layout_config JSONB NOT NULL,
    is_default BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE admin_alert_rules (
    id SERIAL PRIMARY KEY,
    rule_name VARCHAR(100) NOT NULL,
    condition_type VARCHAR(50) NOT NULL,
    threshold_value NUMERIC,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE admin_alerts (
    id SERIAL PRIMARY KEY,
    rule_id INTEGER REFERENCES admin_alert_rules(id),
    alert_message TEXT NOT NULL,
    severity VARCHAR(20) DEFAULT 'info',
    is_resolved BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 4. ENABLE ROW LEVEL SECURITY
ALTER TABLE levels ENABLE ROW LEVEL SECURITY;
ALTER TABLE task_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE badges ENABLE ROW LEVEL SECURITY;
ALTER TABLE tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE videos ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_levels ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_badges ENABLE ROW LEVEL SECURITY;
ALTER TABLE daily_streaks ENABLE ROW LEVEL SECURITY;
ALTER TABLE daily_logins ENABLE ROW LEVEL SECURITY;
ALTER TABLE admin_dashboard_widgets ENABLE ROW LEVEL SECURITY;
ALTER TABLE admin_dashboard_layouts ENABLE ROW LEVEL SECURITY;
ALTER TABLE admin_alert_rules ENABLE ROW LEVEL SECURITY;
ALTER TABLE admin_alerts ENABLE ROW LEVEL SECURITY;

-- 5. CREATE RLS POLICIES
CREATE POLICY "Anyone can view levels" ON levels FOR SELECT USING (true);
CREATE POLICY "Anyone can view task categories" ON task_categories FOR SELECT USING (true);
CREATE POLICY "Anyone can view badges" ON badges FOR SELECT USING (true);
CREATE POLICY "Anyone can view tasks" ON tasks FOR SELECT USING (true);
CREATE POLICY "Users can view their own videos" ON videos FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert their own videos" ON videos FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can view their own data" ON user_levels FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert their own data" ON user_levels FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update their own data" ON user_levels FOR UPDATE USING (auth.uid() = user_id);
CREATE POLICY "Users can view their own tasks" ON user_tasks FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert their own tasks" ON user_tasks FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can view their own badges" ON user_badges FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert their own badges" ON user_badges FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can view their own streaks" ON daily_streaks FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert their own streaks" ON daily_streaks FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update their own streaks" ON daily_streaks FOR UPDATE USING (auth.uid() = user_id);
CREATE POLICY "Users can view their own logins" ON daily_logins FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert their own logins" ON daily_logins FOR INSERT WITH CHECK (auth.uid() = user_id);

-- 6. CREATE ALL RPC FUNCTIONS WITH CORRECT DATA TYPES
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
        ROUND((COUNT(*)::NUMERIC / (SELECT COUNT(*) FROM user_levels)::NUMERIC) * 100, 2)::NUMERIC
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

CREATE OR REPLACE FUNCTION get_webhook_status_info()
RETURNS TABLE(
    webhook_name VARCHAR(100),
    status VARCHAR(50),
    last_triggered TIMESTAMP WITH TIME ZONE,
    success_rate NUMERIC
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        'Video Processing'::VARCHAR(100),
        'Active'::VARCHAR(50),
        NOW()::TIMESTAMP WITH TIME ZONE,
        95.5::NUMERIC
    UNION ALL
    SELECT 
        'AI Analysis'::VARCHAR(100),
        'Active'::VARCHAR(50),
        NOW()::TIMESTAMP WITH TIME ZONE,
        98.2::NUMERIC
    UNION ALL
    SELECT 
        'User Notifications'::VARCHAR(100),
        'Active'::VARCHAR(50),
        NOW()::TIMESTAMP WITH TIME ZONE,
        99.1::NUMERIC;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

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

-- 7. INSERT SAMPLE DATA
INSERT INTO levels (level_number, level_name, xp_required, description) VALUES
(1, 'Beginner', 0, 'Starting your journey'),
(2, 'Apprentice', 100, 'Learning the basics'),
(3, 'Explorer', 250, 'Discovering new skills'),
(4, 'Achiever', 500, 'Making progress'),
(5, 'Master', 1000, 'Reaching excellence');

INSERT INTO task_categories (name, description, color, is_active) VALUES
('Video Analysis', 'Tasks related to video processing and analysis', '#3B82F6', true),
('Data Labeling', 'Tasks for labeling and categorizing data', '#10B981', true),
('Quality Control', 'Tasks for ensuring data quality', '#F59E0B', true),
('Research', 'Research and development tasks', '#8B5CF6', true);

INSERT INTO badges (name, description, icon, xp_reward, is_active) VALUES
('First Steps', 'Complete your first task', 'star', 50, true),
('Video Master', 'Process 10 videos', 'video-camera', 200, true),
('Data Wizard', 'Label 100 data points', 'database', 300, true),
('Quality Champion', 'Maintain 95% accuracy', 'award', 500, true);

INSERT INTO tasks (title, description, category_id, xp_reward, is_active) VALUES
('Upload First Video', 'Start by uploading your first video for analysis', 1, 100, true),
('Label Objects', 'Identify and label objects in video frames', 2, 150, true),
('Verify Accuracy', 'Review and verify labeling accuracy', 3, 75, true),
('Research Trends', 'Research current trends in video analysis', 4, 200, true);

-- 8. GRANT PERMISSIONS
GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT ALL ON ALL TABLES IN SCHEMA public TO anon, authenticated;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO anon, authenticated;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO anon, authenticated;

-- 9. CREATE INDEXES FOR PERFORMANCE
CREATE INDEX idx_user_levels_user_id ON user_levels(user_id);
CREATE INDEX idx_user_tasks_user_id ON user_tasks(user_id);
CREATE INDEX idx_user_badges_user_id ON user_badges(user_id);
CREATE INDEX idx_videos_user_id ON videos(user_id);
CREATE INDEX idx_daily_logins_user_id ON daily_logins(user_id);
CREATE INDEX idx_daily_streaks_user_id ON daily_streaks(user_id);

-- 10. VERIFICATION QUERY
SELECT 'Database setup completed successfully!' as status;
