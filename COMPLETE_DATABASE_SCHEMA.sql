-- =====================================================
-- OBSCURO MOBILE APP - COMPLETE DATABASE SCHEMA
-- =====================================================
-- This is the complete database schema for your new Supabase project
-- Run this entire script in your Supabase SQL Editor

-- =====================================================
-- 1. CORE USER SYSTEM
-- =====================================================

-- Users table (XP and level system)
CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  username TEXT UNIQUE NOT NULL,
  total_xp INTEGER DEFAULT 0,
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
  amount INTEGER NOT NULL,
  source TEXT NOT NULL CHECK (source IN ('login', 'task', 'admin', 'video_analysis', 'daily_streak', 'mission_chain', 'achievement')),
  description TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Levels table (level thresholds)
CREATE TABLE IF NOT EXISTS levels (
  level INTEGER PRIMARY KEY,
  required_xp INTEGER NOT NULL,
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
-- 8. INDEXES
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

-- =====================================================
-- 9. ROW LEVEL SECURITY (RLS)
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

-- =====================================================
-- 10. RLS POLICIES
-- =====================================================

-- Users policies
CREATE POLICY "Users can view own data" ON users
  FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update own data" ON users
  FOR UPDATE USING (auth.uid() = id);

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

-- =====================================================
-- 11. TRIGGERS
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

-- =====================================================
-- 12. INITIAL DATA
-- =====================================================

-- Insert level data (1-50 levels)
INSERT INTO levels (level, required_xp, title, description) VALUES
(1, 0, 'Yeni Başlayan', 'Obscuro yolculuğuna hoş geldin!'),
(2, 100, 'Öğrenci', 'İlk adımları atıyorsun'),
(3, 250, 'Çırak', 'Yavaş yavaş öğreniyorsun'),
(4, 500, 'Usta Adayı', 'Artık deneyimli sayılırsın'),
(5, 800, 'Usta', 'Sistemde ustalaşmaya başladın'),
(6, 1200, 'Uzman', 'Gerçek bir uzman oluyorsun'),
(7, 1700, 'Profesyonel', 'Profesyonel seviyede çalışıyorsun'),
(8, 2300, 'Veteran', 'Uzun süredir bu işi yapıyorsun'),
(9, 3000, 'Efsane', 'Efsanevi bir kullanıcısın'),
(10, 4000, 'Efsanevi Usta', 'Efsanevi seviyede ustalaştın'),
(11, 5000, 'Kutsal', 'Kutsal seviyede çalışıyorsun'),
(12, 6500, 'İlahi', 'İlahi seviyede ustalaştın'),
(13, 8000, 'Kozmik', 'Kozmik seviyede çalışıyorsun'),
(14, 10000, 'Evrensel', 'Evrensel seviyede ustalaştın'),
(15, 12500, 'Sonsuz', 'Sonsuz seviyede çalışıyorsun'),
(16, 15000, 'Zaman Ötesi', 'Zaman ötesi seviyede ustalaştın'),
(17, 18000, 'Boyut Ötesi', 'Boyut ötesi seviyede çalışıyorsun'),
(18, 22000, 'Gerçeklik Ötesi', 'Gerçeklik ötesi seviyede ustalaştın'),
(19, 27000, 'Mutlak', 'Mutlak seviyede çalışıyorsun'),
(20, 35000, 'Tanrısal', 'Tanrısal seviyede ustalaştın'),
(21, 45000, 'Yaratıcı', 'Yaratıcı seviyede çalışıyorsun'),
(22, 60000, 'Yok Edici', 'Yok edici seviyede ustalaştın'),
(23, 80000, 'Dengeleyici', 'Dengeleyici seviyede çalışıyorsun'),
(24, 100000, 'Koruyucu', 'Koruyucu seviyede ustalaştın'),
(25, 150000, 'Kurtarıcı', 'Kurtarıcı seviyede ustalaştın'),
(26, 200000, 'Kahraman', 'Kahraman seviyede ustalaştın'),
(27, 300000, 'Efsanevi Kahraman', 'Efsanevi kahraman seviyede çalışıyorsun'),
(28, 500000, 'Kutsal Kahraman', 'Kutsal kahraman seviyede ustalaştın'),
(29, 1000000, 'İlahi Kahraman', 'İlahi kahraman seviyede çalışıyorsun'),
(30, 5000000, 'Kozmik Kahraman', 'Kozmik kahraman seviyede ustalaştın'),
(31, 10000000, 'Evrensel Kahraman', 'Evrensel kahraman seviyede ustalaştın'),
(32, 25000000, 'Sonsuz Kahraman', 'Sonsuz kahraman seviyede ustalaştın'),
(33, 50000000, 'Zaman Ötesi Kahraman', 'Zaman ötesi kahraman seviyede ustalaştın'),
(34, 100000000, 'Boyut Ötesi Kahraman', 'Boyut ötesi kahraman seviyede ustalaştın'),
(35, 250000000, 'Gerçeklik Ötesi Kahraman', 'Gerçeklik ötesi kahraman seviyede ustalaştın'),
(36, 500000000, 'Mutlak Kahraman', 'Mutlak kahraman seviyede ustalaştın'),
(37, 1000000000, 'Tanrısal Kahraman', 'Tanrısal kahraman seviyede ustalaştın'),
(38, 2500000000, 'Yaratıcı Kahraman', 'Yaratıcı kahraman seviyede ustalaştın'),
(39, 5000000000, 'Yok Edici Kahraman', 'Yok edici kahraman seviyede ustalaştın'),
(40, 10000000000, 'Dengeleyici Kahraman', 'Dengeleyici kahraman seviyede ustalaştın'),
(41, 25000000000, 'Koruyucu Kahraman', 'Koruyucu kahraman seviyede ustalaştın'),
(42, 50000000000, 'Kurtarıcı Kahraman', 'Kurtarıcı kahraman seviyede ustalaştın'),
(43, 100000000000, 'Efsanevi Kahraman', 'Efsanevi kahraman seviyede ustalaştın'),
(44, 250000000000, 'Kutsal Kahraman', 'Kutsal kahraman seviyede ustalaştın'),
(45, 500000000000, 'İlahi Kahraman', 'İlahi kahraman seviyede ustalaştın'),
(46, 1000000000000, 'Kozmik Kahraman', 'Kozmik kahraman seviyede ustalaştın'),
(47, 2500000000000, 'Evrensel Kahraman', 'Evrensel kahraman seviyede ustalaştın'),
(48, 5000000000000, 'Sonsuz Kahraman', 'Sonsuz kahraman seviyede ustalaştın'),
(49, 10000000000000, 'Zaman Ötesi Kahraman', 'Zaman ötesi kahraman seviyede ustalaştın'),
(50, 100000000000000, 'Obscuro Ustası', 'Obscuro sisteminde tam ustalaştın!')
ON CONFLICT (level) DO NOTHING;

-- Insert mission chains
INSERT INTO mission_chains (name, description, category, difficulty, total_tasks, completion_reward, sort_order) VALUES
('Video Ustası Yolu', 'Video analizi konusunda uzmanlaş', 'video', 'easy', 5, 100, 1),
('Giriş Savaşçısı', 'Günlük giriş serisini koru', 'streak', 'medium', 7, 200, 2),
('XP Toplayıcı', 'XP toplama konusunda uzmanlaş', 'milestone', 'hard', 10, 500, 3),
('Sosyal Kelebek', 'Arkadaşlarını davet et ve topluluk oluştur', 'social', 'expert', 3, 1000, 4),
('Obscuro Efsanesi', 'Tüm temel sistemleri tamamla', 'master', 'expert', 15, 2000, 5)
ON CONFLICT (name) DO NOTHING;

-- Insert basic tasks
INSERT INTO tasks (title, description, type, xp_reward, category, requirements, mission_chain_id, streak_requirement) VALUES
-- Basic video tasks
('İlk Video Analizi', 'İlk videonu analiz et', 'once', 50, 'video', '{"action": "video_analysis", "count": 1}', 
 (SELECT id FROM mission_chains WHERE name = 'Video Ustası Yolu'), 0),
('Video Ustası', '5 video analiz et', 'once', 150, 'video', '{"action": "video_analysis", "count": 5}', 
 (SELECT id FROM mission_chains WHERE name = 'Video Ustası Yolu'), 0),
('Video Efsanesi', '10 video analiz et', 'once', 300, 'video', '{"action": "video_analysis", "count": 10}', 
 (SELECT id FROM mission_chains WHERE name = 'Video Ustası Yolu'), 0),

-- Streak tasks
('3 Günlük Seri', '3 gün üst üste giriş yap', 'once', 75, 'streak', '{"action": "streak", "days": 3}', 
 (SELECT id FROM mission_chains WHERE name = 'Giriş Savaşçısı'), 3),
('7 Günlük Seri', '7 gün üst üste giriş yap', 'once', 200, 'streak', '{"action": "streak", "days": 7}', 
 (SELECT id FROM mission_chains WHERE name = 'Giriş Savaşçısı'), 7),
('14 Günlük Seri', '14 gün üst üste giriş yap', 'once', 500, 'streak', '{"action": "streak", "days": 14}', 
 (SELECT id FROM mission_chains WHERE name = 'Giriş Savaşçısı'), 14),

-- XP milestone tasks
('100 XP Topla', '100 XP topla', 'once', 25, 'milestone', '{"action": "xp_milestone", "amount": 100}', 
 (SELECT id FROM mission_chains WHERE name = 'XP Toplayıcı'), 0),
('500 XP Topla', '500 XP topla', 'once', 50, 'milestone', '{"action": "xp_milestone", "amount": 500}', 
 (SELECT id FROM mission_chains WHERE name = 'XP Toplayıcı'), 0),
('1000 XP Topla', '1000 XP topla', 'once', 100, 'milestone', '{"action": "xp_milestone", "amount": 1000}', 
 (SELECT id FROM mission_chains WHERE name = 'XP Toplayıcı'), 0),

-- Daily tasks
('Günlük Giriş', 'Her gün giriş yap', 'daily', 10, 'daily', '{"action": "daily_login"}', NULL, 0),
('Günlük Video', 'Her gün video analiz et', 'daily', 25, 'daily', '{"action": "daily_video"}', NULL, 0)
ON CONFLICT (title) DO NOTHING;

-- =====================================================
-- 13. CORE FUNCTIONS
-- =====================================================

-- XP awarding function
CREATE OR REPLACE FUNCTION award_xp(
  p_user_id UUID,
  p_amount INTEGER,
  p_source TEXT,
  p_description TEXT DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
  v_new_total_xp INTEGER;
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
  v_xp_amount INTEGER := 10;
  v_streak_bonus INTEGER := 0;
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
      'message', 'Bugün zaten login yapıldı',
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
    format('Günlük login + streak bonus (streak: %s, bonus: %s)', v_current_streak, v_streak_bonus)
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
-- SCHEMA COMPLETE!
-- =====================================================

-- This completes your Obscuro database schema
-- Your app should now work perfectly with the new Supabase project!
