-- Sprint 1: XP Sistemi Veritabanı Şeması
-- Obscuro Mobile App - XP ve Seviye Sistemi

-- 1. users tablosu (XP ve seviye bilgileri)
CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  username TEXT UNIQUE NOT NULL,
  total_xp INTEGER DEFAULT 0,
  level INTEGER DEFAULT 1,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 2. xp_events tablosu (XP kazanım logları)
CREATE TABLE IF NOT EXISTS xp_events (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  amount INTEGER NOT NULL,
  source TEXT NOT NULL CHECK (source IN ('login', 'task', 'admin', 'video_analysis', 'daily_streak')),
  description TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 3. levels tablosu (seviye eşikleri)
CREATE TABLE IF NOT EXISTS levels (
  level INTEGER PRIMARY KEY,
  required_xp INTEGER NOT NULL,
  title TEXT,
  description TEXT
);

-- 4. daily_logins tablosu (günlük login kontrolü)
CREATE TABLE IF NOT EXISTS daily_logins (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  login_date DATE NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(user_id, login_date)
);

-- 5. daily_streaks tablosu (günlük login serisi)
CREATE TABLE IF NOT EXISTS daily_streaks (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  current_streak INTEGER DEFAULT 0,
  longest_streak INTEGER DEFAULT 0,
  last_login_date DATE,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- İndeksler oluştur
CREATE INDEX IF NOT EXISTS idx_users_total_xp ON users(total_xp);
CREATE INDEX IF NOT EXISTS idx_users_level ON users(level);
CREATE INDEX IF NOT EXISTS idx_xp_events_user_id ON xp_events(user_id);
CREATE INDEX IF NOT EXISTS idx_xp_events_created_at ON xp_events(created_at);
CREATE INDEX IF NOT EXISTS idx_daily_logins_user_date ON daily_logins(user_id, login_date);
CREATE INDEX IF NOT EXISTS idx_daily_streaks_user_id ON daily_streaks(user_id);

-- RLS (Row Level Security) etkinleştir
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE xp_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE levels ENABLE ROW LEVEL SECURITY;
ALTER TABLE daily_logins ENABLE ROW LEVEL SECURITY;
ALTER TABLE daily_streaks ENABLE ROW LEVEL SECURITY;

-- RLS Politikaları
-- Users: Kullanıcılar sadece kendi verilerini görebilir
CREATE POLICY "Users can view own data" ON users
  FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update own data" ON users
  FOR UPDATE USING (auth.uid() = id);

-- XP Events: Kullanıcılar sadece kendi XP eventlerini görebilir
CREATE POLICY "Users can view own XP events" ON xp_events
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own XP events" ON xp_events
  FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Levels: Herkes seviye bilgilerini görebilir
CREATE POLICY "Anyone can view levels" ON levels
  FOR SELECT USING (true);

-- Daily Logins: Kullanıcılar sadece kendi login kayıtlarını görebilir
CREATE POLICY "Users can view own daily logins" ON daily_logins
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own daily logins" ON daily_logins
  FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Daily Streaks: Kullanıcılar sadece kendi streak bilgilerini görebilir
CREATE POLICY "Users can view own daily streaks" ON daily_streaks
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can update own daily streaks" ON daily_streaks
  FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own daily streaks" ON daily_streaks
  FOR INSERT WITH CHECK (auth.uid() = user_id);

-- updated_at trigger fonksiyonu
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ language 'plpgsql';

-- updated_at trigger'ları
CREATE TRIGGER update_users_updated_at
  BEFORE UPDATE ON users
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_daily_streaks_updated_at
  BEFORE UPDATE ON daily_streaks
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- Seviye verilerini ekle (1-50 arası)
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
(25, 150000, 'Kurtarıcı', 'Kurtarıcı seviyede çalışıyorsun'),
(26, 200000, 'Kahraman', 'Kahraman seviyede ustalaştın'),
(27, 300000, 'Efsanevi Kahraman', 'Efsanevi kahraman seviyede çalışıyorsun'),
(28, 500000, 'Kutsal Kahraman', 'Kutsal kahraman seviyede ustalaştın'),
(29, 1000000, 'İlahi Kahraman', 'İlahi kahraman seviyede çalışıyorsun'),
(30, 5000000, 'Kozmik Kahraman', 'Kozmik kahraman seviyede ustalaştın'),
(31, 10000000, 'Evrensel Kahraman', 'Evrensel kahraman seviyede çalışıyorsun'),
(32, 25000000, 'Sonsuz Kahraman', 'Sonsuz kahraman seviyede ustalaştın'),
(33, 50000000, 'Zaman Ötesi Kahraman', 'Zaman ötesi kahraman seviyede çalışıyorsun'),
(34, 100000000, 'Boyut Ötesi Kahraman', 'Boyut ötesi kahraman seviyede ustalaştın'),
(35, 250000000, 'Gerçeklik Ötesi Kahraman', 'Gerçeklik ötesi kahraman seviyede çalışıyorsun'),
(36, 500000000, 'Mutlak Kahraman', 'Mutlak kahraman seviyede ustalaştın'),
(37, 1000000000, 'Tanrısal Kahraman', 'Tanrısal kahraman seviyede çalışıyorsun'),
(38, 2500000000, 'Yaratıcı Kahraman', 'Yaratıcı kahraman seviyede ustalaştın'),
(39, 5000000000, 'Yok Edici Kahraman', 'Yok edici kahraman seviyede çalışıyorsun'),
(40, 10000000000, 'Dengeleyici Kahraman', 'Dengeleyici kahraman seviyede ustalaştın'),
(41, 25000000000, 'Koruyucu Kahraman', 'Koruyucu kahraman seviyede çalışıyorsun'),
(42, 50000000000, 'Kurtarıcı Kahraman', 'Kurtarıcı kahraman seviyede ustalaştın'),
(43, 100000000000, 'Efsanevi Kahraman', 'Efsanevi kahraman seviyede çalışıyorsun'),
(44, 250000000000, 'Kutsal Kahraman', 'Kutsal kahraman seviyede ustalaştın'),
(45, 500000000000, 'İlahi Kahraman', 'İlahi kahraman seviyede çalışıyorsun'),
(46, 1000000000000, 'Kozmik Kahraman', 'Kozmik kahraman seviyede ustalaştın'),
(47, 2500000000000, 'Evrensel Kahraman', 'Evrensel kahraman seviyede çalışıyorsun'),
(48, 5000000000000, 'Sonsuz Kahraman', 'Sonsuz kahraman seviyede ustalaştın'),
(49, 10000000000000, 'Zaman Ötesi Kahraman', 'Zaman ötesi kahraman seviyede çalışıyorsun'),
(50, 100000000000000, 'Obscuro Ustası', 'Obscuro sisteminde tam ustalaştın!')
ON CONFLICT (level) DO NOTHING;

-- Fonksiyonlar
-- XP kazandırma fonksiyonu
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

-- Günlük login XP kazandırma fonksiyonu
CREATE OR REPLACE FUNCTION daily_login_xp(
  p_user_id UUID
)
RETURNS JSON AS $$
DECLARE
  v_login_date DATE := CURRENT_DATE;
  v_xp_amount INTEGER := 10; -- Günlük login XP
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
    v_streak_bonus := (v_current_streak / 7) * 5; -- Her 7 gün için +5 XP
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

-- Kullanıcı seviye bilgisi alma fonksiyonu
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
