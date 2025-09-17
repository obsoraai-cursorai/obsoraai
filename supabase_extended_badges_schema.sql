-- Sprint 2.3: Badge (Madalya) Sistemi Genişletmesi
-- Obscuro Mobile App - Extended Badge System & Achievement Tracking

-- 1. Badge kategorilerini genişlet
ALTER TABLE badges ADD COLUMN IF NOT EXISTS tier INTEGER DEFAULT 1; -- 1, 2, 3, 4, 5
ALTER TABLE badges ADD COLUMN IF NOT EXISTS is_hidden BOOLEAN DEFAULT false; -- Gizli rozetler
ALTER TABLE badges ADD COLUMN IF NOT EXISTS unlock_date TIMESTAMP WITH TIME ZONE; -- Ne zaman açıldı
ALTER TABLE badges ADD COLUMN IF NOT EXISTS seasonal_event TEXT; -- Hangi etkinlikte açıldı

-- 2. badge_tiers tablosu (Rozet seviyeleri)
CREATE TABLE IF NOT EXISTS badge_tiers (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  tier INTEGER NOT NULL UNIQUE,
  name TEXT NOT NULL, -- 'Bronze', 'Silver', 'Gold', 'Platinum', 'Diamond'
  color TEXT NOT NULL,
  min_rarity TEXT NOT NULL,
  xp_multiplier DECIMAL(3,2) DEFAULT 1.0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 3. badge_collections tablosu (Rozet koleksiyonları)
CREATE TABLE IF NOT EXISTS badge_collections (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT,
  category TEXT DEFAULT 'general',
  required_badges INTEGER DEFAULT 1,
  collection_reward INTEGER DEFAULT 0, -- Koleksiyon tamamlandığında bonus XP
  active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 4. collection_badges tablosu (Koleksiyon-rozet ilişkisi)
CREATE TABLE IF NOT EXISTS collection_badges (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  collection_id UUID NOT NULL REFERENCES badge_collections(id) ON DELETE CASCADE,
  badge_id UUID NOT NULL REFERENCES badges(id) ON DELETE CASCADE,
  is_required BOOLEAN DEFAULT true,
  sort_order INTEGER DEFAULT 0,
  UNIQUE(collection_id, badge_id)
);

-- 5. user_badge_progress tablosu (Rozet ilerleme takibi)
CREATE TABLE IF NOT EXISTS user_badge_progress (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  badge_id UUID NOT NULL REFERENCES badges(id) ON DELETE CASCADE,
  progress INTEGER DEFAULT 0,
  max_progress INTEGER DEFAULT 1,
  is_unlocked BOOLEAN DEFAULT false,
  unlocked_at TIMESTAMP WITH TIME ZONE,
  last_updated TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(user_id, badge_id)
);

-- İndeksler
CREATE INDEX IF NOT EXISTS idx_badges_tier ON badges(tier);
CREATE INDEX IF NOT EXISTS idx_badges_seasonal ON badges(seasonal_event);
CREATE INDEX IF NOT EXISTS idx_badge_collections_category ON badge_collections(category);
CREATE INDEX IF NOT EXISTS idx_collection_badges_collection_id ON collection_badges(collection_id);
CREATE INDEX IF NOT EXISTS idx_user_badge_progress_user_id ON user_badge_progress(user_id);
CREATE INDEX IF NOT EXISTS idx_user_badge_progress_badge_id ON user_badge_progress(badge_id);

-- RLS etkinleştir
ALTER TABLE badge_tiers ENABLE ROW LEVEL SECURITY;
ALTER TABLE badge_collections ENABLE ROW LEVEL SECURITY;
ALTER TABLE collection_badges ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_badge_progress ENABLE ROW LEVEL SECURITY;

-- RLS Politikaları
-- Badge tiers: Herkes görebilir
CREATE POLICY "Anyone can view badge tiers" ON badge_tiers
  FOR SELECT USING (true);

-- Badge collections: Herkes aktif koleksiyonları görebilir
CREATE POLICY "Anyone can view active badge collections" ON badge_collections
  FOR SELECT USING (active = true);

-- Collection badges: Herkes görebilir
CREATE POLICY "Anyone can view collection badges" ON collection_badges
  FOR SELECT USING (true);

-- User badge progress: Kullanıcılar sadece kendi ilerlemelerini görebilir
CREATE POLICY "Users can view own badge progress" ON user_badge_progress
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own badge progress" ON user_badge_progress
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own badge progress" ON user_badge_progress
  FOR UPDATE USING (auth.uid() = user_id);

-- Rozet seviyelerini ekle
INSERT INTO badge_tiers (tier, name, color, min_rarity, xp_multiplier) VALUES
(1, 'Bronze', '#CD7F32', 'common', 1.0),
(2, 'Silver', '#C0C0C0', 'rare', 1.2),
(3, 'Gold', '#FFD700', 'epic', 1.5),
(4, 'Platinum', '#E5E4E2', 'legendary', 2.0),
(5, 'Diamond', '#B9F2FF', 'legendary', 3.0)
ON CONFLICT (tier) DO NOTHING;

-- Rozet koleksiyonlarını ekle
INSERT INTO badge_collections (name, description, category, required_badges, collection_reward) VALUES
('Video Ustası', 'Video analizi konusunda uzmanlaş', 'video', 5, 250),
('Streak Savaşçısı', 'Giriş serilerini koru ve geliştir', 'streak', 4, 200),
('XP Toplayıcı', 'XP toplama konusunda uzmanlaş', 'milestone', 6, 300),
('Sosyal Kelebek', 'Topluluk oluştur ve arkadaş edin', 'social', 3, 150),
('Obscuro Efsanesi', 'Tüm temel sistemleri tamamla', 'master', 10, 1000)
ON CONFLICT (name) DO NOTHING;

-- Yeni rozetleri ekle
INSERT INTO badges (name, description, icon_url, category, rarity, requirements, xp_bonus, tier, seasonal_event) VALUES
-- Video Analizi Rozetleri (Tier 1-2)
('Video Meraklısı', 'İlk video analizini tamamladın', '🎬', 'video', 'common', '{"action": "first_video_analysis"}', 25, 1, NULL),
('Video Öğrencisi', '5 video analiz ettin', '📹', 'video', 'common', '{"action": "video_analysis", "count": 5}', 50, 1, NULL),
('Video Ustası', '25 video analiz ettin', '🎥', 'video', 'rare', '{"action": "video_analysis", "count": 25}', 100, 2, NULL),
('Video Efsanesi', '100 video analiz ettin', '🏆', 'video', 'epic', '{"action": "video_analysis", "count": 100}', 500, 3, NULL),
('Video Ustası', '500 video analiz ettin', '👑', 'video', 'legendary', '{"action": "video_analysis", "count": 500}', 2000, 4, NULL),

-- Streak Rozetleri (Tier 1-3)
('Giriş Yapan', '3 gün üst üste giriş yaptın', '🔥', 'streak', 'common', '{"action": "streak", "days": 3}', 25, 1, NULL),
('Giriş Ustası', '7 gün üst üste giriş yaptın', '🔥🔥', 'streak', 'rare', '{"action": "streak", "days": 7}', 100, 2, NULL),
('Giriş Efsanesi', '30 gün üst üste giriş yaptın', '🔥🔥🔥', 'streak', 'epic', '{"action": "streak", "days": 30}', 500, 3, NULL),
('Giriş Ustası', '100 gün üst üste giriş yaptın', '🔥🔥🔥🔥', 'streak', 'legendary', '{"action": "streak", "days": 100}', 1500, 4, NULL),

-- Seviye Rozetleri (Tier 1-4)
('Yeni Başlayan', 'Seviye 5\'e ulaştın', '⭐', 'milestone', 'common', '{"action": "reach_level", "level": 5}', 50, 1, NULL),
('Deneyimli', 'Seviye 15\'e ulaştın', '⭐⭐', 'milestone', 'rare', '{"action": "reach_level", "level": 15}', 150, 2, NULL),
('Uzman', 'Seviye 30\'a ulaştın', '⭐⭐⭐', 'milestone', 'epic', '{"action": "reach_level", "level": 30}', 500, 3, NULL),
('Efsane', 'Seviye 50\'ye ulaştın', '👑', 'milestone', 'legendary', '{"action": "reach_level", "level": 50}', 2000, 4, NULL),
('Obscuro Ustası', 'Seviye 100\'e ulaştın', '💎', 'milestone', 'legendary', '{"action": "reach_level", "level": 100}', 5000, 5, NULL),

-- XP Rozetleri (Tier 1-4)
('XP Toplayıcı', '5,000 XP topladın', '💰', 'milestone', 'common', '{"action": "collect_xp", "amount": 5000}', 100, 1, NULL),
('XP Ustası', '25,000 XP topladın', '💰💰', 'milestone', 'rare', '{"action": "collect_xp", "amount": 25000}', 500, 2, NULL),
('XP Efsanesi', '100,000 XP topladın', '💰💰💰', 'milestone', 'epic', '{"action": "collect_xp", "amount": 100000}', 2000, 3, NULL),
('XP Ustası', '1,000,000 XP topladın', '💰💰💰💰', 'milestone', 'legendary', '{"action": "collect_xp", "amount": 1000000}', 10000, 4, NULL),

-- Görev Rozetleri (Tier 1-3)
('Görev Yapan', '10 görev tamamladın', '✅', 'achievement', 'common', '{"action": "complete_tasks", "count": 10}', 50, 1, NULL),
('Görev Ustası', '50 görev tamamladın', '✅✅', 'achievement', 'rare', '{"action": "complete_tasks", "count": 50}', 200, 2, NULL),
('Görev Efsanesi', '100 görev tamamladın', '✅✅✅', 'achievement', 'epic', '{"action": "complete_tasks", "count": 100}', 1000, 3, NULL),

-- Referral Rozetleri (Tier 2-3)
('Sosyal Kelebek', '3 arkadaş davet ettin', '🦋', 'social', 'rare', '{"action": "referral", "count": 3}', 150, 2, NULL),
('Topluluk Lideri', '10 arkadaş davet ettin', '👥', 'social', 'epic', '{"action": "referral", "count": 10}', 500, 3, NULL),

-- Kombinasyon Rozetleri (Tier 3-4)
('Çoklu Uzman', 'Streak ve video görevlerini aynı anda tamamla', '🎯', 'mixed', 'epic', '{"action": "multi_task_combo"}', 300, 3, NULL),
('Obscuro Ustası', 'Tüm temel rozetleri kazandın', '🏆', 'master', 'legendary', '{"action": "all_basic_badges"}', 1000, 4, NULL),

-- Özel Rozetler (Tier 2-4)
('Hızlı Başlangıç', 'İlk haftada 100 XP topladın', '🚀', 'special', 'rare', '{"action": "first_week_xp", "amount": 100}', 150, 2, NULL),
('Haftalık Savaşçı', 'Bir hafta boyunca her gün giriş yap ve video analiz et', '⚡', 'special', 'epic', '{"action": "weekly_combo"}', 400, 3, NULL),
('Aylık Uzman', 'Bir ay boyunca her gün giriş yap', '📅', 'special', 'epic', '{"action": "monthly_streak"}', 600, 3, NULL),
('Yılbaşı Özel', 'Yılbaşında giriş yap', '🎄', 'special', 'rare', '{"action": "new_year_login"}', 100, 2, 'new_year_2024'),
('Yaz Etkinliği', 'Yaz aylarında 50 video analiz et', '☀️', 'special', 'epic', '{"action": "summer_video_challenge"}', 300, 3, 'summer_2024')
ON CONFLICT (name) DO NOTHING;

-- Koleksiyon-rozet ilişkilerini ekle
INSERT INTO collection_badges (collection_id, badge_id, is_required, sort_order) VALUES
-- Video Ustası Koleksiyonu
((SELECT id FROM badge_collections WHERE name = 'Video Ustası'), 
 (SELECT id FROM badges WHERE name = 'Video Meraklısı'), true, 1),
((SELECT id FROM badge_collections WHERE name = 'Video Ustası'), 
 (SELECT id FROM badges WHERE name = 'Video Öğrencisi'), true, 2),
((SELECT id FROM badge_collections WHERE name = 'Video Ustası'), 
 (SELECT id FROM badges WHERE name = 'Video Ustası'), true, 3),
((SELECT id FROM badge_collections WHERE name = 'Video Ustası'), 
 (SELECT id FROM badges WHERE name = 'Video Efsanesi'), true, 4),
((SELECT id FROM badge_collections WHERE name = 'Video Ustası'), 
 (SELECT id FROM badges WHERE name = 'Video Ustası'), true, 5),

-- Streak Savaşçısı Koleksiyonu
((SELECT id FROM badge_collections WHERE name = 'Streak Savaşçısı'), 
 (SELECT id FROM badges WHERE name = 'Giriş Yapan'), true, 1),
((SELECT id FROM badge_collections WHERE name = 'Streak Savaşçısı'), 
 (SELECT id FROM badges WHERE name = 'Giriş Ustası'), true, 2),
((SELECT id FROM badge_collections WHERE name = 'Streak Savaşçısı'), 
 (SELECT id FROM badges WHERE name = 'Giriş Efsanesi'), true, 3),
((SELECT id FROM badge_collections WHERE name = 'Streak Savaşçısı'), 
 (SELECT id FROM badges WHERE name = 'Giriş Ustası'), true, 4),

-- XP Toplayıcı Koleksiyonu
((SELECT id FROM badge_collections WHERE name = 'XP Toplayıcı'), 
 (SELECT id FROM badges WHERE name = 'XP Toplayıcı'), true, 1),
((SELECT id FROM badge_collections WHERE name = 'XP Toplayıcı'), 
 (SELECT id FROM badges WHERE name = 'XP Ustası'), true, 2),
((SELECT id FROM badge_collections WHERE name = 'XP Toplayıcı'), 
 (SELECT id FROM badges WHERE name = 'XP Efsanesi'), true, 3),
((SELECT id FROM badge_collections WHERE name = 'XP Toplayıcı'), 
 (SELECT id FROM badges WHERE name = 'XP Ustası'), true, 4),
((SELECT id FROM badge_collections WHERE name = 'XP Toplayıcı'), 
 (SELECT id FROM badges WHERE name = 'Yeni Başlayan'), true, 5),
((SELECT id FROM badge_collections WHERE name = 'XP Toplayıcı'), 
 (SELECT id FROM badges WHERE name = 'Deneyimli'), true, 6),

-- Sosyal Kelebek Koleksiyonu
((SELECT id FROM badge_collections WHERE name = 'Sosyal Kelebek'), 
 (SELECT id FROM badges WHERE name = 'Sosyal Kelebek'), true, 1),
((SELECT id FROM badge_collections WHERE name = 'Sosyal Kelebek'), 
 (SELECT id FROM badges WHERE name = 'Topluluk Lideri'), true, 2),
((SELECT id FROM badge_collections WHERE name = 'Sosyal Kelebek'), 
 (SELECT id FROM badges WHERE name = 'Çoklu Uzman'), true, 3),

-- Obscuro Efsanesi Koleksiyonu
((SELECT id FROM badge_collections WHERE name = 'Obscuro Efsanesi'), 
 (SELECT id FROM badges WHERE name = 'Video Efsanesi'), true, 1),
((SELECT id FROM badge_collections WHERE name = 'Obscuro Efsanesi'), 
 (SELECT id FROM badges WHERE name = 'Giriş Efsanesi'), true, 2),
((SELECT id FROM badge_collections WHERE name = 'Obscuro Efsanesi'), 
 (SELECT id FROM badges WHERE name = 'Efsane'), true, 3),
((SELECT id FROM badge_collections WHERE name = 'Obscuro Efsanesi'), 
 (SELECT id FROM badges WHERE name = 'XP Efsanesi'), true, 4),
((SELECT id FROM badge_collections WHERE name = 'Obscuro Efsanesi'), 
 (SELECT id FROM badges WHERE name = 'Görev Efsanesi'), true, 5),
((SELECT id FROM badge_collections WHERE name = 'Obscuro Efsanesi'), 
 (SELECT id FROM badges WHERE name = 'Topluluk Lideri'), true, 6),
((SELECT id FROM badge_collections WHERE name = 'Obscuro Efsanesi'), 
 (SELECT id FROM badges WHERE name = 'Çoklu Uzman'), true, 7),
((SELECT id FROM badge_collections WHERE name = 'Obscuro Efsanesi'), 
 (SELECT id FROM badges WHERE name = 'Haftalık Savaşçı'), true, 8),
((SELECT id FROM badge_collections WHERE name = 'Obscuro Efsanesi'), 
 (SELECT id FROM badges WHERE name = 'Aylık Uzman'), true, 9),
((SELECT id FROM badge_collections WHERE name = 'Obscuro Efsanesi'), 
 (SELECT id FROM badges WHERE name = 'Obscuro Ustası'), true, 10)
ON CONFLICT (collection_id, badge_id) DO NOTHING;

-- Fonksiyonlar

-- 1. Rozet ilerlemesini kontrol et ve güncelle
CREATE OR REPLACE FUNCTION check_badge_progress(p_user_id UUID)
RETURNS JSON AS $$
DECLARE
  v_badge badges%ROWTYPE;
  v_progress user_badge_progress%ROWTYPE;
  v_current_value INTEGER;
  v_required_value INTEGER;
  v_is_unlocked BOOLEAN;
  v_new_badges INTEGER DEFAULT 0;
  v_result JSON;
BEGIN
  -- Tüm aktif rozetleri kontrol et
  FOR v_badge IN SELECT * FROM badges WHERE active = true LOOP
    -- Kullanıcının bu rozet için ilerlemesini al
    SELECT * INTO v_progress FROM user_badge_progress 
    WHERE user_id = p_user_id AND badge_id = v_badge.id;
    
    IF NOT FOUND THEN
      -- İlk kez kontrol ediliyor
      INSERT INTO user_badge_progress (user_id, badge_id, max_progress)
      VALUES (p_user_id, v_badge.id, 1);
      
      v_progress.progress := 0;
      v_progress.max_progress := 1;
      v_progress.is_unlocked := false;
    END IF;
    
    -- Rozet zaten kazanılmış mı?
    IF v_progress.is_unlocked THEN
      CONTINUE;
    END IF;
    
    -- Mevcut değeri hesapla
    v_current_value := 0;
    v_required_value := 1;
    
    CASE v_badge.requirements->>'action'
      WHEN 'first_video_analysis' THEN
        SELECT COUNT(*) INTO v_current_value
        FROM xp_events 
        WHERE user_id = p_user_id AND source = 'video_analysis';
        v_required_value := 1;
      
      WHEN 'video_analysis' THEN
        SELECT COUNT(*) INTO v_current_value
        FROM xp_events 
        WHERE user_id = p_user_id AND source = 'video_analysis';
        v_required_value := (v_badge.requirements->>'count')::INTEGER;
      
      WHEN 'streak' THEN
        SELECT current_streak INTO v_current_value
        FROM user_streak_tracking 
        WHERE user_id = p_user_id;
        v_required_value := (v_badge.requirements->>'days')::INTEGER;
      
      WHEN 'reach_level' THEN
        SELECT level INTO v_current_value
        FROM users 
        WHERE id = p_user_id;
        v_required_value := (v_badge.requirements->>'level')::INTEGER;
      
      WHEN 'collect_xp' THEN
        SELECT total_xp INTO v_current_value
        FROM users 
        WHERE id = p_user_id;
        v_required_value := (v_badge.requirements->>'amount')::INTEGER;
      
      WHEN 'complete_tasks' THEN
        SELECT COUNT(DISTINCT task_id) INTO v_current_value
        FROM user_tasks 
        WHERE user_id = p_user_id;
        v_required_value := (v_badge.requirements->>'count')::INTEGER;
      
      WHEN 'referral' THEN
        SELECT COUNT(*) INTO v_current_value
        FROM referrals 
        WHERE referrer_id = p_user_id AND status = 'completed';
        v_required_value := (v_badge.requirements->>'count')::INTEGER;
      
      WHEN 'first_week_xp' THEN
        SELECT total_xp INTO v_current_value
        FROM users u
        WHERE u.id = p_user_id 
        AND u.created_at >= CURRENT_DATE - INTERVAL '7 days';
        v_required_value := (v_badge.requirements->>'amount')::INTEGER;
      
      WHEN 'weekly_combo' THEN
        -- Haftalık kombinasyon kontrolü (basit)
        v_current_value := 0;
        v_required_value := 1;
      
      WHEN 'monthly_streak' THEN
        -- Aylık streak kontrolü (basit)
        v_current_value := 0;
        v_required_value := 1;
      
      WHEN 'new_year_login' THEN
        -- Yılbaşı kontrolü
        IF EXTRACT(month FROM CURRENT_DATE) = 1 AND EXTRACT(day FROM CURRENT_DATE) = 1 THEN
          v_current_value := 1;
        ELSE
          v_current_value := 0;
        END IF;
        v_required_value := 1;
      
      WHEN 'summer_video_challenge' THEN
        -- Yaz aylarında video analizi
        IF EXTRACT(month FROM CURRENT_DATE) IN (6, 7, 8) THEN
          SELECT COUNT(*) INTO v_current_value
          FROM xp_events 
          WHERE user_id = p_user_id 
          AND source = 'video_analysis'
          AND EXTRACT(month FROM created_at) IN (6, 7, 8);
        ELSE
          v_current_value := 0;
        END IF;
        v_required_value := 50;
      
      ELSE
        v_current_value := 0;
        v_required_value := 1;
    END CASE;
    
    -- İlerlemeyi güncelle
    UPDATE user_badge_progress SET
      progress = v_current_value,
      max_progress = v_required_value,
      last_updated = NOW()
    WHERE user_id = p_user_id AND badge_id = v_badge.id;
    
    -- Rozet kazanıldı mı?
    v_is_unlocked := v_current_value >= v_required_value;
    
    IF v_is_unlocked AND NOT v_progress.is_unlocked THEN
      -- Rozeti kazan
      UPDATE user_badge_progress SET
        is_unlocked = true,
        unlocked_at = NOW()
      WHERE user_id = p_user_id AND badge_id = v_badge.id;
      
      -- user_badges tablosuna ekle
      INSERT INTO user_badges (user_id, badge_id)
      VALUES (p_user_id, v_badge.id);
      
      -- Bonus XP ver
      IF v_badge.xp_bonus > 0 THEN
        PERFORM award_xp(p_user_id, v_badge.xp_bonus, 'badge', 
          format('Badge earned: %s (+%s bonus XP)', v_badge.name, v_badge.xp_bonus)
        );
      END IF;
      
      v_new_badges := v_new_badges + 1;
    END IF;
  END LOOP;
  
  -- Sonucu döndür
  v_result := json_build_object(
    'new_badges_earned', v_new_badges,
    'message', CASE 
      WHEN v_new_badges > 0 THEN format('%s yeni rozet kazandın!', v_new_badges)
      ELSE 'Yeni rozet yok'
    END
  );
  
  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 2. Koleksiyon ilerlemesini kontrol et
CREATE OR REPLACE FUNCTION check_collection_progress(p_user_id UUID)
RETURNS JSON AS $$
DECLARE
  v_collection badge_collections%ROWTYPE;
  v_user_badges INTEGER;
  v_collection_progress JSON;
  v_result JSON;
BEGIN
  SELECT json_agg(
    json_build_object(
      'collection_id', bc.id,
      'name', bc.name,
      'description', bc.description,
      'category', bc.category,
      'required_badges', bc.required_badges,
      'collection_reward', bc.collection_reward,
      'user_badges', (
        SELECT COUNT(*)
        FROM user_badges ub
        JOIN collection_badges cb ON ub.badge_id = cb.badge_id
        WHERE cb.collection_id = bc.id AND ub.user_id = p_user_id
      ),
      'is_completed', (
        SELECT COUNT(*) >= bc.required_badges
        FROM user_badges ub
        JOIN collection_badges cb ON ub.badge_id = cb.badge_id
        WHERE cb.collection_id = bc.id AND ub.user_id = p_user_id
      )
    )
  ) INTO v_collection_progress
  FROM badge_collections bc
  WHERE bc.active = true
  ORDER BY bc.name;
  
  -- Sonucu döndür
  v_result := json_build_object(
    'collections', COALESCE(v_collection_progress, '[]'::json)
  );
  
  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 3. Rozet istatistiklerini al
CREATE OR REPLACE FUNCTION get_badge_statistics(p_user_id UUID)
RETURNS JSON AS $$
DECLARE
  v_total_badges INTEGER;
  v_earned_badges INTEGER;
  v_badges_by_rarity JSON;
  v_badges_by_tier JSON;
  v_badges_by_category JSON;
  v_recent_badges JSON;
BEGIN
  -- Toplam rozet sayısı
  SELECT COUNT(*) INTO v_total_badges FROM badges WHERE active = true;
  
  -- Kazanılan rozet sayısı
  SELECT COUNT(*) INTO v_earned_badges
  FROM user_badges ub
  JOIN badges b ON ub.badge_id = b.id
  WHERE ub.user_id = p_user_id;
  
  -- Nadirliğe göre rozetler
  SELECT json_object_agg(rarity, count) INTO v_badges_by_rarity
  FROM (
    SELECT b.rarity, COUNT(*) as count
    FROM user_badges ub
    JOIN badges b ON ub.badge_id = b.id
    WHERE ub.user_id = p_user_id
    GROUP BY b.rarity
  ) rarity_counts;
  
  -- Seviyeye göre rozetler
  SELECT json_object_agg(tier_name, count) INTO v_badges_by_tier
  FROM (
    SELECT bt.name as tier_name, COUNT(*) as count
    FROM user_badges ub
    JOIN badges b ON ub.badge_id = b.id
    JOIN badge_tiers bt ON b.tier = bt.tier
    WHERE ub.user_id = p_user_id
    GROUP BY bt.name, bt.tier
    ORDER BY bt.tier
  ) tier_counts;
  
  -- Kategoriye göre rozetler
  SELECT json_object_agg(category, count) INTO v_badges_by_category
  FROM (
    SELECT b.category, COUNT(*) as count
    FROM user_badges ub
    JOIN badges b ON ub.badge_id = b.id
    WHERE ub.user_id = p_user_id
    GROUP BY b.category
  ) category_counts;
  
  -- Son kazanılan rozetler
  SELECT json_agg(
    json_build_object(
      'badge_name', b.name,
      'badge_icon', b.icon_url,
      'rarity', b.rarity,
      'earned_at', ub.awarded_at
    )
  ) INTO v_recent_badges
  FROM user_badges ub
  JOIN badges b ON ub.badge_id = b.id
  WHERE ub.user_id = p_user_id
  ORDER BY ub.awarded_at DESC
  LIMIT 5;
  
  RETURN json_build_object(
    'total_badges', v_total_badges,
    'earned_badges', v_earned_badges,
    'completion_percentage', ROUND((v_earned_badges::DECIMAL / v_total_badges) * 100, 1),
    'badges_by_rarity', COALESCE(v_badges_by_rarity, '{}'::json),
    'badges_by_tier', COALESCE(v_badges_by_tier, '{}'::json),
    'badges_by_category', COALESCE(v_badges_by_category, '{}'::json),
    'recent_badges', COALESCE(v_recent_badges, '[]'::json)
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
