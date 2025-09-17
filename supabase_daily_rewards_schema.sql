-- Sprint 2.1: Günlük Login Ödül Sistemi
-- Obscuro Mobile App - Daily Rewards & Login Tracking

-- 1. user_daily_logins tablosu (Günlük login takibi)
CREATE TABLE IF NOT EXISTS user_daily_logins (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  login_date DATE NOT NULL,
  reward_given BOOLEAN DEFAULT false,
  reward_amount INTEGER DEFAULT 0,
  reward_type TEXT DEFAULT 'xp', -- 'xp', 'coins', 'items'
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(user_id, login_date)
);

-- 2. user_rewards tablosu (Kullanıcı ödül geçmişi)
CREATE TABLE IF NOT EXISTS user_rewards (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  reward_type TEXT NOT NULL, -- 'daily_login', 'streak', 'achievement', 'admin'
  reward_amount INTEGER NOT NULL,
  reward_description TEXT,
  source TEXT, -- 'daily_login', 'streak_bonus', 'badge', 'admin'
  metadata JSONB, -- Ek bilgiler (streak günü, badge adı vb.)
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 3. daily_reward_config tablosu (Günlük ödül konfigürasyonu)
CREATE TABLE IF NOT EXISTS daily_reward_config (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  day_number INTEGER NOT NULL UNIQUE, -- 1, 2, 3, 4, 5, 6, 7
  base_xp INTEGER NOT NULL DEFAULT 10,
  streak_bonus INTEGER DEFAULT 0, -- Streak bonus XP
  special_reward TEXT, -- Özel ödül açıklaması
  active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 4. user_streak_tracking tablosu (Streak takibi için gelişmiş)
CREATE TABLE IF NOT EXISTS user_streak_tracking (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  current_streak INTEGER DEFAULT 0,
  longest_streak INTEGER DEFAULT 0,
  last_login_date DATE,
  streak_start_date DATE,
  total_logins INTEGER DEFAULT 0,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(user_id)
);

-- İndeksler
CREATE INDEX IF NOT EXISTS idx_user_daily_logins_user_id ON user_daily_logins(user_id);
CREATE INDEX IF NOT EXISTS idx_user_daily_logins_date ON user_daily_logins(login_date);
CREATE INDEX IF NOT EXISTS idx_user_rewards_user_id ON user_rewards(user_id);
CREATE INDEX IF NOT EXISTS idx_user_rewards_type ON user_rewards(reward_type);
CREATE INDEX IF NOT EXISTS idx_user_streak_tracking_user_id ON user_streak_tracking(user_id);

-- RLS etkinleştir
ALTER TABLE user_daily_logins ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_rewards ENABLE ROW LEVEL SECURITY;
ALTER TABLE daily_reward_config ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_streak_tracking ENABLE ROW LEVEL SECURITY;

-- RLS Politikaları
-- User daily logins: Kullanıcılar sadece kendi login kayıtlarını görebilir
CREATE POLICY "Users can view own daily logins" ON user_daily_logins
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own daily logins" ON user_daily_logins
  FOR INSERT WITH CHECK (auth.uid() = user_id);

-- User rewards: Kullanıcılar sadece kendi ödüllerini görebilir
CREATE POLICY "Users can view own rewards" ON user_rewards
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own rewards" ON user_rewards
  FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Daily reward config: Herkes görebilir
CREATE POLICY "Anyone can view daily reward config" ON daily_reward_config
  FOR SELECT USING (active = true);

-- User streak tracking: Kullanıcılar sadece kendi streak bilgilerini görebilir
CREATE POLICY "Users can view own streak tracking" ON user_streak_tracking
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own streak tracking" ON user_streak_tracking
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own streak tracking" ON user_streak_tracking
  FOR UPDATE USING (auth.uid() = user_id);

-- Günlük ödül konfigürasyonunu ekle
INSERT INTO daily_reward_config (day_number, base_xp, streak_bonus, special_reward) VALUES
(1, 10, 0, 'İlk gün bonusu'),
(2, 15, 5, '2. gün bonusu'),
(3, 20, 10, '3. gün bonusu'),
(4, 25, 15, '4. gün bonusu'),
(5, 30, 20, '5. gün bonusu'),
(6, 35, 25, '6. gün bonusu'),
(7, 50, 50, 'Haftalık bonus! +50 XP')
ON CONFLICT (day_number) DO NOTHING;

-- Fonksiyonlar

-- 1. Günlük login ödülü ver
CREATE OR REPLACE FUNCTION process_daily_login_reward(p_user_id UUID)
RETURNS JSON AS $$
DECLARE
  v_today DATE := CURRENT_DATE;
  v_yesterday DATE := CURRENT_DATE - INTERVAL '1 day';
  v_user_streak user_streak_tracking%ROWTYPE;
  v_daily_config daily_reward_config%ROWTYPE;
  v_reward_xp INTEGER;
  v_streak_bonus INTEGER;
  v_total_reward INTEGER;
  v_streak_day INTEGER;
  v_result JSON;
  v_already_logged_in BOOLEAN;
BEGIN
  -- Bugün zaten login olmuş mu kontrol et
  SELECT EXISTS(
    SELECT 1 FROM user_daily_logins 
    WHERE user_id = p_user_id AND login_date = v_today
  ) INTO v_already_logged_in;
  
  IF v_already_logged_in THEN
    RETURN json_build_object(
      'success', false,
      'message', 'Bugün zaten giriş yapıldı ve ödül alındı',
      'code', 'ALREADY_LOGGED_IN'
    );
  END IF;
  
  -- Kullanıcının streak bilgilerini al veya oluştur
  SELECT * INTO v_user_streak FROM user_streak_tracking WHERE user_id = p_user_id;
  
  IF NOT FOUND THEN
    -- İlk kez login oluyor
    INSERT INTO user_streak_tracking (user_id, current_streak, longest_streak, last_login_date, streak_start_date, total_logins)
    VALUES (p_user_id, 1, 1, v_today, v_today, 1);
    
    v_streak_day := 1;
    v_user_streak.current_streak := 1;
    v_user_streak.longest_streak := 1;
    v_user_streak.last_login_date := v_today;
    v_user_streak.streak_start_date := v_today;
    v_user_streak.total_logins := 1;
  ELSE
    -- Streak kontrolü
    IF v_user_streak.last_login_date = v_yesterday THEN
      -- Streak devam ediyor
      v_user_streak.current_streak := v_user_streak.current_streak + 1;
      v_streak_day := v_user_streak.current_streak;
      
      -- En uzun streak güncelle
      IF v_user_streak.current_streak > v_user_streak.longest_streak THEN
        v_user_streak.longest_streak := v_user_streak.current_streak;
      END IF;
    ELSE
      -- Streak kırıldı, yeni streak başlat
      v_user_streak.current_streak := 1;
      v_streak_day := 1;
      v_user_streak.streak_start_date := v_today;
    END IF;
    
    v_user_streak.last_login_date := v_today;
    v_user_streak.total_logins := v_user_streak.total_logins + 1;
    
    -- Streak bilgilerini güncelle
    UPDATE user_streak_tracking SET
      current_streak = v_user_streak.current_streak,
      longest_streak = v_user_streak.longest_streak,
      last_login_date = v_user_streak.last_login_date,
      streak_start_date = v_user_streak.streak_start_date,
      total_logins = v_user_streak.total_logins,
      updated_at = NOW()
    WHERE user_id = p_user_id;
  END IF;
  
  -- Günlük ödül konfigürasyonunu al
  SELECT * INTO v_daily_config FROM daily_reward_config 
  WHERE day_number = LEAST(v_streak_day, 7) AND active = true;
  
  IF NOT FOUND THEN
    -- 7 günden fazla streak varsa, 7. gün ödülünü kullan
    SELECT * INTO v_daily_config FROM daily_reward_config 
    WHERE day_number = 7 AND active = true;
  END IF;
  
  -- Ödül hesapla
  v_reward_xp := v_daily_config.base_xp;
  v_streak_bonus := v_daily_config.streak_bonus;
  v_total_reward := v_reward_xp + v_streak_bonus;
  
  -- Günlük login kaydını oluştur
  INSERT INTO user_daily_logins (user_id, login_date, reward_given, reward_amount, reward_type)
  VALUES (p_user_id, v_today, true, v_total_reward, 'xp');
  
  -- Ödül kaydını oluştur
  INSERT INTO user_rewards (user_id, reward_type, reward_amount, reward_description, source, metadata)
  VALUES (
    p_user_id, 
    'daily_login', 
    v_total_reward, 
    format('Günlük login ödülü - %s. gün', v_streak_day),
    'daily_login',
    json_build_object(
      'streak_day', v_streak_day,
      'base_xp', v_reward_xp,
      'streak_bonus', v_streak_bonus,
      'special_reward', v_daily_config.special_reward
    )
  );
  
  -- XP'yi kullanıcıya ekle
  PERFORM award_xp(p_user_id, v_total_reward, 'daily_login', 
    format('Daily login reward - Day %s', v_streak_day)
  );
  
  -- Sonucu döndür
  v_result := json_build_object(
    'success', true,
    'message', format('Günlük ödül kazandın! +%s XP', v_total_reward),
    'reward', json_build_object(
      'total_xp', v_total_reward,
      'base_xp', v_reward_xp,
      'streak_bonus', v_streak_bonus,
      'streak_day', v_streak_day,
      'current_streak', v_user_streak.current_streak,
      'longest_streak', v_user_streak.longest_streak,
      'special_reward', v_daily_config.special_reward
    )
  );
  
  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 2. Kullanıcının günlük login durumunu kontrol et
CREATE OR REPLACE FUNCTION check_daily_login_status(p_user_id UUID)
RETURNS JSON AS $$
DECLARE
  v_today DATE := CURRENT_DATE;
  v_yesterday DATE := CURRENT_DATE - INTERVAL '1 day';
  v_user_streak user_streak_tracking%ROWTYPE;
  v_today_login user_daily_logins%ROWTYPE;
  v_can_login BOOLEAN;
  v_next_reward_info JSON;
BEGIN
  -- Bugün login olmuş mu?
  SELECT * INTO v_today_login FROM user_daily_logins 
  WHERE user_id = p_user_id AND login_date = v_today;
  
  v_can_login := v_today_login IS NULL;
  
  -- Streak bilgilerini al
  SELECT * INTO v_user_streak FROM user_streak_tracking WHERE user_id = p_user_id;
  
  -- Sonraki ödül bilgisini al
  IF v_user_streak IS NOT NULL THEN
    SELECT json_build_object(
      'next_streak_day', LEAST(v_user_streak.current_streak + 1, 7),
      'next_base_xp', base_xp,
      'next_streak_bonus', streak_bonus,
      'next_special_reward', special_reward
    ) INTO v_next_reward_info
    FROM daily_reward_config 
    WHERE day_number = LEAST(v_user_streak.current_streak + 1, 7) AND active = true;
  END IF;
  
  RETURN json_build_object(
    'can_login_today', v_can_login,
    'today_login', CASE 
      WHEN v_today_login IS NOT NULL THEN json_build_object(
        'reward_amount', v_today_login.reward_amount,
        'reward_type', v_today_login.reward_type
      )
      ELSE NULL
    END,
    'streak_info', CASE 
      WHEN v_user_streak IS NOT NULL THEN json_build_object(
        'current_streak', v_user_streak.current_streak,
        'longest_streak', v_user_streak.longest_streak,
        'total_logins', v_user_streak.total_logins,
        'last_login_date', v_user_streak.last_login_date,
        'streak_start_date', v_user_streak.streak_start_date
      )
      ELSE json_build_object(
        'current_streak', 0,
        'longest_streak', 0,
        'total_logins', 0,
        'last_login_date', NULL,
        'streak_start_date', NULL
      )
    END,
    'next_reward', v_next_reward_info
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 3. Kullanıcının ödül geçmişini al
CREATE OR REPLACE FUNCTION get_user_reward_history(p_user_id UUID, p_limit INTEGER DEFAULT 20)
RETURNS JSON AS $$
DECLARE
  v_rewards JSON;
BEGIN
  SELECT json_agg(
    json_build_object(
      'id', r.id,
      'reward_type', r.reward_type,
      'reward_amount', r.reward_amount,
      'reward_description', r.reward_description,
      'source', r.source,
      'metadata', r.metadata,
      'created_at', r.created_at
    )
  ) INTO v_rewards
  FROM user_rewards r
  WHERE r.user_id = p_user_id
  ORDER BY r.created_at DESC
  LIMIT p_limit;
  
  RETURN json_build_object(
    'rewards', COALESCE(v_rewards, '[]'::json),
    'total_count', (
      SELECT COUNT(*) FROM user_rewards WHERE user_id = p_user_id
    )
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 4. Streak istatistiklerini al
CREATE OR REPLACE FUNCTION get_streak_statistics(p_user_id UUID)
RETURNS JSON AS $$
DECLARE
  v_user_streak user_streak_tracking%ROWTYPE;
  v_recent_logins JSON;
  v_streak_achievements JSON;
BEGIN
  -- Streak bilgilerini al
  SELECT * INTO v_user_streak FROM user_streak_tracking WHERE user_id = p_user_id;
  
  -- Son 7 günlük login durumu
  SELECT json_agg(
    json_build_object(
      'date', d.date,
      'logged_in', CASE WHEN ul.user_id IS NOT NULL THEN true ELSE false END,
      'reward_amount', COALESCE(ul.reward_amount, 0)
    )
  ) INTO v_recent_logins
  FROM (
    SELECT generate_series(
      CURRENT_DATE - INTERVAL '6 days',
      CURRENT_DATE,
      INTERVAL '1 day'
    )::date AS date
  ) d
  LEFT JOIN user_daily_logins ul ON ul.user_id = p_user_id AND ul.login_date = d.date
  ORDER BY d.date;
  
  -- Streak başarıları
  SELECT json_agg(
    json_build_object(
      'streak_days', s.streak_days,
      'achieved', v_user_streak.longest_streak >= s.streak_days,
      'current_progress', LEAST(v_user_streak.current_streak, s.streak_days),
      'reward_xp', s.reward_xp
    )
  ) INTO v_streak_achievements
  FROM (
    VALUES 
      (3, 25),
      (7, 100),
      (14, 250),
      (30, 500),
      (60, 1000),
      (100, 2000)
  ) AS s(streak_days, reward_xp);
  
  RETURN json_build_object(
    'current_streak', COALESCE(v_user_streak.current_streak, 0),
    'longest_streak', COALESCE(v_user_streak.longest_streak, 0),
    'total_logins', COALESCE(v_user_streak.total_logins, 0),
    'streak_start_date', v_user_streak.streak_start_date,
    'last_login_date', v_user_streak.last_login_date,
    'recent_logins', v_recent_logins,
    'streak_achievements', v_streak_achievements
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 5. Admin: Tüm kullanıcıların streak istatistiklerini al
CREATE OR REPLACE FUNCTION get_all_users_streak_stats()
RETURNS JSON AS $$
DECLARE
  v_stats JSON;
BEGIN
  SELECT json_agg(
    json_build_object(
      'user_id', u.id,
      'username', u.username,
      'current_streak', COALESCE(ust.current_streak, 0),
      'longest_streak', COALESCE(ust.longest_streak, 0),
      'total_logins', COALESCE(ust.total_logins, 0),
      'last_login_date', ust.last_login_date,
      'total_xp', u.total_xp,
      'level', u.level
    )
  ) INTO v_stats
  FROM users u
  LEFT JOIN user_streak_tracking ust ON u.id = ust.user_id
  ORDER BY ust.current_streak DESC NULLS LAST, ust.longest_streak DESC NULLS LAST;
  
  RETURN json_build_object(
    'total_users', (SELECT COUNT(*) FROM users),
    'active_users_today', (
      SELECT COUNT(*) FROM user_daily_logins 
      WHERE login_date = CURRENT_DATE
    ),
    'users_with_streaks', (
      SELECT COUNT(*) FROM user_streak_tracking 
      WHERE current_streak > 0
    ),
    'user_stats', COALESCE(v_stats, '[]'::json)
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
