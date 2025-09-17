-- Sprint 3.2: Seviye (Level) Sistemi & Dinamik Görev Motoru
-- Obscuro Mobile App - Level System & Dynamic Task Recommendations

-- 1. level_progression tablosu (Seviye ilerleme detayları)
CREATE TABLE IF NOT EXISTS level_progression (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  current_level INTEGER NOT NULL DEFAULT 1,
  current_xp INTEGER NOT NULL DEFAULT 0,
  xp_to_next_level INTEGER NOT NULL DEFAULT 100,
  total_xp_earned INTEGER NOT NULL DEFAULT 0,
  level_up_count INTEGER NOT NULL DEFAULT 0,
  fastest_level_up_minutes INTEGER, -- En hızlı seviye atlama süresi
  last_level_up_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(user_id)
);

-- 2. level_milestones tablosu (Seviye başarıları)
CREATE TABLE IF NOT EXISTS level_milestones (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  level INTEGER NOT NULL,
  achieved_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  xp_required INTEGER NOT NULL,
  time_to_achieve_minutes INTEGER, -- Bu seviyeye ulaşma süresi
  special_reward TEXT, -- Özel ödül açıklaması
  metadata JSONB DEFAULT '{}',
  UNIQUE(user_id, level)
);

-- 3. recommended_tasks tablosu (Dinamik görev önerileri)
CREATE TABLE IF NOT EXISTS recommended_tasks (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  task_id UUID NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  recommendation_reason TEXT NOT NULL, -- Neden önerildi?
  priority INTEGER DEFAULT 1, -- 1-5 arası öncelik
  confidence_score DECIMAL(3,2) DEFAULT 0.5, -- 0.0-1.0 arası güven skoru
  algorithm_version TEXT DEFAULT 'v1.0', -- Hangi algoritma kullandı?
  is_accepted BOOLEAN DEFAULT false, -- Kullanıcı kabul etti mi?
  accepted_at TIMESTAMP WITH TIME ZONE,
  expires_at TIMESTAMP WITH TIME ZONE, -- Öneri ne zaman geçersiz olur?
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(user_id, task_id)
);

