-- Sprint 3.1: Gerçek Zamanlı Event Tracking Sistemi
-- Obscuro Mobile App - Real-time Event Tracking & Analytics

-- 1. event_logs tablosu (Kullanıcı aktivite takibi)
CREATE TABLE IF NOT EXISTS event_logs (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  event_type TEXT NOT NULL, -- 'login', 'video_analysis', 'task_completed', 'badge_earned', 'level_up', 'streak_milestone'
  event_category TEXT NOT NULL, -- 'user_action', 'system_event', 'achievement', 'error'
  metadata JSONB DEFAULT '{}', -- Detaylı event bilgileri
  severity TEXT DEFAULT 'info' CHECK (severity IN ('debug', 'info', 'warning', 'error', 'critical')),
  source TEXT DEFAULT 'mobile_app', -- 'mobile_app', 'admin_panel', 'system', 'webhook'
  ip_address INET,
  user_agent TEXT,
  session_id TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 2. event_types tablosu (Event türleri ve kategorileri)
CREATE TABLE IF NOT EXISTS event_types (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  event_type TEXT NOT NULL UNIQUE,
  category TEXT NOT NULL,
  description TEXT,
  is_tracked BOOLEAN DEFAULT true, -- Bu event türü takip edilsin mi?
  retention_days INTEGER DEFAULT 90, -- Kaç gün saklansın?
  alert_threshold INTEGER DEFAULT 0, -- Bu sayıyı aşarsa admin'e bildir
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 3. user_sessions tablosu (Kullanıcı oturum takibi)
CREATE TABLE IF NOT EXISTS user_sessions (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  session_id TEXT NOT NULL UNIQUE,
  device_info JSONB, -- Cihaz bilgileri
  location_info JSONB, -- Konum bilgileri (opsiyonel)
  started_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  last_activity TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  ended_at TIMESTAMP WITH TIME ZONE,
  is_active BOOLEAN DEFAULT true,
  metadata JSONB DEFAULT '{}'
);

-- 4. event_analytics tablosu (Event analitik özeti)
CREATE TABLE IF NOT EXISTS event_analytics (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  event_type TEXT NOT NULL,
  event_count INTEGER DEFAULT 0,
  first_occurrence TIMESTAMP WITH TIME ZONE,
  last_occurrence TIMESTAMP WITH TIME ZONE,
  total_value INTEGER DEFAULT 0, -- XP, süre, sayı gibi değerler
  daily_average DECIMAL(10,2) DEFAULT 0,
  weekly_average DECIMAL(10,2) DEFAULT 0,
  monthly_average DECIMAL(10,2) DEFAULT 0,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(user_id, event_type)
);

-- İndeksler
CREATE INDEX IF NOT EXISTS idx_event_logs_user_id ON event_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_event_logs_event_type ON event_logs(event_type);
CREATE INDEX IF NOT EXISTS idx_event_logs_created_at ON event_logs(created_at);
CREATE INDEX IF NOT EXISTS idx_event_logs_category ON event_logs(event_category);
CREATE INDEX IF NOT EXISTS idx_event_logs_session_id ON event_logs(session_id);
CREATE INDEX IF NOT EXISTS idx_user_sessions_user_id ON user_sessions(user_id);
CREATE INDEX IF NOT EXISTS idx_user_sessions_session_id ON user_sessions(session_id);
CREATE INDEX IF NOT EXISTS idx_event_analytics_user_id ON event_analytics(user_id);
CREATE INDEX IF NOT EXISTS idx_event_analytics_event_type ON event_analytics(event_type);

-- RLS etkinleştir
ALTER TABLE event_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE event_types ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE event_analytics ENABLE ROW LEVEL SECURITY;

-- RLS Politikaları
-- Event logs: Kullanıcılar sadece kendi event'lerini görebilir
CREATE POLICY "Users can view own event logs" ON event_logs
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own event logs" ON event_logs
  FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Event types: Herkes görebilir
CREATE POLICY "Anyone can view event types" ON event_types
  FOR SELECT USING (true);

-- User sessions: Kullanıcılar sadece kendi oturumlarını görebilir
CREATE POLICY "Users can view own sessions" ON user_sessions
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own sessions" ON user_sessions
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own sessions" ON user_sessions
  FOR UPDATE USING (auth.uid() = user_id);

-- Event analytics: Kullanıcılar sadece kendi analitiklerini görebilir
CREATE POLICY "Users can view own event analytics" ON event_analytics
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own event analytics" ON event_analytics
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own event analytics" ON event_analytics
  FOR UPDATE USING (auth.uid() = user_id);

-- Event türlerini ekle
INSERT INTO event_types (event_type, category, description, is_tracked, retention_days, alert_threshold) VALUES
-- User Actions
('user_login', 'user_action', 'Kullanıcı giriş yaptı', true, 365, 0),
('user_logout', 'user_action', 'Kullanıcı çıkış yaptı', true, 365, 0),
('user_register', 'user_action', 'Yeni kullanıcı kaydı', true, 365, 0),
('profile_update', 'user_action', 'Profil güncellendi', true, 365, 0),

-- Video Analysis
('video_upload', 'user_action', 'Video yüklendi', true, 365, 0),
('video_analysis_start', 'user_action', 'Video analizi başladı', true, 365, 0),
('video_analysis_complete', 'user_action', 'Video analizi tamamlandı', true, 365, 0),
('video_analysis_error', 'error', 'Video analizi hatası', true, 90, 10),

-- Task System
('task_view', 'user_action', 'Görev görüntülendi', true, 90, 0),
('task_start', 'user_action', 'Görev başlatıldı', true, 365, 0),
('task_complete', 'user_action', 'Görev tamamlandı', true, 365, 0),
('task_abandon', 'user_action', 'Görev terk edildi', true, 90, 0),

-- Badge System
('badge_earned', 'achievement', 'Rozet kazanıldı', true, 365, 0),
('badge_progress', 'user_action', 'Rozet ilerlemesi', true, 90, 0),

-- XP & Level System
('xp_earned', 'achievement', 'XP kazanıldı', true, 365, 0),
('level_up', 'achievement', 'Seviye atlandı', true, 365, 0),
('streak_milestone', 'achievement', 'Streak başarısı', true, 365, 0),

-- System Events
('system_error', 'error', 'Sistem hatası', true, 30, 5),
('performance_warning', 'warning', 'Performans uyarısı', true, 30, 20),
('security_alert', 'error', 'Güvenlik uyarısı', true, 365, 1),

-- Webhook Events
('webhook_sent', 'system_event', 'Webhook gönderildi', true, 90, 0),
('webhook_success', 'system_event', 'Webhook başarılı', true, 90, 0),
('webhook_error', 'error', 'Webhook hatası', true, 30, 10),

-- Admin Actions
('admin_action', 'system_event', 'Admin işlemi', true, 365, 0),
('user_ban', 'system_event', 'Kullanıcı banlandı', true, 365, 0),
('user_unban', 'system_event', 'Kullanıcı banı kaldırıldı', true, 365, 0)
ON CONFLICT (event_type) DO NOTHING;

-- Fonksiyonlar

-- 1. Event log oluştur
CREATE OR REPLACE FUNCTION log_user_event(
  p_user_id UUID,
  p_event_type TEXT,
  p_metadata JSONB DEFAULT '{}',
  p_severity TEXT DEFAULT 'info',
  p_source TEXT DEFAULT 'mobile_app',
  p_session_id TEXT DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
  v_event_type_info event_types%ROWTYPE;
  v_session_id TEXT;
  v_result JSON;
BEGIN
  -- Event türü bilgilerini al
  SELECT * INTO v_event_type_info FROM event_types WHERE event_type = p_event_type;
  IF NOT FOUND THEN
    RETURN json_build_object(
      'success', false,
      'message', 'Event type not found',
      'event_type', p_event_type
    );
  END IF;
  
  -- Event türü takip edilmiyor mu?
  IF NOT v_event_type_info.is_tracked THEN
    RETURN json_build_object(
      'success', true,
      'message', 'Event type not tracked',
      'event_type', p_event_type
    );
  END IF;
  
  -- Session ID'yi belirle
  IF p_session_id IS NULL THEN
    -- Aktif session var mı?
    SELECT session_id INTO v_session_id
    FROM user_sessions
    WHERE user_id = p_user_id AND is_active = true
    ORDER BY last_activity DESC
    LIMIT 1;
    
    -- Yoksa yeni session oluştur
    IF v_session_id IS NULL THEN
      v_session_id := gen_random_uuid()::TEXT;
      INSERT INTO user_sessions (user_id, session_id, device_info)
      VALUES (p_user_id, v_session_id, p_metadata->'device_info');
    END IF;
  ELSE
    v_session_id := p_session_id;
  END IF;
  
  -- Event log oluştur
  INSERT INTO event_logs (
    user_id, event_type, event_category, metadata, 
    severity, source, session_id
  ) VALUES (
    p_user_id, p_event_type, v_event_type_info.category, p_metadata,
    p_severity, p_source, v_session_id
  );
  
  -- Session'ı güncelle
  UPDATE user_sessions SET
    last_activity = NOW()
  WHERE session_id = v_session_id;
  
  -- Event analytics'i güncelle
  INSERT INTO event_analytics (
    user_id, event_type, event_count, first_occurrence, 
    last_occurrence, total_value, updated_at
  ) VALUES (
    p_user_id, p_event_type, 1, NOW(), NOW(),
    COALESCE((p_metadata->>'value')::INTEGER, 0), NOW()
  )
  ON CONFLICT (user_id, event_type) DO UPDATE SET
    event_count = event_analytics.event_count + 1,
    last_occurrence = NOW(),
    total_value = event_analytics.total_value + COALESCE((p_metadata->>'value')::INTEGER, 0),
    updated_at = NOW();
  
  -- Alert threshold kontrolü
  IF v_event_type_info.alert_threshold > 0 THEN
    -- Son 1 saatte bu event'ten kaç tane var?
    IF (
      SELECT COUNT(*) FROM event_logs 
      WHERE user_id = p_user_id 
      AND event_type = p_event_type 
      AND created_at >= NOW() - INTERVAL '1 hour'
    ) >= v_event_type_info.alert_threshold THEN
      -- Admin'e bildir (basit log)
      INSERT INTO event_logs (
        user_id, event_type, event_category, metadata, 
        severity, source, session_id
      ) VALUES (
        p_user_id, 'security_alert', 'error',
        json_build_object(
          'original_event', p_event_type,
          'threshold', v_event_type_info.alert_threshold,
          'message', 'Event threshold exceeded'
        ),
        'warning', 'system', v_session_id
      );
    END IF;
  END IF;
  
  -- Sonucu döndür
  v_result := json_build_object(
    'success', true,
    'message', 'Event logged successfully',
    'event_id', (SELECT id FROM event_logs WHERE user_id = p_user_id AND event_type = p_event_type ORDER BY created_at DESC LIMIT 1),
    'session_id', v_session_id,
    'event_type', p_event_type,
    'category', v_event_type_info.category
  );
  
  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 2. Kullanıcı event geçmişini al
CREATE OR REPLACE FUNCTION get_user_event_history(
  p_user_id UUID,
  p_event_types TEXT[] DEFAULT NULL,
  p_start_date TIMESTAMP WITH TIME ZONE DEFAULT NULL,
  p_end_date TIMESTAMP WITH TIME ZONE DEFAULT NULL,
  p_limit INTEGER DEFAULT 100
)
RETURNS JSON AS $$
DECLARE
  v_events JSON;
  v_total_count INTEGER;
  v_filtered_count INTEGER;
BEGIN
  -- Tarih filtrelerini belirle
  IF p_start_date IS NULL THEN
    p_start_date := NOW() - INTERVAL '30 days';
  END IF;
  
  IF p_end_date IS NULL THEN
    p_end_date := NOW();
  END IF;
  
  -- Event'leri al
  SELECT json_agg(
    json_build_object(
      'id', el.id,
      'event_type', el.event_type,
      'event_category', el.event_category,
      'metadata', el.metadata,
      'severity', el.severity,
      'source', el.source,
      'session_id', el.session_id,
      'created_at', el.created_at
    )
  ) INTO v_events
  FROM event_logs el
  WHERE el.user_id = p_user_id
  AND el.created_at BETWEEN p_start_date AND p_end_date
  AND (
    p_event_types IS NULL 
    OR el.event_type = ANY(p_event_types)
  )
  ORDER BY el.created_at DESC
  LIMIT p_limit;
  
  -- Toplam sayıları al
  SELECT COUNT(*) INTO v_total_count
  FROM event_logs 
  WHERE user_id = p_user_id;
  
  SELECT COUNT(*) INTO v_filtered_count
  FROM event_logs el
  WHERE el.user_id = p_user_id
  AND el.created_at BETWEEN p_start_date AND p_end_date
  AND (
    p_event_types IS NULL 
    OR el.event_type = ANY(p_event_types)
  );
  
  RETURN json_build_object(
    'events', COALESCE(v_events, '[]'::json),
    'pagination', json_build_object(
      'total_events', v_total_count,
      'filtered_events', v_filtered_count,
      'limit', p_limit,
      'start_date', p_start_date,
      'end_date', p_end_date
    )
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 3. Event analitiklerini al
CREATE OR REPLACE FUNCTION get_user_event_analytics(
  p_user_id UUID,
  p_event_types TEXT[] DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
  v_analytics JSON;
  v_summary JSON;
BEGIN
  -- Event analitiklerini al
  SELECT json_agg(
    json_build_object(
      'event_type', ea.event_type,
      'event_count', ea.event_count,
      'first_occurrence', ea.first_occurrence,
      'last_occurrence', ea.last_occurrence,
      'total_value', ea.total_value,
      'daily_average', ea.daily_average,
      'weekly_average', ea.weekly_average,
      'monthly_average', ea.monthly_average
    )
  ) INTO v_analytics
  FROM event_analytics ea
  WHERE ea.user_id = p_user_id
  AND (
    p_event_types IS NULL 
    OR ea.event_type = ANY(p_event_types)
  )
  ORDER BY ea.event_count DESC;
  
  -- Özet istatistikler
  SELECT json_build_object(
    'total_events', COALESCE(SUM(ea.event_count), 0),
    'unique_event_types', COUNT(DISTINCT ea.event_type),
    'most_frequent_event', (
      SELECT event_type FROM event_analytics 
      WHERE user_id = p_user_id 
      ORDER BY event_count DESC 
      LIMIT 1
    ),
    'total_value', COALESCE(SUM(ea.total_value), 0),
    'last_activity', (
      SELECT MAX(last_occurrence) FROM event_analytics 
      WHERE user_id = p_user_id
    )
  ) INTO v_summary
  FROM event_analytics ea
  WHERE ea.user_id = p_user_id
  AND (
    p_event_types IS NULL 
    OR ea.event_type = ANY(p_event_types)
  );
  
  RETURN json_build_object(
    'analytics', COALESCE(v_analytics, '[]'::json),
    'summary', COALESCE(v_summary, '{}'::json)
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 4. Session bilgilerini al
CREATE OR REPLACE FUNCTION get_user_sessions(
  p_user_id UUID,
  p_active_only BOOLEAN DEFAULT true
)
RETURNS JSON AS $$
DECLARE
  v_sessions JSON;
BEGIN
  SELECT json_agg(
    json_build_object(
      'session_id', us.session_id,
      'device_info', us.device_info,
      'location_info', us.location_info,
      'started_at', us.started_at,
      'last_activity', us.last_activity,
      'ended_at', us.ended_at,
      'is_active', us.is_active,
      'duration_minutes', CASE 
        WHEN us.ended_at IS NOT NULL THEN
          EXTRACT(EPOCH FROM (us.ended_at - us.started_at)) / 60
        ELSE
          EXTRACT(EPOCH FROM (NOW() - us.started_at)) / 60
      END,
      'event_count', (
        SELECT COUNT(*) FROM event_logs 
        WHERE session_id = us.session_id
      )
    )
  ) INTO v_sessions
  FROM user_sessions us
  WHERE us.user_id = p_user_id
  AND (
    NOT p_active_only 
    OR us.is_active = true
  )
  ORDER BY us.started_at DESC;
  
  RETURN json_build_object(
    'sessions', COALESCE(v_sessions, '[]'::json),
    'total_sessions', (
      SELECT COUNT(*) FROM user_sessions 
      WHERE user_id = p_user_id
    ),
    'active_sessions', (
      SELECT COUNT(*) FROM user_sessions 
      WHERE user_id = p_user_id AND is_active = true
    )
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 5. Admin: Tüm event loglarını al
CREATE OR REPLACE FUNCTION get_all_event_logs(
  p_filters JSONB DEFAULT '{}',
  p_limit INTEGER DEFAULT 1000
)
RETURNS JSON AS $$
DECLARE
  v_events JSON;
  v_total_count INTEGER;
  v_filters TEXT;
BEGIN
  -- Filtreleri oluştur
  v_filters := '1=1';
  
  IF p_filters ? 'user_id' THEN
    v_filters := v_filters || ' AND user_id = ''' || (p_filters->>'user_id') || '''';
  END IF;
  
  IF p_filters ? 'event_type' THEN
    v_filters := v_filters || ' AND event_type = ''' || (p_filters->>'event_type') || '''';
  END IF;
  
  IF p_filters ? 'event_category' THEN
    v_filters := v_filters || ' AND event_category = ''' || (p_filters->>'event_category') || '''';
  END IF;
  
  IF p_filters ? 'severity' THEN
    v_filters := v_filters || ' AND severity = ''' || (p_filters->>'severity') || '''';
  END IF;
  
  IF p_filters ? 'start_date' THEN
    v_filters := v_filters || ' AND created_at >= ''' || (p_filters->>'start_date') || '''';
  END IF;
  
  IF p_filters ? 'end_date' THEN
    v_filters := v_filters || ' AND created_at <= ''' || (p_filters->>'end_date') || '''';
  END IF;
  
  -- Event'leri al
  EXECUTE 'SELECT json_agg(
    json_build_object(
      ''id'', el.id,
      ''user_id'', el.user_id,
      ''username'', u.username,
      ''event_type'', el.event_type,
      ''event_category'', el.event_category,
      ''metadata'', el.metadata,
      ''severity'', el.severity,
      ''source'', el.source,
      ''session_id'', el.session_id,
      ''ip_address'', el.ip_address,
      ''created_at'', el.created_at
    )
  ) FROM event_logs el
  LEFT JOIN users u ON el.user_id = u.id
  WHERE ' || v_filters || '
  ORDER BY el.created_at DESC
  LIMIT ' || p_limit INTO v_events;
  
  -- Toplam sayı
  EXECUTE 'SELECT COUNT(*) FROM event_logs WHERE ' || v_filters INTO v_total_count;
  
  RETURN json_build_object(
    'events', COALESCE(v_events, '[]'::json),
    'total_count', v_total_count,
    'filters_applied', p_filters
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 6. Event retention cleanup (otomatik temizlik)
CREATE OR REPLACE FUNCTION cleanup_old_events()
RETURNS JSON AS $$
DECLARE
  v_deleted_count INTEGER DEFAULT 0;
  v_event_type event_types%ROWTYPE;
BEGIN
  -- Her event türü için retention policy'yi uygula
  FOR v_event_type IN SELECT * FROM event_types WHERE retention_days > 0 LOOP
    DELETE FROM event_logs 
    WHERE event_type = v_event_type.event_type
    AND created_at < NOW() - INTERVAL '1 day' * v_event_type.retention_days;
    
    GET DIAGNOSTICS v_deleted_count = ROW_COUNT;
    
    -- Cleanup log'u
    INSERT INTO event_logs (
      user_id, event_type, event_category, metadata, 
      severity, source
    ) VALUES (
      '00000000-0000-0000-0000-000000000000'::UUID, -- System user
      'system_cleanup', 'system_event',
      json_build_object(
        'event_type', v_event_type.event_type,
        'retention_days', v_event_type.retention_days,
        'deleted_count', v_deleted_count
      ),
      'info', 'system'
    );
  END LOOP;
  
  RETURN json_build_object(
    'success', true,
    'message', 'Event cleanup completed',
    'deleted_count', v_deleted_count
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
