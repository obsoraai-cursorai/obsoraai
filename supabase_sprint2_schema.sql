-- Sprint 2: Görevler, Madalyalar ve Otomatik Ödül Sistemi
-- Obscuro Mobile App - Task & Badge System

-- 1. tasks tablosu (Uygulamadaki görevler)
CREATE TABLE IF NOT EXISTS tasks (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  title TEXT NOT NULL,
  description TEXT,
  type TEXT NOT NULL CHECK (type IN ('once', 'daily', 'repeatable', 'weekly', 'monthly')),
  xp_reward INTEGER NOT NULL DEFAULT 10,
  category TEXT DEFAULT 'general',
  requirements JSONB, -- Görev gereksinimleri (örn: {"video_count": 5, "min_confidence": 0.8})
  active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 2. user_tasks tablosu (Kullanıcının görev tamamlama durumu)
CREATE TABLE IF NOT EXISTS user_tasks (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  task_id UUID NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  completed_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  progress INTEGER DEFAULT 1, -- Görev ilerlemesi (örn: 3/5 video analiz edildi)
  max_progress INTEGER DEFAULT 1, -- Görev için gerekli maksimum ilerleme
  UNIQUE(user_id, task_id, DATE(completed_at)) -- Günlük görevler için tarih bazlı unique
);

-- 3. badges tablosu (Kazanılabilecek rozetler)
CREATE TABLE IF NOT EXISTS badges (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,
  description TEXT NOT NULL,
  icon_url TEXT,
  category TEXT DEFAULT 'achievement',
  rarity TEXT DEFAULT 'common' CHECK (rarity IN ('common', 'rare', 'epic', 'legendary')),
  requirements JSONB NOT NULL, -- Rozet kazanım koşulları
  xp_bonus INTEGER DEFAULT 0, -- Rozet kazanımında ek XP
  active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 4. user_badges tablosu (Kullanıcının kazandığı rozetler)
CREATE TABLE IF NOT EXISTS user_badges (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  badge_id UUID NOT NULL REFERENCES badges(id) ON DELETE CASCADE,
  awarded_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(user_id, badge_id) -- Her rozet sadece bir kez kazanılabilir
);

-- 5. task_categories tablosu (Görev kategorileri)
CREATE TABLE IF NOT EXISTS task_categories (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,
  description TEXT,
  color TEXT DEFAULT '#3B82F6',
  icon TEXT DEFAULT 'star',
  sort_order INTEGER DEFAULT 0,
  active BOOLEAN DEFAULT true
);

-- İndeksler oluştur
CREATE INDEX IF NOT EXISTS idx_tasks_type ON tasks(type);
CREATE INDEX IF NOT EXISTS idx_tasks_category ON tasks(category);
CREATE INDEX IF NOT EXISTS idx_tasks_active ON tasks(active);
CREATE INDEX IF NOT EXISTS idx_user_tasks_user_id ON user_tasks(user_id);
CREATE INDEX IF NOT EXISTS idx_user_tasks_task_id ON user_tasks(task_id);
CREATE INDEX IF NOT EXISTS idx_user_tasks_completed_at ON user_tasks(completed_at);
CREATE INDEX IF NOT EXISTS idx_badges_category ON badges(category);
CREATE INDEX IF NOT EXISTS idx_badges_rarity ON badges(rarity);
CREATE INDEX IF NOT EXISTS idx_user_badges_user_id ON user_badges(user_id);
CREATE INDEX IF NOT EXISTS idx_user_badges_badge_id ON user_badges(badge_id);

-- RLS (Row Level Security) etkinleştir
ALTER TABLE tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE badges ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_badges ENABLE ROW LEVEL SECURITY;
ALTER TABLE task_categories ENABLE ROW LEVEL SECURITY;

-- RLS Politikaları
-- Tasks: Herkes aktif görevleri görebilir
CREATE POLICY "Anyone can view active tasks" ON tasks
  FOR SELECT USING (active = true);

-- User Tasks: Kullanıcılar sadece kendi görev durumlarını görebilir
CREATE POLICY "Users can view own task progress" ON user_tasks
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own task progress" ON user_tasks
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own task progress" ON user_tasks
  FOR UPDATE USING (auth.uid() = user_id);

-- Badges: Herkes rozetleri görebilir
CREATE POLICY "Anyone can view badges" ON badges
  FOR SELECT USING (active = true);

-- User Badges: Kullanıcılar sadece kendi rozetlerini görebilir
CREATE POLICY "Users can view own badges" ON user_badges
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own badges" ON user_badges
  FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Task Categories: Herkes kategorileri görebilir
CREATE POLICY "Anyone can view task categories" ON task_categories
  FOR SELECT USING (active = true);

-- updated_at trigger fonksiyonu (zaten mevcut, tekrar eklenmez)
-- CREATE OR REPLACE FUNCTION update_updated_at_column() ...

-- updated_at trigger'ları
CREATE TRIGGER update_tasks_updated_at
  BEFORE UPDATE ON tasks
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- Görev kategorilerini ekle
INSERT INTO task_categories (name, description, color, icon, sort_order) VALUES
('daily', 'Günlük Görevler', '#10B981', 'calendar', 1),
('video', 'Video Analizi', '#3B82F6', 'videocam', 2),
('streak', 'Giriş Serisi', '#F59E0B', 'flame', 3),
('milestone', 'Kilometre Taşları', '#8B5CF6', 'trophy', 4),
('social', 'Sosyal Etkileşim', '#EC4899', 'people', 5),
('premium', 'Premium Görevler', '#F97316', 'diamond', 6)
ON CONFLICT (name) DO NOTHING;

-- Temel görevleri ekle
INSERT INTO tasks (title, description, type, xp_reward, category, requirements) VALUES
-- Günlük Görevler
('Günlük Giriş', 'Bugün uygulamaya giriş yap', 'daily', 10, 'daily', '{"action": "login"}'),
('Video Analizi', 'Bir video analiz et', 'daily', 25, 'video', '{"action": "video_analysis", "count": 1}'),
('Streak Koruma', 'Giriş serini koru', 'daily', 15, 'streak', '{"action": "maintain_streak"}'),

-- Tek Seferlik Görevler
('İlk Video', 'İlk video analizini tamamla', 'once', 50, 'video', '{"action": "first_video_analysis"}'),
('5 Video Analizi', '5 video analiz et', 'once', 100, 'video', '{"action": "video_analysis", "count": 5}'),
('10 Video Analizi', '10 video analiz et', 'once', 200, 'video', '{"action": "video_analysis", "count": 10}'),
('25 Video Analizi', '25 video analiz et', 'once', 500, 'video', '{"action": "video_analysis", "count": 25}'),
('50 Video Analizi', '50 video analiz et', 'once', 1000, 'video', '{"action": "video_analysis", "count": 50}'),

-- Streak Görevleri
('3 Günlük Seri', '3 gün üst üste giriş yap', 'once', 75, 'streak', '{"action": "streak", "days": 3}'),
('7 Günlük Seri', '7 gün üst üste giriş yap', 'once', 200, 'streak', '{"action": "streak", "days": 7}'),
('14 Günlük Seri', '14 gün üst üste giriş yap', 'once', 500, 'streak', '{"action": "streak", "days": 14}'),
('30 Günlük Seri', '30 gün üst üste giriş yap', 'once', 1000, 'streak', '{"action": "streak", "days": 30}'),

-- Seviye Görevleri
('Seviye 5', 'Seviye 5\'e ulaş', 'once', 100, 'milestone', '{"action": "reach_level", "level": 5}'),
('Seviye 10', 'Seviye 10\'a ulaş', 'once', 250, 'milestone', '{"action": "reach_level", "level": 10}'),
('Seviye 20', 'Seviye 20\'ye ulaş', 'once', 500, 'milestone', '{"action": "reach_level", "level": 20}'),
('Seviye 30', 'Seviye 30\'a ulaş', 'once', 1000, 'milestone', '{"action": "reach_level", "level": 30}'),

-- Tekrarlanabilir Görevler
('Video Ustası', '100 video analiz et', 'repeatable', 2000, 'video', '{"action": "video_analysis", "count": 100}'),
('Giriş Ustası', '100 gün giriş yap', 'repeatable', 1500, 'streak', '{"action": "login", "count": 100}'),
('XP Toplayıcı', '10,000 XP topla', 'repeatable', 1000, 'milestone', '{"action": "collect_xp", "amount": 10000}'),
('Görev Ustası', '50 görev tamamla', 'repeatable', 1000, 'milestone', '{"action": "complete_tasks", "count": 50}'),

-- Haftalık Görevler
('Haftalık Video', 'Bu hafta 7 video analiz et', 'weekly', 150, 'video', '{"action": "weekly_video_analysis", "count": 7}'),
('Haftalık Streak', 'Bu hafta her gün giriş yap', 'weekly', 200, 'streak', '{"action": "weekly_streak", "days": 7}'),

-- Aylık Görevler
('Aylık Video', 'Bu ay 30 video analiz et', 'monthly', 500, 'video', '{"action": "monthly_video_analysis", "count": 30}'),
('Aylık XP', 'Bu ay 5,000 XP topla', 'monthly', 750, 'milestone', '{"action": "monthly_xp", "amount": 5000}')
ON CONFLICT (title) DO NOTHING;

-- Temel rozetleri ekle
INSERT INTO badges (name, description, icon_url, category, rarity, requirements, xp_bonus) VALUES
-- Video Analizi Rozetleri
('İlk Adım', 'İlk video analizini tamamladın', '🎬', 'video', 'common', '{"action": "first_video_analysis"}', 25),
('Video Meraklısı', '5 video analiz ettin', '📹', 'video', 'common', '{"action": "video_analysis", "count": 5}', 50),
('Video Ustası', '25 video analiz ettin', '🎥', 'video', 'rare', '{"action": "video_analysis", "count": 25}', 100),
('Video Efsanesi', '100 video analiz ettin', '🏆', 'video', 'epic', '{"action": "video_analysis", "count": 100}', 500),

-- Streak Rozetleri
('Giriş Yapan', '3 gün üst üste giriş yaptın', '🔥', 'streak', 'common', '{"action": "streak", "days": 3}', 25),
('Giriş Ustası', '7 gün üst üste giriş yaptın', '🔥🔥', 'streak', 'rare', '{"action": "streak", "days": 7}', 100),
('Giriş Efsanesi', '30 gün üst üste giriş yaptın', '🔥🔥🔥', 'streak', 'epic', '{"action": "streak", "days": 30}', 500),

-- Seviye Rozetleri
('Yeni Başlayan', 'Seviye 5\'e ulaştın', '⭐', 'milestone', 'common', '{"action": "reach_level", "level": 5}', 50),
('Deneyimli', 'Seviye 15\'e ulaştın', '⭐⭐', 'milestone', 'rare', '{"action": "reach_level", "level": 15}', 150),
('Uzman', 'Seviye 30\'a ulaştın', '⭐⭐⭐', 'milestone', 'epic', '{"action": "reach_level", "level": 30}', 500),
('Efsane', 'Seviye 50\'ye ulaştın', '👑', 'milestone', 'legendary', '{"action": "reach_level", "level": 50}', 2000),

-- Görev Rozetleri
('Görev Yapan', '10 görev tamamladın', '✅', 'achievement', 'common', '{"action": "complete_tasks", "count": 10}', 50),
('Görev Ustası', '50 görev tamamladın', '✅✅', 'achievement', 'rare', '{"action": "complete_tasks", "count": 50}', 200),
('Görev Efsanesi', '100 görev tamamladın', '✅✅✅', 'achievement', 'epic', '{"action": "complete_tasks", "count": 100}', 1000),

-- XP Rozetleri
('XP Toplayıcı', '5,000 XP topladın', '💰', 'milestone', 'common', '{"action": "collect_xp", "amount": 5000}', 100),
('XP Ustası', '25,000 XP topladın', '💰💰', 'milestone', 'rare', '{"action": "collect_xp", "amount": 25000}', 500),
('XP Efsanesi', '100,000 XP topladın', '💰💰💰', 'milestone', 'epic', '{"action": "collect_xp", "amount": 100000}', 2000),

-- Özel Rozetler
('Hızlı Başlangıç', 'İlk haftada 100 XP topladın', '🚀', 'special', 'rare', '{"action": "first_week_xp", "amount": 100}', 150),
('Sosyal Kelebek', '7 gün üst üste giriş yap ve video analiz et', '🦋', 'special', 'epic', '{"action": "social_butterfly"}', 300),
('Obscuro Ustası', 'Tüm temel rozetleri kazandın', '👑', 'special', 'legendary', '{"action": "all_basic_badges"}', 1000)
ON CONFLICT (name) DO NOTHING;

-- Fonksiyonlar
-- Görev tamamlama fonksiyonu
CREATE OR REPLACE FUNCTION complete_task(
  p_user_id UUID,
  p_task_id UUID,
  p_progress INTEGER DEFAULT 1
)
RETURNS JSON AS $$
DECLARE
  v_task tasks%ROWTYPE;
  v_user_task user_tasks%ROWTYPE;
  v_xp_awarded INTEGER;
  v_badge_triggered BOOLEAN DEFAULT false;
  v_result JSON;
BEGIN
  -- Görevi al
  SELECT * INTO v_task FROM tasks WHERE id = p_task_id AND active = true;
  IF NOT FOUND THEN
    RETURN json_build_object(
      'success', false,
      'message', 'Task not found or inactive'
    );
  END IF;

  -- Görev tipine göre kontrol
  IF v_task.type = 'once' THEN
    -- Tek seferlik görev: daha önce tamamlanmış mı?
    IF EXISTS (SELECT 1 FROM user_tasks WHERE user_id = p_user_id AND task_id = p_task_id) THEN
      RETURN json_build_object(
        'success', false,
        'message', 'Task already completed'
      );
    END IF;
  ELSIF v_task.type = 'daily' THEN
    -- Günlük görev: bugün tamamlanmış mı?
    IF EXISTS (
      SELECT 1 FROM user_tasks 
      WHERE user_id = p_user_id AND task_id = p_task_id 
      AND DATE(completed_at) = CURRENT_DATE
    ) THEN
      RETURN json_build_object(
        'success', false,
        'message', 'Daily task already completed today'
      );
    END IF;
  ELSIF v_task.type = 'weekly' THEN
    -- Haftalık görev: bu hafta tamamlanmış mı?
    IF EXISTS (
      SELECT 1 FROM user_tasks 
      WHERE user_id = p_user_id AND task_id = p_task_id 
      AND DATE_TRUNC('week', completed_at) = DATE_TRUNC('week', CURRENT_DATE)
    ) THEN
      RETURN json_build_object(
        'success', false,
        'message', 'Weekly task already completed this week'
      );
    END IF;
  ELSIF v_task.type = 'monthly' THEN
    -- Aylık görev: bu ay tamamlanmış mı?
    IF EXISTS (
      SELECT 1 FROM user_tasks 
      WHERE user_id = p_user_id AND task_id = p_task_id 
      AND DATE_TRUNC('month', completed_at) = DATE_TRUNC('month', CURRENT_DATE)
    ) THEN
      RETURN json_build_object(
        'success', false,
        'message', 'Monthly task already completed this month'
      );
    END IF;
  END IF;

  -- Görev tamamlandı olarak işaretle
  INSERT INTO user_tasks (user_id, task_id, progress, max_progress)
  VALUES (p_user_id, p_task_id, p_progress, v_task.requirements->>'count'::INTEGER)
  ON CONFLICT (user_id, task_id, DATE(completed_at)) DO UPDATE SET
    progress = EXCLUDED.progress,
    completed_at = NOW();

  -- XP kazandır
  v_xp_awarded := v_task.xp_reward;
  PERFORM award_xp(p_user_id, v_xp_awarded, 'task', 
    format('Task completed: %s', v_task.title)
  );

  -- Rozet kontrolü yap
  v_badge_triggered := check_for_badges(p_user_id);

  -- Sonucu döndür
  v_result := json_build_object(
    'success', true,
    'task_id', p_task_id,
    'task_title', v_task.title,
    'xp_awarded', v_xp_awarded,
    'badge_triggered', v_badge_triggered,
    'message', format('Task "%s" completed! +%s XP', v_task.title, v_xp_awarded)
  );

  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Otomatik rozet kontrolü
CREATE OR REPLACE FUNCTION check_for_badges(p_user_id UUID)
RETURNS BOOLEAN AS $$
DECLARE
  v_badge badges%ROWTYPE;
  v_badge_awarded BOOLEAN DEFAULT false;
  v_condition_met BOOLEAN DEFAULT false;
  v_user_level INTEGER;
  v_total_xp INTEGER;
  v_video_count INTEGER;
  v_streak_days INTEGER;
  v_task_count INTEGER;
BEGIN
  -- Kullanıcı bilgilerini al
  SELECT level, total_xp INTO v_user_level, v_total_xp
  FROM users WHERE id = p_user_id;

  -- Video analiz sayısını al
  SELECT COUNT(*) INTO v_video_count
  FROM xp_events 
  WHERE user_id = p_user_id AND source = 'video_analysis';

  -- Mevcut streak'i al
  SELECT current_streak INTO v_streak_days
  FROM daily_streaks 
  WHERE user_id = p_user_id;

  -- Tamamlanan görev sayısını al
  SELECT COUNT(DISTINCT task_id) INTO v_task_count
  FROM user_tasks 
  WHERE user_id = p_user_id;

  -- Tüm aktif rozetleri kontrol et
  FOR v_badge IN SELECT * FROM badges WHERE active = true LOOP
    -- Rozet zaten kazanılmış mı?
    IF EXISTS (SELECT 1 FROM user_badges WHERE user_id = p_user_id AND badge_id = v_badge.id) THEN
      CONTINUE;
    END IF;

    -- Koşulları kontrol et
    v_condition_met := false;
    
    CASE v_badge.requirements->>'action'
      WHEN 'first_video_analysis' THEN
        v_condition_met := v_video_count >= 1;
      
      WHEN 'video_analysis' THEN
        v_condition_met := v_video_count >= (v_badge.requirements->>'count')::INTEGER;
      
      WHEN 'streak' THEN
        v_condition_met := v_streak_days >= (v_badge.requirements->>'days')::INTEGER;
      
      WHEN 'reach_level' THEN
        v_condition_met := v_user_level >= (v_badge.requirements->>'level')::INTEGER;
      
      WHEN 'collect_xp' THEN
        v_condition_met := v_total_xp >= (v_badge.requirements->>'amount')::INTEGER;
      
      WHEN 'complete_tasks' THEN
        v_condition_met := v_task_count >= (v_badge.requirements->>'count')::INTEGER;
      
      WHEN 'first_week_xp' THEN
        -- İlk haftada 100 XP kontrolü
        v_condition_met := EXISTS (
          SELECT 1 FROM users u
          WHERE u.id = p_user_id 
          AND u.created_at >= CURRENT_DATE - INTERVAL '7 days'
          AND u.total_xp >= 100
        );
      
      WHEN 'social_butterfly' THEN
        -- 7 gün üst üste giriş ve video analiz
        v_condition_met := v_streak_days >= 7 AND v_video_count >= 7;
      
      WHEN 'all_basic_badges' THEN
        -- Tüm temel rozetler kazanılmış mı?
        v_condition_met := (
          SELECT COUNT(*) FROM user_badges ub
          JOIN badges b ON ub.badge_id = b.id
          WHERE ub.user_id = p_user_id AND b.rarity IN ('common', 'rare')
        ) >= 10; -- En az 10 temel rozet
      
      ELSE
        v_condition_met := false;
    END CASE;

    -- Koşul sağlanıyorsa rozeti ver
    IF v_condition_met THEN
      INSERT INTO user_badges (user_id, badge_id)
      VALUES (p_user_id, v_badge.id);

      -- Rozet bonus XP'si varsa ver
      IF v_badge.xp_bonus > 0 THEN
        PERFORM award_xp(p_user_id, v_badge.xp_bonus, 'admin', 
          format('Badge earned: %s (+%s bonus XP)', v_badge.name, v_badge.xp_bonus)
        );
      END IF;

      v_badge_awarded := true;
      
      -- Log
      RAISE NOTICE 'Badge awarded: % to user %', v_badge.name, p_user_id;
    END IF;
  END LOOP;

  RETURN v_badge_awarded;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Kullanıcının görev durumunu al
CREATE OR REPLACE FUNCTION get_user_task_status(p_user_id UUID)
RETURNS JSON AS $$
DECLARE
  v_result JSON;
  v_completed_tasks JSON;
  v_available_tasks JSON;
  v_badges JSON;
BEGIN
  -- Tamamlanan görevler
  SELECT json_agg(
    json_build_object(
      'task_id', t.id,
      'title', t.title,
      'description', t.description,
      'type', t.type,
      'xp_reward', t.xp_reward,
      'category', t.category,
      'completed_at', ut.completed_at,
      'progress', ut.progress,
      'max_progress', ut.max_progress
    )
  ) INTO v_completed_tasks
  FROM user_tasks ut
  JOIN tasks t ON ut.task_id = t.id
  WHERE ut.user_id = p_user_id
  ORDER BY ut.completed_at DESC;

  -- Mevcut görevler
  SELECT json_agg(
    json_build_object(
      'id', t.id,
      'title', t.title,
      'description', t.description,
      'type', t.type,
      'xp_reward', t.xp_reward,
      'category', t.category,
      'requirements', t.requirements,
      'completed_today', EXISTS (
        SELECT 1 FROM user_tasks ut 
        WHERE ut.user_id = p_user_id 
        AND ut.task_id = t.id 
        AND DATE(ut.completed_at) = CURRENT_DATE
      ),
      'completed_this_week', EXISTS (
        SELECT 1 FROM user_tasks ut 
        WHERE ut.user_id = p_user_id 
        AND ut.task_id = t.id 
        AND DATE_TRUNC('week', ut.completed_at) = DATE_TRUNC('week', CURRENT_DATE)
      ),
      'completed_this_month', EXISTS (
        SELECT 1 FROM user_tasks ut 
        WHERE ut.user_id = p_user_id 
        AND ut.task_id = t.id 
        AND DATE_TRUNC('month', ut.completed_at) = DATE_TRUNC('month', CURRENT_DATE)
      )
    )
  ) INTO v_available_tasks
  FROM tasks t
  WHERE t.active = true
  ORDER BY t.category, t.xp_reward DESC;

  -- Kazanılan rozetler
  SELECT json_agg(
    json_build_object(
      'id', b.id,
      'name', b.name,
      'description', b.description,
      'icon_url', b.icon_url,
      'category', b.category,
      'rarity', b.rarity,
      'awarded_at', ub.awarded_at
    )
  ) INTO v_badges
  FROM user_badges ub
  JOIN badges b ON ub.badge_id = b.id
  WHERE ub.user_id = p_user_id
  ORDER BY ub.awarded_at DESC;

  -- Sonucu birleştir
  v_result := json_build_object(
    'completed_tasks', COALESCE(v_completed_tasks, '[]'::json),
    'available_tasks', COALESCE(v_available_tasks, '[]'::json),
    'badges', COALESCE(v_badges, '[]'::json)
  );

  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Görev ilerlemesini güncelle (video analizi, giriş vb. için)
CREATE OR REPLACE FUNCTION update_task_progress(
  p_user_id UUID,
  p_action TEXT,
  p_count INTEGER DEFAULT 1
)
RETURNS JSON AS $$
DECLARE
  v_task tasks%ROWTYPE;
  v_completed_tasks INTEGER DEFAULT 0;
  v_result JSON;
BEGIN
  -- İlgili görevleri bul ve ilerlemeyi güncelle
  FOR v_task IN 
    SELECT * FROM tasks 
    WHERE active = true 
    AND requirements->>'action' = p_action
  LOOP
    -- Görev tipine göre kontrol
    IF v_task.type = 'once' THEN
      -- Tek seferlik görev: daha önce tamamlanmış mı?
      IF NOT EXISTS (
        SELECT 1 FROM user_tasks 
        WHERE user_id = p_user_id AND task_id = v_task.id
      ) THEN
        -- Gereksinimleri kontrol et
        IF p_count >= (v_task.requirements->>'count')::INTEGER THEN
          -- Görevi tamamla
          PERFORM complete_task(p_user_id, v_task.id, p_count);
          v_completed_tasks := v_completed_tasks + 1;
        END IF;
      END IF;
    ELSIF v_task.type = 'daily' THEN
      -- Günlük görev: bugün tamamlanmış mı?
      IF NOT EXISTS (
        SELECT 1 FROM user_tasks 
        WHERE user_id = p_user_id AND task_id = v_task.id
        AND DATE(completed_at) = CURRENT_DATE
      ) THEN
        -- Gereksinimleri kontrol et
        IF p_count >= (v_task.requirements->>'count')::INTEGER THEN
          -- Görevi tamamla
          PERFORM complete_task(p_user_id, v_task.id, p_count);
          v_completed_tasks := v_completed_tasks + 1;
        END IF;
      END IF;
    ELSIF v_task.type = 'weekly' THEN
      -- Haftalık görev: bu hafta tamamlanmış mı?
      IF NOT EXISTS (
        SELECT 1 FROM user_tasks 
        WHERE user_id = p_user_id AND task_id = v_task.id
        AND DATE_TRUNC('week', completed_at) = DATE_TRUNC('week', CURRENT_DATE)
      ) THEN
        -- Gereksinimleri kontrol et
        IF p_count >= (v_task.requirements->>'count')::INTEGER THEN
          -- Görevi tamamla
          PERFORM complete_task(p_user_id, v_task.id, p_count);
          v_completed_tasks := v_completed_tasks + 1;
        END IF;
      END IF;
    ELSIF v_task.type = 'monthly' THEN
      -- Aylık görev: bu ay tamamlanmış mı?
      IF NOT EXISTS (
        SELECT 1 FROM user_tasks 
        WHERE user_id = p_user_id AND task_id = v_task.id
        AND DATE_TRUNC('month', completed_at) = DATE_TRUNC('month', CURRENT_DATE)
      ) THEN
        -- Gereksinimleri kontrol et
        IF p_count >= (v_task.requirements->>'count')::INTEGER THEN
          -- Görevi tamamla
          PERFORM complete_task(p_user_id, v_task.id, p_count);
          v_completed_tasks := v_completed_tasks + 1;
        END IF;
      END IF;
    END IF;
  END LOOP;

  -- Sonucu döndür
  v_result := json_build_object(
    'action', p_action,
    'count', p_count,
    'tasks_completed', v_completed_tasks,
    'message', format('Updated progress for %s action. %s tasks completed.', p_action, v_completed_tasks)
  );

  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
