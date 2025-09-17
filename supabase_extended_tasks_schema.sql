-- Sprint 2.2: Görev Türlerinin Genişletilmesi
-- Obscuro Mobile App - Extended Task Types & Mission Chains

-- 1. Yeni görev türleri için tasks tablosunu güncelle
ALTER TABLE tasks ADD COLUMN IF NOT EXISTS mission_chain_id UUID;
ALTER TABLE tasks ADD COLUMN IF NOT EXISTS prerequisite_task_id UUID REFERENCES tasks(id);
ALTER TABLE tasks ADD COLUMN IF NOT EXISTS referral_required BOOLEAN DEFAULT false;
ALTER TABLE tasks ADD COLUMN IF NOT EXISTS streak_requirement INTEGER DEFAULT 0;

-- 2. mission_chains tablosu (Görev zincirleri)
CREATE TABLE IF NOT EXISTS mission_chains (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT,
  category TEXT DEFAULT 'story',
  difficulty TEXT DEFAULT 'easy' CHECK (difficulty IN ('easy', 'medium', 'hard', 'expert')),
  total_tasks INTEGER DEFAULT 1,
  completion_reward INTEGER DEFAULT 0, -- Zincir tamamlandığında bonus XP
  active BOOLEAN DEFAULT true,
  sort_order INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 3. user_mission_progress tablosu (Görev zinciri ilerlemesi)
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

-- 4. referrals tablosu (Referral sistemi)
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

-- 5. user_achievements tablosu (Başarı sistemi)
CREATE TABLE IF NOT EXISTS user_achievements (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  achievement_type TEXT NOT NULL, -- 'streak', 'video_count', 'xp_milestone', 'referral'
  achievement_value INTEGER NOT NULL, -- Kaç gün streak, kaç video, kaç XP
  achieved_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  metadata JSONB, -- Ek bilgiler
  UNIQUE(user_id, achievement_type, achievement_value)
);

-- İndeksler
CREATE INDEX IF NOT EXISTS idx_tasks_mission_chain ON tasks(mission_chain_id);
CREATE INDEX IF NOT EXISTS idx_tasks_prerequisite ON tasks(prerequisite_task_id);
CREATE INDEX IF NOT EXISTS idx_user_mission_progress_user_id ON user_mission_progress(user_id);
CREATE INDEX IF NOT EXISTS idx_user_mission_progress_chain_id ON user_mission_progress(mission_chain_id);
CREATE INDEX IF NOT EXISTS idx_referrals_referrer_id ON referrals(referrer_id);
CREATE INDEX IF NOT EXISTS idx_referrals_referred_id ON referrals(referred_id);
CREATE INDEX IF NOT EXISTS idx_referrals_code ON referrals(referral_code);
CREATE INDEX IF NOT EXISTS idx_user_achievements_user_id ON user_achievements(user_id);
CREATE INDEX IF NOT EXISTS idx_user_achievements_type ON user_achievements(achievement_type);

-- RLS etkinleştir
ALTER TABLE mission_chains ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_mission_progress ENABLE ROW LEVEL SECURITY;
ALTER TABLE referrals ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_achievements ENABLE ROW LEVEL SECURITY;

-- RLS Politikaları
-- Mission chains: Herkes aktif zincirleri görebilir
CREATE POLICY "Anyone can view active mission chains" ON mission_chains
  FOR SELECT USING (active = true);

-- User mission progress: Kullanıcılar sadece kendi ilerlemelerini görebilir
CREATE POLICY "Users can view own mission progress" ON user_mission_progress
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own mission progress" ON user_mission_progress
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own mission progress" ON user_mission_progress
  FOR UPDATE USING (auth.uid() = user_id);

-- Referrals: Kullanıcılar sadece kendi referral'larını görebilir
CREATE POLICY "Users can view own referrals" ON referrals
  FOR SELECT USING (auth.uid() = referrer_id OR auth.uid() = referred_id);

CREATE POLICY "Users can insert own referrals" ON referrals
  FOR INSERT WITH CHECK (auth.uid() = referrer_id);

CREATE POLICY "Users can update own referrals" ON referrals
  FOR UPDATE USING (auth.uid() = referrer_id OR auth.uid() = referred_id);

-- User achievements: Kullanıcılar sadece kendi başarılarını görebilir
CREATE POLICY "Users can view own achievements" ON user_achievements
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own achievements" ON user_achievements
  FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Görev zincirlerini ekle
INSERT INTO mission_chains (name, description, category, difficulty, total_tasks, completion_reward, sort_order) VALUES
('Video Ustası Yolu', 'Video analizi konusunda uzmanlaş', 'video', 'easy', 5, 100, 1),
('Giriş Savaşçısı', 'Günlük giriş serisini koru', 'streak', 'medium', 7, 200, 2),
('XP Toplayıcı', 'XP toplama konusunda uzmanlaş', 'milestone', 'hard', 10, 500, 3),
('Sosyal Kelebek', 'Arkadaşlarını davet et ve topluluk oluştur', 'social', 'expert', 3, 1000, 4),
('Obscuro Efsanesi', 'Tüm temel sistemleri tamamla', 'master', 'expert', 15, 2000, 5)
ON CONFLICT (name) DO NOTHING;

-- Yeni görev türlerini ekle
INSERT INTO tasks (title, description, type, xp_reward, category, requirements, mission_chain_id, streak_requirement) VALUES
-- Streak Görevleri
('3 Günlük Seri', '3 gün üst üste giriş yap', 'once', 75, 'streak', '{"action": "streak", "days": 3}', 
 (SELECT id FROM mission_chains WHERE name = 'Giriş Savaşçısı'), 3),
('7 Günlük Seri', '7 gün üst üste giriş yap', 'once', 200, 'streak', '{"action": "streak", "days": 7}', 
 (SELECT id FROM mission_chains WHERE name = 'Giriş Savaşçısı'), 7),
('14 Günlük Seri', '14 gün üst üste giriş yap', 'once', 500, 'streak', '{"action": "streak", "days": 14}', 
 (SELECT id FROM mission_chains WHERE name = 'Giriş Savaşçısı'), 14),
('30 Günlük Seri', '30 gün üst üste giriş yap', 'once', 1000, 'streak', '{"action": "streak", "days": 30}', 
 (SELECT id FROM mission_chains WHERE name = 'Giriş Savaşçısı'), 30),

-- Referral Görevleri
('İlk Arkadaş', 'Bir arkadaşını davet et', 'once', 150, 'social', '{"action": "referral", "count": 1}', 
 (SELECT id FROM mission_chains WHERE name = 'Sosyal Kelebek'), 0),
('Sosyal Ağ', '3 arkadaş davet et', 'once', 300, 'social', '{"action": "referral", "count": 3}', 
 (SELECT id FROM mission_chains WHERE name = 'Sosyal Kelebek'), 0),
('Topluluk Lideri', '5 arkadaş davet et', 'once', 500, 'social', '{"action": "referral", "count": 5}', 
 (SELECT id FROM mission_chains WHERE name = 'Sosyal Kelebek'), 0),

-- Kombinasyon Görevleri
('Streak + Video', '3 gün üst üste giriş yap ve her gün video analiz et', 'once', 250, 'mixed', 
 '{"action": "streak_video_combo", "streak_days": 3, "video_per_day": 1}', 
 (SELECT id FROM mission_chains WHERE name = 'Obscuro Efsanesi'), 3),
('XP + Streak', '1000 XP topla ve 7 günlük streak yap', 'once', 400, 'mixed', 
 '{"action": "xp_streak_combo", "xp_amount": 1000, "streak_days": 7}', 
 (SELECT id FROM mission_chains WHERE name = 'Obscuro Efsanesi'), 7),

-- Haftalık Kombinasyon Görevleri
('Haftalık Çoklu', 'Bu hafta 5 video analiz et ve 5 gün giriş yap', 'weekly', 300, 'mixed', 
 '{"action": "weekly_multi", "video_count": 5, "login_days": 5}', NULL, 0),
('Haftalık Streak', 'Bu hafta her gün giriş yap ve 3 video analiz et', 'weekly', 400, 'mixed', 
 '{"action": "weekly_streak_video", "login_days": 7, "video_count": 3}', NULL, 0)
ON CONFLICT (title) DO NOTHING;

-- Fonksiyonlar

-- 1. Görev zinciri ilerlemesini kontrol et
CREATE OR REPLACE FUNCTION check_mission_chain_progress(p_user_id UUID, p_mission_chain_id UUID)
RETURNS JSON AS $$
DECLARE
  v_mission_chain mission_chains%ROWTYPE;
  v_user_progress user_mission_progress%ROWTYPE;
  v_completed_tasks INTEGER;
  v_total_tasks INTEGER;
  v_is_completed BOOLEAN;
  v_result JSON;
BEGIN
  -- Görev zincirini al
  SELECT * INTO v_mission_chain FROM mission_chains WHERE id = p_mission_chain_id AND active = true;
  IF NOT FOUND THEN
    RETURN json_build_object('success', false, 'message', 'Mission chain not found');
  END IF;
  
  -- Kullanıcının ilerlemesini al veya oluştur
  SELECT * INTO v_user_progress FROM user_mission_progress 
  WHERE user_id = p_user_id AND mission_chain_id = p_mission_chain_id;
  
  IF NOT FOUND THEN
    -- İlk kez başlıyor
    INSERT INTO user_mission_progress (user_id, mission_chain_id, total_tasks)
    VALUES (p_user_id, p_mission_chain_id, v_mission_chain.total_tasks);
    
    v_user_progress.completed_tasks := 0;
    v_user_progress.total_tasks := v_mission_chain.total_tasks;
    v_user_progress.is_completed := false;
  END IF;
  
  -- Tamamlanan görev sayısını hesapla
  SELECT COUNT(*) INTO v_completed_tasks
  FROM user_tasks ut
  JOIN tasks t ON ut.task_id = t.id
  WHERE ut.user_id = p_user_id AND t.mission_chain_id = p_mission_chain_id;
  
  -- Tamamlanma durumunu kontrol et
  v_is_completed := v_completed_tasks >= v_mission_chain.total_tasks;
  
  -- İlerlemeyi güncelle
  UPDATE user_mission_progress SET
    completed_tasks = v_completed_tasks,
    is_completed = v_is_completed,
    completed_at = CASE WHEN v_is_completed AND completed_at IS NULL THEN NOW() ELSE completed_at END,
    updated_at = NOW()
  WHERE user_id = p_user_id AND mission_chain_id = p_mission_chain_id;
  
  -- Tamamlandıysa bonus XP ver
  IF v_is_completed AND NOT v_user_progress.is_completed AND v_mission_chain.completion_reward > 0 THEN
    PERFORM award_xp(p_user_id, v_mission_chain.completion_reward, 'mission_chain', 
      format('Mission chain completed: %s', v_mission_chain.name)
    );
  END IF;
  
  -- Sonucu döndür
  v_result := json_build_object(
    'success', true,
    'mission_chain', json_build_object(
      'id', v_mission_chain.id,
      'name', v_mission_chain.name,
      'description', v_mission_chain.description,
      'difficulty', v_mission_chain.difficulty,
      'completion_reward', v_mission_chain.completion_reward
    ),
    'progress', json_build_object(
      'completed_tasks', v_completed_tasks,
      'total_tasks', v_mission_chain.total_tasks,
      'percentage', ROUND((v_completed_tasks::DECIMAL / v_mission_chain.total_tasks) * 100, 1),
      'is_completed', v_is_completed
    )
  );
  
  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 2. Referral görevini kontrol et
CREATE OR REPLACE FUNCTION check_referral_task_progress(p_user_id UUID)
RETURNS JSON AS $$
DECLARE
  v_referral_count INTEGER;
  v_completed_tasks JSON;
  v_result JSON;
BEGIN
  -- Referral sayısını al
  SELECT COUNT(*) INTO v_referral_count
  FROM referrals 
  WHERE referrer_id = p_user_id AND status = 'completed';
  
  -- Referral görevlerini kontrol et
  SELECT json_agg(
    json_build_object(
      'task_id', t.id,
      'title', t.title,
      'required_count', (t.requirements->>'count')::INTEGER,
      'current_count', v_referral_count,
      'is_completed', v_referral_count >= (t.requirements->>'count')::INTEGER
    )
  ) INTO v_completed_tasks
  FROM tasks t
  WHERE t.active = true 
  AND t.requirements->>'action' = 'referral'
  AND t.category = 'social';
  
  -- Sonucu döndür
  v_result := json_build_object(
    'referral_count', v_referral_count,
    'referral_tasks', COALESCE(v_completed_tasks, '[]'::json)
  );
  
  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 3. Kombinasyon görevlerini kontrol et
CREATE OR REPLACE FUNCTION check_combo_task_progress(p_user_id UUID)
RETURNS JSON AS $$
DECLARE
  v_streak_days INTEGER;
  v_video_count INTEGER;
  v_total_xp INTEGER;
  v_combo_tasks JSON;
  v_result JSON;
BEGIN
  -- Streak günlerini al
  SELECT current_streak INTO v_streak_days
  FROM user_streak_tracking 
  WHERE user_id = p_user_id;
  
  -- Video analiz sayısını al (bugün)
  SELECT COUNT(*) INTO v_video_count
  FROM xp_events 
  WHERE user_id = p_user_id 
  AND source = 'video_analysis'
  AND DATE(created_at) = CURRENT_DATE;
  
  -- Toplam XP'yi al
  SELECT total_xp INTO v_total_xp
  FROM users 
  WHERE id = p_user_id;
  
  -- Kombinasyon görevlerini kontrol et
  SELECT json_agg(
    json_build_object(
      'task_id', t.id,
      'title', t.title,
      'type', t.type,
      'requirements', t.requirements,
      'is_completed', CASE 
        WHEN t.requirements->>'action' = 'streak_video_combo' THEN
          v_streak_days >= (t.requirements->>'streak_days')::INTEGER
        WHEN t.requirements->>'action' = 'xp_streak_combo' THEN
          v_total_xp >= (t.requirements->>'xp_amount')::INTEGER 
          AND v_streak_days >= (t.requirements->>'streak_days')::INTEGER
        WHEN t.requirements->>'action' = 'weekly_multi' THEN
          -- Haftalık görev kontrolü (basit)
          false -- TODO: Implement weekly logic
        ELSE false
      END
    )
  ) INTO v_combo_tasks
  FROM tasks t
  WHERE t.active = true 
  AND t.requirements->>'action' IN ('streak_video_combo', 'xp_streak_combo', 'weekly_multi')
  AND t.category = 'mixed';
  
  -- Sonucu döndür
  v_result := json_build_object(
    'current_stats', json_build_object(
      'streak_days', v_streak_days,
      'video_count_today', v_video_count,
      'total_xp', v_total_xp
    ),
    'combo_tasks', COALESCE(v_combo_tasks, '[]'::json)
  );
  
  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 4. Başarı sistemini kontrol et
CREATE OR REPLACE FUNCTION check_achievements(p_user_id UUID)
RETURNS JSON AS $$
DECLARE
  v_streak_days INTEGER;
  v_video_count INTEGER;
  v_total_xp INTEGER;
  v_new_achievements INTEGER DEFAULT 0;
  v_achievements JSON;
BEGIN
  -- Mevcut istatistikleri al
  SELECT current_streak INTO v_streak_days
  FROM user_streak_tracking 
  WHERE user_id = p_user_id;
  
  SELECT COUNT(*) INTO v_video_count
  FROM xp_events 
  WHERE user_id = p_user_id 
  AND source = 'video_analysis';
  
  SELECT total_xp INTO v_total_xp
  FROM users 
  WHERE id = p_user_id;
  
  -- Streak başarıları
  INSERT INTO user_achievements (user_id, achievement_type, achievement_value, metadata)
  SELECT p_user_id, 'streak', s.streak_days, json_build_object('achieved_at', NOW())
  FROM (
    VALUES (3), (7), (14), (30), (60), (100)
  ) AS s(streak_days)
  WHERE v_streak_days >= s.streak_days
  AND NOT EXISTS (
    SELECT 1 FROM user_achievements 
    WHERE user_id = p_user_id AND achievement_type = 'streak' AND achievement_value = s.streak_days
  );
  
  GET DIAGNOSTICS v_new_achievements = ROW_COUNT;
  
  -- Video sayısı başarıları
  INSERT INTO user_achievements (user_id, achievement_type, achievement_value, metadata)
  SELECT p_user_id, 'video_count', v.video_count, json_build_object('achieved_at', NOW())
  FROM (
    VALUES (1), (5), (10), (25), (50), (100)
  ) AS v(video_count)
  WHERE v_video_count >= v.video_count
  AND NOT EXISTS (
    SELECT 1 FROM user_achievements 
    WHERE user_id = p_user_id AND achievement_type = 'video_count' AND achievement_value = v.video_count
  );
  
  -- XP mileston başarıları
  INSERT INTO user_achievements (user_id, achievement_type, achievement_value, metadata)
  SELECT p_user_id, 'xp_milestone', x.xp_amount, json_build_object('achieved_at', NOW())
  FROM (
    VALUES (100), (500), (1000), (2500), (5000), (10000)
  ) AS x(xp_amount)
  WHERE v_total_xp >= x.xp_amount
  AND NOT EXISTS (
    SELECT 1 FROM user_achievements 
    WHERE user_id = p_user_id AND achievement_type = 'xp_milestone' AND achievement_value = x.xp_amount
  );
  
  -- Mevcut başarıları al
  SELECT json_agg(
    json_build_object(
      'type', ua.achievement_type,
      'value', ua.achievement_value,
      'achieved_at', ua.achieved_at,
      'metadata', ua.metadata
    )
  ) INTO v_achievements
  FROM user_achievements ua
  WHERE ua.user_id = p_user_id
  ORDER BY ua.achieved_at DESC;
  
  RETURN json_build_object(
    'new_achievements_count', v_new_achievements,
    'achievements', COALESCE(v_achievements, '[]'::json),
    'current_stats', json_build_object(
      'streak_days', v_streak_days,
      'video_count', v_video_count,
      'total_xp', v_total_xp
    )
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