-- 4. task_recommendation_engine tablosu (Görev öneri motoru konfigürasyonu)
CREATE TABLE IF NOT EXISTS task_recommendation_engine (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  algorithm_name TEXT NOT NULL UNIQUE,
  version TEXT NOT NULL,
  description TEXT,
  parameters JSONB DEFAULT '{}', -- Algoritma parametreleri
  is_active BOOLEAN DEFAULT true,
  last_run_at TIMESTAMP WITH TIME ZONE,
  success_rate DECIMAL(5,2) DEFAULT 0.0, -- Başarı oranı (%)
  total_recommendations INTEGER DEFAULT 0,
  accepted_recommendations INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 5. user_behavior_patterns tablosu (Kullanıcı davranış kalıpları)
CREATE TABLE IF NOT EXISTS user_behavior_patterns (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  pattern_type TEXT NOT NULL, -- 'daily_activity', 'task_preference', 'time_pattern', 'streak_behavior'
  pattern_data JSONB NOT NULL, -- Kalıp verileri
  confidence_score DECIMAL(3,2) DEFAULT 0.5,
  last_updated TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(user_id, pattern_type)
);

-- İndeksler
CREATE INDEX IF NOT EXISTS idx_level_progression_user_id ON level_progression(user_id);
CREATE INDEX IF NOT EXISTS idx_level_progression_current_level ON level_progression(current_level);
CREATE INDEX IF NOT EXISTS idx_level_milestones_user_id ON level_milestones(user_id);
CREATE INDEX IF NOT EXISTS idx_level_milestones_level ON level_milestones(level);
CREATE INDEX IF NOT EXISTS idx_recommended_tasks_user_id ON recommended_tasks(user_id);
CREATE INDEX IF NOT EXISTS idx_recommended_tasks_priority ON recommended_tasks(priority);
CREATE INDEX IF NOT EXISTS idx_recommended_tasks_expires_at ON recommended_tasks(expires_at);
CREATE INDEX IF NOT EXISTS idx_task_recommendation_engine_algorithm ON task_recommendation_engine(algorithm_name);
CREATE INDEX IF NOT EXISTS idx_user_behavior_patterns_user_id ON user_behavior_patterns(user_id);
CREATE INDEX IF NOT EXISTS idx_user_behavior_patterns_type ON user_behavior_patterns(pattern_type);

-- RLS etkinleştir
ALTER TABLE level_progression ENABLE ROW LEVEL SECURITY;
ALTER TABLE level_milestones ENABLE ROW LEVEL SECURITY;
ALTER TABLE recommended_tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE task_recommendation_engine ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_behavior_patterns ENABLE ROW LEVEL SECURITY;

-- RLS Politikaları
-- Level progression: Kullanıcılar sadece kendi seviye bilgilerini görebilir
CREATE POLICY "Users can view own level progression" ON level_progression
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own level progression" ON level_progression
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own level progression" ON level_progression
  FOR UPDATE USING (auth.uid() = user_id);

-- Level milestones: Kullanıcılar sadece kendi başarılarını görebilir
CREATE POLICY "Users can view own level milestones" ON level_milestones
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own level milestones" ON level_milestones
  FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Recommended tasks: Kullanıcılar sadece kendi önerilerini görebilir
CREATE POLICY "Users can view own recommended tasks" ON recommended_tasks
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own recommended tasks" ON recommended_tasks
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own recommended tasks" ON recommended_tasks
  FOR UPDATE USING (auth.uid() = user_id);

-- Task recommendation engine: Herkes görebilir
CREATE POLICY "Anyone can view task recommendation engine" ON task_recommendation_engine
  FOR SELECT USING (true);

-- User behavior patterns: Kullanıcılar sadece kendi kalıplarını görebilir
CREATE POLICY "Users can view own behavior patterns" ON user_behavior_patterns
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own behavior patterns" ON user_behavior_patterns
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own behavior patterns" ON user_behavior_patterns
  FOR UPDATE USING (auth.uid() = user_id);

-- Görev öneri motoru konfigürasyonunu ekle
INSERT INTO task_recommendation_engine (algorithm_name, version, description, parameters, is_active) VALUES
('behavior_based', 'v1.0', 'Kullanıcı davranış kalıplarına göre görev önerisi', 
 '{"min_confidence": 0.3, "max_recommendations": 5, "expiry_hours": 24}', true),
('level_appropriate', 'v1.0', 'Seviyeye uygun görev önerisi', 
 '{"level_range": 2, "xp_difficulty": "balanced"}', true),
('activity_gap', 'v1.0', 'Aktivite boşluklarını dolduran görev önerisi', 
 '{"inactivity_threshold_hours": 48, "urgency_multiplier": 1.5}', true),
('streak_optimization', 'v1.0', 'Streak optimizasyonu için görev önerisi', 
 '{"streak_boost_threshold": 3, "maintenance_tasks": true}', true),
('social_engagement', 'v1.0', 'Sosyal etkileşimi artıran görev önerisi', 
 '{"referral_bonus": true, "community_tasks": true}', true)
ON CONFLICT (algorithm_name) DO NOTHING;

-- Fonksiyonlar

-- 1. Seviye hesaplama ve güncelleme
CREATE OR REPLACE FUNCTION calculate_and_update_level(p_user_id UUID)
RETURNS JSON AS $$
DECLARE
  v_user users%ROWTYPE;
  v_level_progression level_progression%ROWTYPE;
  v_new_level INTEGER;
  v_xp_to_next INTEGER;
  v_level_up BOOLEAN DEFAULT false;
  v_result JSON;
  v_level_info level_info%ROWTYPE;
BEGIN
  -- Kullanıcı bilgilerini al
  SELECT * INTO v_user FROM users WHERE id = p_user_id;
  IF NOT FOUND THEN
    RETURN json_build_object('success', false, 'message', 'User not found');
  END IF;
  
  -- Seviye ilerleme bilgilerini al veya oluştur
  SELECT * INTO v_level_progression FROM level_progression WHERE user_id = p_user_id;
  IF NOT FOUND THEN
    INSERT INTO level_progression (user_id, current_level, current_xp, xp_to_next_level, total_xp_earned)
    VALUES (p_user_id, 1, v_user.total_xp, 100, v_user.total_xp);
    
    v_level_progression.current_level := 1;
    v_level_progression.current_xp := v_user.total_xp;
    v_level_progression.xp_to_next_level := 100;
    v_level_progression.total_xp_earned := v_user.total_xp;
    v_level_progression.level_up_count := 0;
  END IF;
  
  -- Mevcut seviye için gerekli XP'yi al
  SELECT * INTO v_level_info FROM level_info WHERE level = v_level_progression.current_level;
  IF NOT FOUND THEN
    -- Varsayılan XP hesaplama (100 * level^1.5)
    v_xp_to_next := 100 * POWER(v_level_progression.current_level, 1.5)::INTEGER;
  ELSE
    v_xp_to_next := v_level_info.xp_required;
  END IF;
  
  -- Seviye atlama kontrolü
  WHILE v_user.total_xp >= v_xp_to_next LOOP
    v_level_progression.current_level := v_level_progression.current_level + 1;
    v_level_progression.level_up_count := v_level_progression.level_up_count + 1;
    v_level_up := true;
    
    -- Yeni seviye için gerekli XP'yi hesapla
    SELECT * INTO v_level_info FROM level_info WHERE level = v_level_progression.current_level;
    IF NOT FOUND THEN
      v_xp_to_next := 100 * POWER(v_level_progression.current_level, 1.5)::INTEGER;
    ELSE
      v_xp_to_next := v_level_info.xp_required;
    END IF;
    
    -- Seviye başarısını kaydet
    INSERT INTO level_milestones (
      user_id, level, xp_required, time_to_achieve_minutes, special_reward
    ) VALUES (
      p_user_id, 
      v_level_progression.current_level,
      v_xp_to_next,
      CASE 
        WHEN v_level_progression.last_level_up_at IS NOT NULL THEN
          EXTRACT(EPOCH FROM (NOW() - v_level_progression.last_level_up_at)) / 60
        ELSE NULL
      END,
      CASE 
        WHEN v_level_progression.current_level IN (5, 10, 25, 50, 100) THEN
          format('Seviye %s başarısı!', v_level_progression.current_level)
        ELSE NULL
      END
    ) ON CONFLICT (user_id, level) DO NOTHING;
    
    -- En hızlı seviye atlama süresini güncelle
    IF v_level_progression.last_level_up_at IS NOT NULL THEN
      v_level_progression.fastest_level_up_minutes := LEAST(
        COALESCE(v_level_progression.fastest_level_up_minutes, 999999),
        EXTRACT(EPOCH FROM (NOW() - v_level_progression.last_level_up_at)) / 60
      );
    END IF;
    
    v_level_progression.last_level_up_at := NOW();
  END LOOP;
  
  -- Seviye ilerlemesini güncelle
  UPDATE level_progression SET
    current_level = v_level_progression.current_level,
    current_xp = v_user.total_xp,
    xp_to_next_level = v_xp_to_next,
    total_xp_earned = v_user.total_xp,
    level_up_count = v_level_progression.level_up_count,
    fastest_level_up_minutes = v_level_progression.fastest_level_up_minutes,
    last_level_up_at = v_level_progression.last_level_up_at,
    updated_at = NOW()
  WHERE user_id = p_user_id;
  
  -- Kullanıcı seviyesini güncelle
  UPDATE users SET
    level = v_level_progression.current_level,
    updated_at = NOW()
  WHERE id = p_user_id;
  
  -- Event log oluştur
  IF v_level_up THEN
    PERFORM log_user_event(
      p_user_id, 'level_up',
      json_build_object(
        'old_level', v_level_progression.current_level - v_level_progression.level_up_count,
        'new_level', v_level_progression.current_level,
        'xp_gained', v_user.total_xp - v_level_progression.total_xp_earned
      ),
      'info', 'system'
    );
  END IF;
  
  -- Sonucu döndür
  v_result := json_build_object(
    'success', true,
    'level_up', v_level_up,
    'current_level', v_level_progression.current_level,
    'current_xp', v_user.total_xp,
    'xp_to_next_level', v_xp_to_next,
    'level_progress', CASE 
      WHEN v_xp_to_next > 0 THEN
        ROUND(((v_user.total_xp - (v_xp_to_next - 100))::DECIMAL / 100) * 100, 1)
      ELSE 100
    END,
    'total_levels_gained', v_level_progression.level_up_count,
    'fastest_level_up_minutes', v_level_progression.fastest_level_up_minutes
  );
  
  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 2. Kullanıcı davranış kalıplarını analiz et
CREATE OR REPLACE FUNCTION analyze_user_behavior_patterns(p_user_id UUID)
RETURNS JSON AS $$
DECLARE
  v_patterns JSON;
  v_daily_activity JSON;
  v_task_preferences JSON;
  v_time_patterns JSON;
  v_streak_behavior JSON;
  v_result JSON;
BEGIN
  -- Günlük aktivite kalıbı
  SELECT json_build_object(
    'most_active_hour', (
      SELECT EXTRACT(hour FROM created_at) as hour
      FROM event_logs 
      WHERE user_id = p_user_id 
      AND event_category = 'user_action'
      GROUP BY EXTRACT(hour FROM created_at)
      ORDER BY COUNT(*) DESC 
      LIMIT 1
    ),
    'most_active_day', (
      SELECT EXTRACT(dow FROM created_at) as day
      FROM event_logs 
      WHERE user_id = p_user_id 
      AND event_category = 'user_action'
      GROUP BY EXTRACT(dow FROM created_at)
      ORDER BY COUNT(*) DESC 
      LIMIT 1
    ),
    'avg_daily_events', (
      SELECT ROUND(AVG(daily_count), 1)
      FROM (
        SELECT COUNT(*) as daily_count
        FROM event_logs 
        WHERE user_id = p_user_id 
        AND event_category = 'user_action'
        GROUP BY DATE(created_at)
      ) daily_stats
    ),
    'activity_streak', (
      SELECT COUNT(*)
      FROM (
        SELECT DATE(created_at) as activity_date
        FROM event_logs 
        WHERE user_id = p_user_id 
        AND event_category = 'user_action'
        GROUP BY DATE(created_at)
        ORDER BY DATE(created_at) DESC
      ) consecutive_days
    )
  ) INTO v_daily_activity;
  
  -- Görev tercihleri
  SELECT json_build_object(
    'favorite_category', (
      SELECT t.category
      FROM user_tasks ut
      JOIN tasks t ON ut.task_id = t.id
      WHERE ut.user_id = p_user_id
      GROUP BY t.category
      ORDER BY COUNT(*) DESC
      LIMIT 1
    ),
    'completion_rate', (
      SELECT ROUND(
        (COUNT(CASE WHEN ut.completed_at IS NOT NULL THEN 1 END)::DECIMAL / COUNT(*)) * 100, 1
      )
      FROM user_tasks ut
      WHERE ut.user_id = p_user_id
    ),
    'avg_task_duration_minutes', (
      SELECT ROUND(AVG(task_duration), 1)
      FROM (
        SELECT EXTRACT(EPOCH FROM (ut.completed_at - ut.created_at)) / 60 as task_duration
        FROM user_tasks ut
        WHERE ut.user_id = p_user_id 
        AND ut.completed_at IS NOT NULL
        AND ut.created_at IS NOT NULL
      ) duration_stats
    )
  ) INTO v_task_preferences;
  
  -- Zaman kalıpları
  SELECT json_build_object(
    'peak_hours', (
      SELECT json_agg(hour_stats)
      FROM (
        SELECT 
          EXTRACT(hour FROM created_at) as hour,
          COUNT(*) as event_count
        FROM event_logs 
        WHERE user_id = p_user_id 
        AND event_category = 'user_action'
        GROUP BY EXTRACT(hour FROM created_at)
        HAVING COUNT(*) > (
          SELECT AVG(hour_avg.event_count)
          FROM (
            SELECT COUNT(*) as event_count
            FROM event_logs 
            WHERE user_id = p_user_id 
            AND event_category = 'user_action'
            GROUP BY EXTRACT(hour FROM created_at)
          ) hour_avg
        )
        ORDER BY event_count DESC
      ) hour_stats
    ),
    'session_duration_avg', (
      SELECT ROUND(AVG(session_duration), 1)
      FROM (
        SELECT EXTRACT(EPOCH FROM (last_activity - started_at)) / 60 as session_duration
        FROM user_sessions
        WHERE user_id = p_user_id
        AND ended_at IS NOT NULL
      ) session_stats
    )
  ) INTO v_time_patterns;
  
  -- Streak davranışı
  SELECT json_build_object(
    'current_streak', (
      SELECT current_streak FROM user_streak_tracking WHERE user_id = p_user_id
    ),
    'longest_streak', (
      SELECT longest_streak FROM user_streak_tracking WHERE user_id = p_user_id
    ),
    'streak_consistency', (
      SELECT ROUND(
        (current_streak::DECIMAL / GREATEST(longest_streak, 1)) * 100, 1
      )
      FROM user_streak_tracking 
      WHERE user_id = p_user_id
    ),
    'preferred_streak_tasks', (
      SELECT json_agg(task_type)
      FROM (
        SELECT t.type as task_type, COUNT(*) as completion_count
        FROM user_tasks ut
        JOIN tasks t ON ut.task_id = t.id
        WHERE ut.user_id = p_user_id
        AND ut.completed_at IS NOT NULL
        GROUP BY t.type
        ORDER BY completion_count DESC
        LIMIT 3
      ) streak_tasks
    )
  ) INTO v_streak_behavior;
  
  -- Kalıpları veritabanına kaydet
  INSERT INTO user_behavior_patterns (user_id, pattern_type, pattern_data, confidence_score)
  VALUES 
    (p_user_id, 'daily_activity', v_daily_activity, 0.8),
    (p_user_id, 'task_preference', v_task_preferences, 0.7),
    (p_user_id, 'time_pattern', v_time_patterns, 0.6),
    (p_user_id, 'streak_behavior', v_streak_behavior, 0.9)
  ON CONFLICT (user_id, pattern_type) DO UPDATE SET
    pattern_data = EXCLUDED.pattern_data,
    confidence_score = EXCLUDED.confidence_score,
    last_updated = NOW();
  
  -- Sonucu döndür
  v_result := json_build_object(
    'daily_activity', v_daily_activity,
    'task_preferences', v_task_preferences,
    'time_patterns', v_time_patterns,
    'streak_behavior', v_streak_behavior,
    'analysis_timestamp', NOW()
  );
  
  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 3. Dinamik görev önerisi oluştur
CREATE OR REPLACE FUNCTION generate_task_recommendations(p_user_id UUID, p_algorithm_name TEXT DEFAULT 'behavior_based')
RETURNS JSON AS $$
DECLARE
  v_algorithm task_recommendation_engine%ROWTYPE;
  v_user_level INTEGER;
  v_user_patterns JSON;
  v_recommendations JSON;
  v_result JSON;
  v_task tasks%ROWTYPE;
  v_priority INTEGER;
  v_confidence DECIMAL(3,2);
  v_reason TEXT;
BEGIN
  -- Algoritma bilgilerini al
  SELECT * INTO v_algorithm FROM task_recommendation_engine 
  WHERE algorithm_name = p_algorithm_name AND is_active = true;
  
  IF NOT FOUND THEN
    RETURN json_build_object('success', false, 'message', 'Algorithm not found or inactive');
  END IF;
  
  -- Kullanıcı seviyesini al
  SELECT level INTO v_user_level FROM users WHERE id = p_user_id;
  
  -- Kullanıcı davranış kalıplarını analiz et
  SELECT analyze_user_behavior_patterns(p_user_id) INTO v_user_patterns;
  
  -- Mevcut önerileri temizle (süresi dolmuş olanlar)
  DELETE FROM recommended_tasks 
  WHERE user_id = p_user_id 
  AND expires_at < NOW();
  
  -- Algoritmaya göre öneriler oluştur
  CASE p_algorithm_name
    WHEN 'behavior_based' THEN
      -- Davranış bazlı öneriler
      FOR v_task IN 
        SELECT * FROM tasks 
        WHERE active = true 
        AND category = (v_user_patterns->'task_preferences'->>'favorite_category')
        AND id NOT IN (
          SELECT task_id FROM user_tasks WHERE user_id = p_user_id
        )
        ORDER BY xp_reward DESC
        LIMIT 3
      LOOP
        v_priority := 1;
        v_confidence := 0.8;
        v_reason := 'Favori kategorinizde yeni görevler bulundu';
        
        INSERT INTO recommended_tasks (
          user_id, task_id, recommendation_reason, priority, 
          confidence_score, algorithm_version, expires_at
        ) VALUES (
          p_user_id, v_task.id, v_reason, v_priority,
          v_confidence, v_algorithm.version, NOW() + INTERVAL '24 hours'
        );
      END LOOP;
      
    WHEN 'level_appropriate' THEN
      -- Seviyeye uygun öneriler
      FOR v_task IN 
        SELECT * FROM tasks 
        WHERE active = true 
        AND xp_reward BETWEEN (v_user_level * 5) AND (v_user_level * 20)
        AND id NOT IN (
          SELECT task_id FROM user_tasks WHERE user_id = p_user_id
        )
        ORDER BY xp_reward ASC
        LIMIT 3
      LOOP
        v_priority := 2;
        v_confidence := 0.7;
        v_reason := format('Seviye %s için uygun görev', v_user_level);
        
        INSERT INTO recommended_tasks (
          user_id, task_id, recommendation_reason, priority, 
          confidence_score, algorithm_version, expires_at
        ) VALUES (
          p_user_id, v_task.id, v_reason, v_priority,
          v_confidence, v_algorithm.version, NOW() + INTERVAL '24 hours'
        );
      END LOOP;
      
    WHEN 'activity_gap' THEN
      -- Aktivite boşluklarını dolduran öneriler
      IF (v_user_patterns->'daily_activity'->>'activity_streak')::INTEGER < 3 THEN
        FOR v_task IN 
          SELECT * FROM tasks 
          WHERE active = true 
          AND type = 'daily'
          AND id NOT IN (
            SELECT task_id FROM user_tasks 
            WHERE user_id = p_user_id 
            AND DATE(completed_at) = CURRENT_DATE
          )
          ORDER BY xp_reward DESC
          LIMIT 2
        LOOP
          v_priority := 5; -- Yüksek öncelik
          v_confidence := 0.9;
          v_reason := 'Aktivite serinizi korumak için günlük görev';
          
          INSERT INTO recommended_tasks (
            user_id, task_id, recommendation_reason, priority, 
            confidence_score, algorithm_version, expires_at
          ) VALUES (
            p_user_id, v_task.id, v_reason, v_priority,
            v_confidence, v_algorithm.version, NOW() + INTERVAL '12 hours'
          );
        END LOOP;
      END IF;
      
    WHEN 'streak_optimization' THEN
      -- Streak optimizasyonu için öneriler
      IF (v_user_patterns->'streak_behavior'->>'current_streak')::INTEGER >= 3 THEN
        FOR v_task IN 
          SELECT * FROM tasks 
          WHERE active = true 
          AND type = 'daily'
          AND category = 'streak'
          AND id NOT IN (
            SELECT task_id FROM user_tasks 
            WHERE user_id = p_user_id 
            AND DATE(completed_at) = CURRENT_DATE
          )
          ORDER BY xp_reward DESC
          LIMIT 2
        LOOP
          v_priority := 4;
          v_confidence := 0.85;
          v_reason := 'Streak serinizi korumak için özel görev';
          
          INSERT INTO recommended_tasks (
            user_id, task_id, recommendation_reason, priority, 
            confidence_score, algorithm_version, expires_at
          ) VALUES (
            p_user_id, v_task.id, v_reason, v_priority,
            v_confidence, v_algorithm.version, NOW() + INTERVAL '18 hours'
          );
        END LOOP;
      END IF;
      
    WHEN 'social_engagement' THEN
      -- Sosyal etkileşim için öneriler
      FOR v_task IN 
        SELECT * FROM tasks 
        WHERE active = true 
        AND category = 'social'
        AND id NOT IN (
          SELECT task_id FROM user_tasks WHERE user_id = p_user_id
        )
        ORDER BY xp_reward DESC
        LIMIT 2
      LOOP
        v_priority := 3;
        v_confidence := 0.75;
        v_reason := 'Topluluk etkileşimini artırmak için sosyal görev';
        
        INSERT INTO recommended_tasks (
          user_id, task_id, recommendation_reason, priority, 
          confidence_score, algorithm_version, expires_at
        ) VALUES (
          p_user_id, v_task.id, v_reason, v_priority,
          v_confidence, v_algorithm.version, NOW() + INTERVAL '24 hours'
        );
      END LOOP;
  END CASE;
  
  -- Oluşturulan önerileri al
  SELECT json_agg(
    json_build_object(
      'id', rt.id,
      'task', json_build_object(
        'id', t.id,
        'title', t.title,
        'description', t.description,
        'type', t.type,
        'category', t.category,
        'xp_reward', t.xp_reward
      ),
      'recommendation_reason', rt.recommendation_reason,
      'priority', rt.priority,
      'confidence_score', rt.confidence_score,
      'expires_at', rt.expires_at,
      'is_accepted', rt.is_accepted
    )
  ) INTO v_recommendations
  FROM recommended_tasks rt
  JOIN tasks t ON rt.task_id = t.id
  WHERE rt.user_id = p_user_id
  AND rt.expires_at > NOW()
  ORDER BY rt.priority DESC, rt.confidence_score DESC;
  
  -- Algoritma istatistiklerini güncelle
  UPDATE task_recommendation_engine SET
    last_run_at = NOW(),
    total_recommendations = total_recommendations + COALESCE(json_array_length(v_recommendations), 0),
    updated_at = NOW()
  WHERE algorithm_name = p_algorithm_name;
  
  -- Sonucu döndür
  v_result := json_build_object(
    'success', true,
    'algorithm', p_algorithm_name,
    'recommendations', COALESCE(v_recommendations, '[]'::json),
    'total_recommendations', COALESCE(json_array_length(v_recommendations), 0),
    'user_patterns', v_user_patterns
  );
  
  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 4. Görev önerisini kabul et
CREATE OR REPLACE FUNCTION accept_task_recommendation(p_user_id UUID, p_recommendation_id UUID)
RETURNS JSON AS $$
DECLARE
  v_recommendation recommended_tasks%ROWTYPE;
  v_result JSON;
BEGIN
  -- Öneriyi al
  SELECT * INTO v_recommendation FROM recommended_tasks 
  WHERE id = p_recommendation_id AND user_id = p_user_id;
  
  IF NOT FOUND THEN
    RETURN json_build_object('success', false, 'message', 'Recommendation not found');
  END IF;
  
  IF v_recommendation.is_accepted THEN
    RETURN json_build_object('success', false, 'message', 'Recommendation already accepted');
  END IF;
  
  IF v_recommendation.expires_at < NOW() THEN
    RETURN json_build_object('success', false, 'message', 'Recommendation has expired');
  END IF;
  
  -- Öneriyi kabul et
  UPDATE recommended_tasks SET
    is_accepted = true,
    accepted_at = NOW()
  WHERE id = p_recommendation_id;
  
  -- Event log oluştur
  PERFORM log_user_event(
    p_user_id, 'task_recommendation_accepted',
    json_build_object(
      'recommendation_id', p_recommendation_id,
      'task_id', v_recommendation.task_id,
      'algorithm', v_recommendation.algorithm_version
    ),
    'info', 'system'
  );
  
  -- Algoritma başarı oranını güncelle
  UPDATE task_recommendation_engine SET
    accepted_recommendations = accepted_recommendations + 1,
    success_rate = CASE 
      WHEN total_recommendations > 0 THEN
        ROUND((accepted_recommendations + 1)::DECIMAL / total_recommendations * 100, 2)
      ELSE 100
    END,
    updated_at = NOW()
  WHERE algorithm_name = (
    SELECT DISTINCT algorithm_name 
    FROM task_recommendation_engine 
    WHERE algorithm_name LIKE '%' || v_recommendation.algorithm_version || '%'
    LIMIT 1
  );
  
  -- Sonucu döndür
  v_result := json_build_object(
    'success', true,
    'message', 'Task recommendation accepted successfully',
    'task_id', v_recommendation.task_id,
    'recommendation_id', p_recommendation_id
  );
  
  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 5. Kullanıcı seviye özeti
CREATE OR REPLACE FUNCTION get_user_level_summary(p_user_id UUID)
RETURNS JSON AS $$
DECLARE
  v_level_progression level_progression%ROWTYPE;
  v_milestones JSON;
  v_recommendations JSON;
  v_result JSON;
BEGIN
  -- Seviye ilerleme bilgilerini al
  SELECT * INTO v_level_progression FROM level_progression WHERE user_id = p_user_id;
  
  -- Seviye başarılarını al
  SELECT json_agg(
    json_build_object(
      'level', lm.level,
      'achieved_at', lm.achieved_at,
      'xp_required', lm.xp_required,
      'time_to_achieve_minutes', lm.time_to_achieve_minutes,
      'special_reward', lm.special_reward
    )
  ) INTO v_milestones
  FROM level_milestones lm
  WHERE lm.user_id = p_user_id
  ORDER BY lm.level DESC;
  
  -- Aktif görev önerilerini al
  SELECT json_agg(
    json_build_object(
      'id', rt.id,
      'task_title', t.title,
      'priority', rt.priority,
      'confidence_score', rt.confidence_score,
      'expires_at', rt.expires_at
    )
  ) INTO v_recommendations
  FROM recommended_tasks rt
  JOIN tasks t ON rt.task_id = t.id
  WHERE rt.user_id = p_user_id
  AND rt.expires_at > NOW()
  AND rt.is_accepted = false
  ORDER BY rt.priority DESC, rt.confidence_score DESC;
  
  -- Sonucu döndür
  v_result := json_build_object(
    'level_progression', CASE 
      WHEN v_level_progression IS NOT NULL THEN
        json_build_object(
          'current_level', v_level_progression.current_level,
          'current_xp', v_level_progression.current_xp,
          'xp_to_next_level', v_level_progression.xp_to_next_level,
          'level_progress', CASE 
            WHEN v_level_progression.xp_to_next_level > 0 THEN
              ROUND(((v_level_progression.current_xp - (v_level_progression.xp_to_next_level - 100))::DECIMAL / 100) * 100, 1)
            ELSE 100
          END,
          'total_levels_gained', v_level_progression.level_up_count,
          'fastest_level_up_minutes', v_level_progression.fastest_level_up_minutes
        )
      ELSE json_build_object('current_level', 1, 'current_xp', 0, 'xp_to_next_level', 100)
    END,
    'milestones', COALESCE(v_milestones, '[]'::json),
    'active_recommendations', COALESCE(v_recommendations, '[]'::json),
    'next_level_estimate', CASE 
      WHEN v_level_progression IS NOT NULL AND v_level_progression.xp_to_next_level > 0 THEN
        json_build_object(
          'xp_needed', v_level_progression.xp_to_next_level - v_level_progression.current_xp,
          'estimated_tasks', CEIL((v_level_progression.xp_to_next_level - v_level_progression.current_xp)::DECIMAL / 25)
        )
      ELSE json_build_object('xp_needed', 100, 'estimated_tasks', 4)
    END
  );
  
  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
