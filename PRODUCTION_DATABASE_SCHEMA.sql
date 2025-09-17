-- =====================================================
-- OBSCURO MOBILE APP - PRODUCTION DATABASE SCHEMA
-- =====================================================
-- Domain: app.obsora.ai
-- Run this entire script in your Supabase SQL Editor

-- =====================================================
-- 1. CORE USER SYSTEM
-- =====================================================

-- Users table (XP and level system) - PRODUCTION READY
CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  username TEXT UNIQUE NOT NULL,
  total_xp BIGINT DEFAULT 0,
  level INTEGER DEFAULT 1,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- =====================================================
-- 2. XP SYSTEM
-- =====================================================

-- XP events table (XP gain logs)
CREATE TABLE IF NOT EXISTS xp_events (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  amount BIGINT NOT NULL,
  source TEXT NOT NULL CHECK (source IN ('login', 'task', 'admin', 'video_analysis', 'daily_streak', 'mission_chain', 'achievement')),
  description TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Levels table (level thresholds)
CREATE TABLE IF NOT EXISTS levels (
  level INTEGER PRIMARY KEY,
  required_xp BIGINT NOT NULL,
  title TEXT,
  description TEXT
);

-- Daily logins table
CREATE TABLE IF NOT EXISTS daily_logins (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  login_date DATE NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(user_id, login_date)
);

-- Daily streaks table
CREATE TABLE IF NOT EXISTS daily_streaks (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  current_streak INTEGER DEFAULT 0,
  longest_streak INTEGER DEFAULT 0,
  last_login_date DATE,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- =====================================================
-- 3. VIDEO SYSTEM
-- =====================================================

-- Videos table for storing AI-analyzed video metadata
CREATE TABLE IF NOT EXISTS videos (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  title TEXT NOT NULL,
  description TEXT,
  duration INTEGER DEFAULT 0, -- Duration in seconds
  frame_count INTEGER NOT NULL,
  ai_labels JSONB NOT NULL, -- Store the complete VideoAnalysisResult
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected', 'completed')),
  review_notes TEXT,
  reviewed_at TIMESTAMP WITH TIME ZONE,
  reviewed_by UUID REFERENCES users(id),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- =====================================================
-- 4. TASK SYSTEM
-- =====================================================

-- Tasks table
CREATE TABLE IF NOT EXISTS tasks (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  title TEXT NOT NULL,
  description TEXT,
  type TEXT NOT NULL CHECK (type IN ('daily', 'weekly', 'once', 'recurring')),
  xp_reward INTEGER DEFAULT 0,
  category TEXT DEFAULT 'general',
  requirements JSONB, -- Flexible requirements storage
  active BOOLEAN DEFAULT true,
  mission_chain_id UUID,
  prerequisite_task_id UUID REFERENCES tasks(id),
  referral_required BOOLEAN DEFAULT false,
  streak_requirement INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- User tasks table (task completion tracking)
CREATE TABLE IF NOT EXISTS user_tasks (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  task_id UUID NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  completed_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  xp_awarded INTEGER DEFAULT 0,
  UNIQUE(user_id, task_id)
);

-- =====================================================
-- 5. MISSION CHAIN SYSTEM
-- =====================================================

-- Mission chains table
CREATE TABLE IF NOT EXISTS mission_chains (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT,
  category TEXT DEFAULT 'story',
  difficulty TEXT DEFAULT 'easy' CHECK (difficulty IN ('easy', 'medium', 'hard', 'expert')),
  total_tasks INTEGER DEFAULT 1,
  completion_reward INTEGER DEFAULT 0,
  active BOOLEAN DEFAULT true,
  sort_order INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- User mission progress table
CREATE TABLE IF NOT EXISTS user_mission_progress (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  mission_chain_id UUID NOT NULL REFERENCES mission_chains(id) ON DELETE CASCADE,
  completed_tasks INTEGER DEFAULT 0,
  total_tasks INTEGER DEFAULT 0,
  is_completed BOOLEAN DEFAULT false,
  completed_at TIMESTAMP WITH TIME ZONE,
  started_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(user_id, mission_chain_id)
);

-- =====================================================
-- 6. ACHIEVEMENT SYSTEM
-- =====================================================

-- User achievements table
CREATE TABLE IF NOT EXISTS user_achievements (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  achievement_type TEXT NOT NULL, -- 'streak', 'video_count', 'xp_milestone', 'referral'
  achievement_value INTEGER NOT NULL,
  achieved_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  metadata JSONB,
  UNIQUE(user_id, achievement_type, achievement_value)
);

-- =====================================================
-- 7. REFERRAL SYSTEM
-- =====================================================

-- Referrals table
CREATE TABLE IF NOT EXISTS referrals (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  referrer_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  referred_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  referral_code TEXT NOT NULL,
  status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'completed', 'expired')),
  completed_at TIMESTAMP WITH TIME ZONE,
  reward_given BOOLEAN DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(referred_id)
);

-- =====================================================
-- 8. API CONFIGURATION SYSTEM
-- =====================================================

-- API configurations table for external services
CREATE TABLE IF NOT EXISTS api_configurations (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  service_name TEXT NOT NULL UNIQUE, -- 'huggingface', 'aws_s3', 'openai', etc.
  api_key TEXT NOT NULL,
  base_url TEXT,
  region TEXT, -- For AWS services
  bucket_name TEXT, -- For S3
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- =====================================================
-- 9. FILE STORAGE SYSTEM
-- =====================================================

-- File storage table for AWS S3 integration
CREATE TABLE IF NOT EXISTS file_storage (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  file_name TEXT NOT NULL,
  file_type TEXT NOT NULL, -- 'video', 'image', 'document'
  file_size BIGINT NOT NULL,
  s3_key TEXT NOT NULL, -- S3 object key
  s3_bucket TEXT NOT NULL,
  s3_region TEXT NOT NULL,
  public_url TEXT, -- Public URL for the file
  metadata JSONB, -- Additional file metadata
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- =====================================================
-- 10. INDEXES
-- =====================================================

-- Users indexes
CREATE INDEX IF NOT EXISTS idx_users_total_xp ON users(total_xp);
CREATE INDEX IF NOT EXISTS idx_users_level ON users(level);

-- XP events indexes
CREATE INDEX IF NOT EXISTS idx_xp_events_user_id ON xp_events(user_id);
CREATE INDEX IF NOT EXISTS idx_xp_events_created_at ON xp_events(created_at);

-- Daily logins indexes
CREATE INDEX IF NOT EXISTS idx_daily_logins_user_date ON daily_logins(user_id, login_date);
CREATE INDEX IF NOT EXISTS idx_daily_streaks_user_id ON daily_streaks(user_id);

-- Videos indexes
CREATE INDEX IF NOT EXISTS idx_videos_user_id ON videos(user_id);
CREATE INDEX IF NOT EXISTS idx_videos_created_at ON videos(created_at);

-- Tasks indexes
CREATE INDEX IF NOT EXISTS idx_tasks_mission_chain ON tasks(mission_chain_id);
CREATE INDEX IF NOT EXISTS idx_tasks_prerequisite ON tasks(prerequisite_task_id);
CREATE INDEX IF NOT EXISTS idx_user_tasks_user_id ON user_tasks(user_id);

-- Mission chain indexes
CREATE INDEX IF NOT EXISTS idx_user_mission_progress_user_id ON user_mission_progress(user_id);
CREATE INDEX IF NOT EXISTS idx_user_mission_progress_chain_id ON user_mission_progress(mission_chain_id);

-- Achievement indexes
CREATE INDEX IF NOT EXISTS idx_user_achievements_user_id ON user_achievements(user_id);
CREATE INDEX IF NOT EXISTS idx_user_achievements_type ON user_achievements(achievement_type);

-- Referral indexes
CREATE INDEX IF NOT EXISTS idx_referrals_referrer_id ON referrals(referrer_id);
CREATE INDEX IF NOT EXISTS idx_referrals_referred_id ON referrals(referred_id);
CREATE INDEX IF NOT EXISTS idx_referrals_code ON referrals(referral_code);

-- File storage indexes
CREATE INDEX IF NOT EXISTS idx_file_storage_user_id ON file_storage(user_id);
CREATE INDEX IF NOT EXISTS idx_file_storage_s3_key ON file_storage(s3_key);

-- =====================================================
-- 11. ROW LEVEL SECURITY (RLS)
-- =====================================================

-- Enable RLS on all tables
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE xp_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE levels ENABLE ROW LEVEL SECURITY;
ALTER TABLE daily_logins ENABLE ROW LEVEL SECURITY;
ALTER TABLE daily_streaks ENABLE ROW LEVEL SECURITY;
ALTER TABLE videos ENABLE ROW LEVEL SECURITY;
ALTER TABLE tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE mission_chains ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_mission_progress ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_achievements ENABLE ROW LEVEL SECURITY;
ALTER TABLE referrals ENABLE ROW LEVEL SECURITY;
ALTER TABLE api_configurations ENABLE ROW LEVEL SECURITY;
ALTER TABLE file_storage ENABLE ROW LEVEL SECURITY;

-- =====================================================
-- 12. RLS POLICIES - PRODUCTION READY
-- =====================================================

-- Users policies
CREATE POLICY "Users can view own data" ON users
  FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update own data" ON users
  FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Users can insert own data" ON users
  FOR INSERT WITH CHECK (auth.uid() = id);

-- XP Events policies
CREATE POLICY "Users can view own XP events" ON xp_events
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own XP events" ON xp_events
  FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Levels policies (public read)
CREATE POLICY "Anyone can view levels" ON levels
  FOR SELECT USING (true);

-- Daily logins policies
CREATE POLICY "Users can view own daily logins" ON daily_logins
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own daily logins" ON daily_logins
  FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Daily streaks policies
CREATE POLICY "Users can view own daily streaks" ON daily_streaks
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can update own daily streaks" ON daily_streaks
  FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own daily streaks" ON daily_streaks
  FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Videos policies
CREATE POLICY "Users can view own videos" ON videos
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own videos" ON videos
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own videos" ON videos
  FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can delete own videos" ON videos
  FOR DELETE USING (auth.uid() = user_id);

-- Tasks policies (public read for active tasks)
CREATE POLICY "Anyone can view active tasks" ON tasks
  FOR SELECT USING (active = true);

-- User tasks policies
CREATE POLICY "Users can view own user tasks" ON user_tasks
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own user tasks" ON user_tasks
  FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Mission chains policies (public read for active chains)
CREATE POLICY "Anyone can view active mission chains" ON mission_chains
  FOR SELECT USING (active = true);

-- User mission progress policies
CREATE POLICY "Users can view own mission progress" ON user_mission_progress
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own mission progress" ON user_mission_progress
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own mission progress" ON user_mission_progress
  FOR UPDATE USING (auth.uid() = user_id);

-- User achievements policies
CREATE POLICY "Users can view own achievements" ON user_achievements
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own achievements" ON user_achievements
  FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Referrals policies
CREATE POLICY "Users can view own referrals" ON referrals
  FOR SELECT USING (auth.uid() = referrer_id OR auth.uid() = referred_id);

CREATE POLICY "Users can insert own referrals" ON referrals
  FOR INSERT WITH CHECK (auth.uid() = referrer_id);

CREATE POLICY "Users can update own referrals" ON referrals
  FOR UPDATE USING (auth.uid() = referrer_id OR auth.uid() = referred_id);

-- API configurations policies (admin only)
CREATE POLICY "Only service role can view API configs" ON api_configurations
  FOR SELECT USING (auth.role() = 'service_role');

CREATE POLICY "Only service role can insert API configs" ON api_configurations
  FOR INSERT WITH CHECK (auth.role() = 'service_role');

CREATE POLICY "Only service role can update API configs" ON api_configurations
  FOR UPDATE USING (auth.role() = 'service_role');

-- File storage policies
CREATE POLICY "Users can view own files" ON file_storage
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own files" ON file_storage
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own files" ON file_storage
  FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can delete own files" ON file_storage
  FOR DELETE USING (auth.uid() = user_id);

-- =====================================================
-- 13. TRIGGERS
-- =====================================================

-- Updated_at trigger function
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ language 'plpgsql';

-- Apply updated_at triggers
CREATE TRIGGER update_users_updated_at
  BEFORE UPDATE ON users
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_daily_streaks_updated_at
  BEFORE UPDATE ON daily_streaks
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_videos_updated_at
  BEFORE UPDATE ON videos
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_user_mission_progress_updated_at
  BEFORE UPDATE ON user_mission_progress
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_api_configurations_updated_at
  BEFORE UPDATE ON api_configurations
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- =====================================================
-- 14. INITIAL DATA - PRODUCTION READY
-- =====================================================

-- Insert level data (1-50 levels) - REALISTIC XP VALUES
INSERT INTO levels (level, required_xp, title, description) VALUES
(1, 0, 'Newcomer', 'Welcome to your Obscuro journey!'),
(2, 100, 'Student', 'Taking your first steps'),
(3, 250, 'Apprentice', 'Learning the ropes'),
(4, 500, 'Aspiring Master', 'Getting experienced'),
(5, 800, 'Master', 'Mastering the system'),
(6, 1200, 'Expert', 'Becoming a true expert'),
(7, 1700, 'Professional', 'Working at professional level'),
(8, 2300, 'Veteran', 'Long-time practitioner'),
(9, 3000, 'Legend', 'You are legendary'),
(10, 4000, 'Legendary Master', 'Legendary level mastery'),
(11, 5000, 'Sacred', 'Working at sacred level'),
(12, 6500, 'Divine', 'Divine level mastery'),
(13, 8000, 'Cosmic', 'Working at cosmic level'),
(14, 10000, 'Universal', 'Universal level mastery'),
(15, 12500, 'Infinite', 'Working at infinite level'),
(16, 15000, 'Transcendent', 'Transcendent level mastery'),
(17, 18000, 'Dimensional', 'Dimensional level mastery'),
(18, 22000, 'Reality Transcendent', 'Reality transcendent mastery'),
(19, 27000, 'Absolute', 'Working at absolute level'),
(20, 35000, 'Divine', 'Divine level mastery'),
(21, 45000, 'Creator', 'Creator level mastery'),
(22, 60000, 'Destroyer', 'Destroyer level mastery'),
(23, 80000, 'Balancer', 'Balancer level mastery'),
(24, 100000, 'Protector', 'Protector level mastery'),
(25, 150000, 'Savior', 'Savior level mastery'),
(26, 200000, 'Hero', 'Hero level mastery'),
(27, 300000, 'Legendary Hero', 'Legendary hero level'),
(28, 500000, 'Sacred Hero', 'Sacred hero level'),
(29, 1000000, 'Divine Hero', 'Divine hero level'),
(30, 2000000, 'Cosmic Hero', 'Cosmic hero level'),
(31, 5000000, 'Universal Hero', 'Universal hero level'),
(32, 10000000, 'Infinite Hero', 'Infinite hero level'),
(33, 20000000, 'Transcendent Hero', 'Transcendent hero level'),
(34, 50000000, 'Dimensional Hero', 'Dimensional hero level'),
(35, 100000000, 'Reality Transcendent Hero', 'Reality transcendent hero'),
(36, 200000000, 'Absolute Hero', 'Absolute hero level'),
(37, 500000000, 'Divine Hero', 'Divine hero level'),
(38, 1000000000, 'Creator Hero', 'Creator hero level'),
(39, 2000000000, 'Destroyer Hero', 'Destroyer hero level'),
(40, 5000000000, 'Balancer Hero', 'Balancer hero level'),
(41, 10000000000, 'Protector Hero', 'Protector hero level'),
(42, 20000000000, 'Savior Hero', 'Savior hero level'),
(43, 50000000000, 'Legendary Hero', 'Legendary hero level'),
(44, 100000000000, 'Sacred Hero', 'Sacred hero level'),
(45, 200000000000, 'Divine Hero', 'Divine hero level'),
(46, 500000000000, 'Cosmic Hero', 'Cosmic hero level'),
(47, 1000000000000, 'Universal Hero', 'Universal hero level'),
(48, 2000000000000, 'Infinite Hero', 'Infinite hero level'),
(49, 5000000000000, 'Transcendent Hero', 'Transcendent hero level'),
(50, 10000000000000, 'Obscuro Master', 'Complete mastery of the Obscuro system!');

-- Insert mission chains
INSERT INTO mission_chains (name, description, category, difficulty, total_tasks, completion_reward, sort_order) VALUES
('Video Master Path', 'Master video analysis', 'video', 'easy', 5, 100, 1),
('Login Warrior', 'Maintain daily login streaks', 'streak', 'medium', 7, 200, 2),
('XP Collector', 'Master XP collection', 'milestone', 'hard', 10, 500, 3),
('Social Butterfly', 'Invite friends and build community', 'social', 'expert', 3, 1000, 4),
('Obscuro Legend', 'Complete all core systems', 'master', 'expert', 15, 2000, 5);

-- Insert basic tasks
INSERT INTO tasks (title, description, type, xp_reward, category, requirements, mission_chain_id, streak_requirement) VALUES
-- Basic video tasks
('First Video Analysis', 'Analyze your first video', 'once', 50, 'video', '{"action": "video_analysis", "count": 1}', 
 (SELECT id FROM mission_chains WHERE name = 'Video Master Path'), 0),
('Video Master', 'Analyze 5 videos', 'once', 150, 'video', '{"action": "video_analysis", "count": 5}', 
 (SELECT id FROM mission_chains WHERE name = 'Video Master Path'), 0),
('Video Legend', 'Analyze 10 videos', 'once', 300, 'video', '{"action": "video_analysis", "count": 10}', 
 (SELECT id FROM mission_chains WHERE name = 'Video Master Path'), 0),

-- Streak tasks
('3 Day Streak', 'Login for 3 consecutive days', 'once', 75, 'streak', '{"action": "streak", "days": 3}', 
 (SELECT id FROM mission_chains WHERE name = 'Login Warrior'), 3),
('7 Day Streak', 'Login for 7 consecutive days', 'once', 200, 'streak', '{"action": "streak", "days": 7}', 
 (SELECT id FROM mission_chains WHERE name = 'Login Warrior'), 7),
('14 Day Streak', 'Login for 14 consecutive days', 'once', 500, 'streak', '{"action": "streak", "days": 14}', 
 (SELECT id FROM mission_chains WHERE name = 'Login Warrior'), 14),

-- XP milestone tasks
('Collect 100 XP', 'Earn 100 XP', 'once', 25, 'milestone', '{"action": "xp_milestone", "amount": 100}', 
 (SELECT id FROM mission_chains WHERE name = 'XP Collector'), 0),
('Collect 500 XP', 'Earn 500 XP', 'once', 50, 'milestone', '{"action": "xp_milestone", "amount": 500}', 
 (SELECT id FROM mission_chains WHERE name = 'XP Collector'), 0),
('Collect 1000 XP', 'Earn 1000 XP', 'once', 100, 'milestone', '{"action": "xp_milestone", "amount": 1000}', 
 (SELECT id FROM mission_chains WHERE name = 'XP Collector'), 0),

-- Daily tasks
('Daily Login', 'Login every day', 'daily', 10, 'daily', '{"action": "daily_login"}', NULL, 0),
('Daily Video', 'Analyze a video every day', 'daily', 25, 'daily', '{"action": "daily_video"}', NULL, 0);

-- =====================================================
-- 15. CORE FUNCTIONS - PRODUCTION READY
-- =====================================================

-- XP awarding function
CREATE OR REPLACE FUNCTION award_xp(
  p_user_id UUID,
  p_amount BIGINT,
  p_source TEXT,
  p_description TEXT DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
  v_new_total_xp BIGINT;
  v_new_level INTEGER;
  v_old_level INTEGER;
  v_result JSON;
BEGIN
  -- XP event kaydı oluştur
  INSERT INTO xp_events (user_id, amount, source, description)
  VALUES (p_user_id, p_amount, p_source, p_description);
  
  -- Kullanıcının toplam XP'sini güncelle
  UPDATE users 
  SET total_xp = total_xp + p_amount
  WHERE id = p_user_id
  RETURNING total_xp, level INTO v_new_total_xp, v_old_level;
  
  -- Yeni seviyeyi hesapla
  SELECT level INTO v_new_level
  FROM levels
  WHERE required_xp <= v_new_total_xp
  ORDER BY level DESC
  LIMIT 1;
  
  -- Seviye değiştiyse güncelle
  IF v_new_level > v_old_level THEN
    UPDATE users SET level = v_new_level WHERE id = p_user_id;
  END IF;
  
  -- Sonucu döndür
  v_result := json_build_object(
    'user_id', p_user_id,
    'amount_awarded', p_amount,
    'new_total_xp', v_new_total_xp,
    'old_level', v_old_level,
    'new_level', COALESCE(v_new_level, v_old_level),
    'level_up', v_new_level > v_old_level
  );
  
  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Daily login XP function
CREATE OR REPLACE FUNCTION daily_login_xp(
  p_user_id UUID
)
RETURNS JSON AS $$
DECLARE
  v_login_date DATE := CURRENT_DATE;
  v_xp_amount BIGINT := 10;
  v_streak_bonus BIGINT := 0;
  v_current_streak INTEGER;
  v_result JSON;
BEGIN
  -- Bugün zaten login yapılmış mı kontrol et
  IF EXISTS (
    SELECT 1 FROM daily_logins 
    WHERE user_id = p_user_id AND login_date = v_login_date
  ) THEN
    RETURN json_build_object(
      'success', false,
      'message', 'Already logged in today',
      'xp_awarded', 0
    );
  END IF;
  
  -- Login kaydı ekle
  INSERT INTO daily_logins (user_id, login_date)
  VALUES (p_user_id, v_login_date);
  
  -- Streak bilgisini güncelle
  INSERT INTO daily_streaks (user_id, current_streak, longest_streak, last_login_date)
  VALUES (p_user_id, 1, 1, v_login_date)
  ON CONFLICT (user_id) DO UPDATE SET
    current_streak = CASE 
      WHEN daily_streaks.last_login_date = v_login_date - INTERVAL '1 day' 
      THEN daily_streaks.current_streak + 1
      ELSE 1
    END,
    longest_streak = GREATEST(
      CASE 
        WHEN daily_streaks.last_login_date = v_login_date - INTERVAL '1 day' 
        THEN daily_streaks.current_streak + 1
        ELSE 1
      END,
      daily_streaks.longest_streak
    ),
    last_login_date = v_login_date,
    updated_at = NOW();
  
  -- Mevcut streak'i al
  SELECT current_streak INTO v_current_streak
  FROM daily_streaks
  WHERE user_id = p_user_id;
  
  -- Streak bonus XP hesapla (7+ gün için bonus)
  IF v_current_streak >= 7 THEN
    v_streak_bonus := (v_current_streak / 7) * 5;
  END IF;
  
  -- Toplam XP'yi hesapla
  v_xp_amount := v_xp_amount + v_streak_bonus;
  
  -- XP kazandır
  v_result := award_xp(p_user_id, v_xp_amount, 'login', 
    format('Daily login + streak bonus (streak: %s, bonus: %s)', v_current_streak, v_streak_bonus)
  );
  
  -- Sonucu güncelle
  v_result := jsonb_set(
    v_result::jsonb,
    '{xp_awarded}',
    to_jsonb(v_xp_amount)
  );
  
  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Get user level info function
CREATE OR REPLACE FUNCTION get_user_level_info(
  p_user_id UUID
)
RETURNS JSON AS $$
DECLARE
  v_user_info JSON;
  v_next_level_info JSON;
  v_recent_xp_events JSON;
BEGIN
  -- Kullanıcı bilgilerini al
  SELECT json_build_object(
    'id', u.id,
    'username', u.username,
    'total_xp', u.total_xp,
    'level', u.level,
    'created_at', u.created_at
  ) INTO v_user_info
  FROM users u
  WHERE u.id = p_user_id;
  
  -- Sonraki seviye bilgisini al
  SELECT json_build_object(
    'next_level', l.level,
    'required_xp', l.required_xp,
    'xp_needed', l.required_xp - u.total_xp,
    'title', l.title,
    'description', l.description
  ) INTO v_next_level_info
  FROM users u
  JOIN levels l ON l.level = u.level + 1
  WHERE u.id = p_user_id;
  
  -- Son XP eventlerini al
  SELECT json_agg(
    json_build_object(
      'id', xe.id,
      'amount', xe.amount,
      'source', xe.source,
      'description', xe.description,
      'created_at', xe.created_at
    )
  ) INTO v_recent_xp_events
  FROM xp_events xe
  WHERE xe.user_id = p_user_id
  ORDER BY xe.created_at DESC
  LIMIT 10;
  
  -- Sonucu birleştir
  RETURN json_build_object(
    'user', v_user_info,
    'next_level', v_next_level_info,
    'recent_xp_events', COALESCE(v_recent_xp_events, '[]'::json)
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- 16. API CONFIGURATION FUNCTIONS
-- =====================================================

-- Get API configuration function
CREATE OR REPLACE FUNCTION get_api_config(
  p_service_name TEXT
)
RETURNS JSON AS $$
DECLARE
  v_config JSON;
BEGIN
  SELECT json_build_object(
    'service_name', service_name,
    'api_key', api_key,
    'base_url', base_url,
    'region', region,
    'bucket_name', bucket_name,
    'is_active', is_active
  ) INTO v_config
  FROM api_configurations
  WHERE service_name = p_service_name AND is_active = true;
  
  RETURN COALESCE(v_config, '{}'::json);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- SCHEMA COMPLETE!
-- =====================================================

-- This completes your Obscuro production database schema
-- Domain: app.obsora.ai
-- Ready for Hugging Face and AWS S3 integration
