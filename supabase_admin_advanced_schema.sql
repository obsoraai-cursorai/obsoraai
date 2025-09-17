-- Sprint 3.4: Admin Dashboard - Gelişmiş Filtreleme & İzleme
-- Obscuro Mobile App - Advanced Admin Dashboard & Analytics

-- 1. admin_dashboard_widgets tablosu (Dashboard widget konfigürasyonu)
CREATE TABLE IF NOT EXISTS admin_dashboard_widgets (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,
  description TEXT,
  widget_type TEXT NOT NULL, -- 'chart', 'metric', 'table', 'list', 'gauge'
  data_source TEXT NOT NULL, -- Hangi fonksiyondan veri alınacak
  parameters JSONB DEFAULT '{}', -- Widget parametreleri
  position_x INTEGER DEFAULT 0,
  position_y INTEGER DEFAULT 0,
  width INTEGER DEFAULT 300,
  height INTEGER DEFAULT 200,
  refresh_interval_seconds INTEGER DEFAULT 300, -- Kaç saniyede bir yenilensin
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 2. admin_dashboard_layouts tablosu (Dashboard layout'ları)
CREATE TABLE IF NOT EXISTS admin_dashboard_layouts (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,
  description TEXT,
  layout_config JSONB NOT NULL, -- Widget pozisyonları ve boyutları
  is_default BOOLEAN DEFAULT false,
  created_by UUID REFERENCES users(id),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 3. admin_alert_rules tablosu (Admin uyarı kuralları)
CREATE TABLE IF NOT EXISTS admin_alert_rules (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT,
  alert_type TEXT NOT NULL, -- 'metric_threshold', 'trend_change', 'anomaly_detection'
  conditions JSONB NOT NULL, -- Uyarı koşulları
  severity TEXT DEFAULT 'info' CHECK (severity IN ('info', 'warning', 'error', 'critical')),
  notification_channels JSONB DEFAULT '[]', -- Hangi kanallara bildirilsin
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 4. admin_alerts tablosu (Admin uyarıları)
CREATE TABLE IF NOT EXISTS admin_alerts (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  rule_id UUID REFERENCES admin_alert_rules(id) ON DELETE SET NULL,
  alert_type TEXT NOT NULL,
  severity TEXT NOT NULL,
  message TEXT NOT NULL,
  data JSONB DEFAULT '{}', -- Uyarı verileri
  is_acknowledged BOOLEAN DEFAULT false,
  acknowledged_by UUID REFERENCES users(id),
  acknowledged_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- İndeksler
CREATE INDEX IF NOT EXISTS idx_admin_dashboard_widgets_type ON admin_dashboard_widgets(widget_type);
CREATE INDEX IF NOT EXISTS idx_admin_dashboard_widgets_active ON admin_dashboard_widgets(is_active);
CREATE INDEX IF NOT EXISTS idx_admin_dashboard_layouts_default ON admin_dashboard_layouts(is_default);
CREATE INDEX IF NOT EXISTS idx_admin_alert_rules_type ON admin_alert_rules(alert_type);
CREATE INDEX IF NOT EXISTS idx_admin_alert_rules_active ON admin_alert_rules(is_active);
CREATE INDEX IF NOT EXISTS idx_admin_alerts_type ON admin_alerts(alert_type);
CREATE INDEX IF NOT EXISTS idx_admin_alerts_severity ON admin_alerts(severity);
CREATE INDEX IF NOT EXISTS idx_admin_alerts_acknowledged ON admin_alerts(is_acknowledged);

-- RLS etkinleştir
ALTER TABLE admin_dashboard_widgets ENABLE ROW LEVEL SECURITY;
ALTER TABLE admin_dashboard_layouts ENABLE ROW LEVEL SECURITY;
ALTER TABLE admin_alert_rules ENABLE ROW LEVEL SECURITY;
ALTER TABLE admin_alerts ENABLE ROW LEVEL SECURITY;

-- RLS Politikaları
-- Admin dashboard widgets: Admin'ler görebilir
CREATE POLICY "Admin can view dashboard widgets" ON admin_dashboard_widgets
  FOR SELECT USING (true);

CREATE POLICY "Admin can manage dashboard widgets" ON admin_dashboard_widgets
  FOR ALL USING (true);

-- Admin dashboard layouts: Admin'ler görebilir
CREATE POLICY "Admin can view dashboard layouts" ON admin_dashboard_layouts
  FOR SELECT USING (true);

CREATE POLICY "Admin can manage dashboard layouts" ON admin_dashboard_layouts
  FOR ALL USING (true);

-- Admin alert rules: Admin'ler görebilir
CREATE POLICY "Admin can view alert rules" ON admin_alert_rules
  FOR SELECT USING (true);

CREATE POLICY "Admin can manage alert rules" ON admin_alert_rules
  FOR ALL USING (true);

-- Admin alerts: Admin'ler görebilir
CREATE POLICY "Admin can view alerts" ON admin_alerts
  FOR SELECT USING (true);

CREATE POLICY "Admin can manage alerts" ON admin_alerts
  FOR ALL USING (true);

-- Dashboard widget'larını ekle
INSERT INTO admin_dashboard_widgets (name, description, widget_type, data_source, parameters, position_x, position_y, width, height, refresh_interval_seconds, is_active) VALUES
('User Growth Chart', 'Kullanıcı büyüme grafiği', 'chart', 'get_user_growth_metrics', '{"chart_type": "line", "time_range": "30_days"}', 0, 0, 600, 300, 3600, true),
('XP Distribution', 'XP dağılım grafiği', 'chart', 'get_xp_distribution_stats', '{"chart_type": "bar", "group_by": "level"}', 600, 0, 400, 300, 1800, true),
('Task Completion Rate', 'Görev tamamlama oranı', 'metric', 'get_task_completion_metrics', '{"metric_type": "percentage"}', 0, 300, 300, 200, 900, true),
('Badge Achievement Rate', 'Rozet kazanım oranı', 'metric', 'get_badge_achievement_metrics', '{"metric_type": "percentage"}', 300, 300, 300, 200, 900, true),
('Active Users Today', 'Bugün aktif kullanıcılar', 'metric', 'get_active_users_metric', '{"metric_type": "count"}', 600, 300, 200, 200, 300, true),
('System Health Status', 'Sistem sağlık durumu', 'gauge', 'get_system_health_status', '{"gauge_type": "health", "thresholds": {"warning": 70, "critical": 90}}', 800, 300, 200, 200, 600, true),
('Recent Events', 'Son event\'ler', 'list', 'get_recent_events', '{"limit": 10, "event_types": ["user_action", "achievement", "error"]}', 0, 500, 500, 300, 300, true),
('Webhook Status', 'Webhook durumu', 'table', 'get_webhook_status_table', '{"columns": ["name", "status", "last_success", "success_rate"]}', 500, 500, 500, 300, 600, true),
('User Activity Heatmap', 'Kullanıcı aktivite heatmap\'i', 'chart', 'get_user_activity_heatmap', '{"chart_type": "heatmap", "dimensions": ["hour", "day"]}', 0, 800, 400, 300, 1800, true),
('Performance Metrics', 'Performans metrikleri', 'metric', 'get_performance_metrics', '{"metrics": ["response_time", "error_rate", "throughput"]}', 400, 800, 300, 300, 900, true)
ON CONFLICT (name) DO NOTHING;

-- Varsayılan dashboard layout'u ekle
INSERT INTO admin_dashboard_layouts (name, description, layout_config, is_default, created_at) VALUES
('Default Layout', 'Varsayılan dashboard düzeni', 
 '{"widgets": [
   {"id": "User Growth Chart", "x": 0, "y": 0, "w": 6, "h": 3},
   {"id": "XP Distribution", "x": 6, "y": 0, "w": 4, "h": 3},
   {"id": "Task Completion Rate", "x": 0, "y": 3, "w": 3, "h": 2},
   {"id": "Badge Achievement Rate", "x": 3, "y": 3, "w": 3, "h": 2},
   {"id": "Active Users Today", "x": 6, "y": 3, "w": 2, "h": 2},
   {"id": "System Health Status", "x": 8, "y": 3, "w": 2, "h": 2},
   {"id": "Recent Events", "x": 0, "y": 5, "w": 5, "h": 3},
   {"id": "Webhook Status", "x": 5, "y": 5, "w": 5, "h": 3},
   {"id": "User Activity Heatmap", "x": 0, "y": 8, "w": 4, "h": 3},
   {"id": "Performance Metrics", "x": 4, "y": 8, "w": 3, "h": 3}
 ]}', 
 true, NOW())
ON CONFLICT (name) DO NOTHING;

-- Admin uyarı kurallarını ekle
INSERT INTO admin_alert_rules (name, description, alert_type, conditions, severity, notification_channels, is_active) VALUES
('High Error Rate', 'Yüksek hata oranı uyarısı', 'metric_threshold', 
 '{"metric": "error_rate", "threshold": 5, "operator": ">", "time_window": "1_hour"}', 
 'warning', '["discord", "email"]', true),
('Low Task Completion', 'Düşük görev tamamlama oranı', 'metric_threshold', 
 '{"metric": "task_completion_rate", "threshold": 30, "operator": "<", "time_window": "24_hours"}', 
 'warning', '["discord"]', true),
('System Performance Degradation', 'Sistem performans düşüşü', 'trend_change', 
 '{"metric": "response_time", "change_threshold": 20, "time_window": "1_hour", "trend": "increasing"}', 
 'error', '["discord", "telegram", "email"]', true),
('Webhook Failure Spike', 'Webhook hata artışı', 'anomaly_detection', 
 '{"metric": "webhook_failure_rate", "baseline_period": "7_days", "anomaly_threshold": 2.0}', 
 'critical', '["discord", "telegram", "email", "slack"]', true),
('User Activity Drop', 'Kullanıcı aktivite düşüşü', 'trend_change', 
 '{"metric": "daily_active_users", "change_threshold": 15, "time_window": "24_hours", "trend": "decreasing"}', 
 'warning', '["discord"]', true)
ON CONFLICT (name) DO NOTHING;

-- Fonksiyonlar

-- 1. Kullanıcı büyüme metrikleri
CREATE OR REPLACE FUNCTION get_user_growth_metrics(
  p_time_range TEXT DEFAULT '30_days'
)
RETURNS JSON AS $$
DECLARE
  v_start_date DATE;
  v_metrics JSON;
BEGIN
  -- Zaman aralığını belirle
  CASE p_time_range
    WHEN '7_days' THEN v_start_date := CURRENT_DATE - INTERVAL '7 days';
    WHEN '30_days' THEN v_start_date := CURRENT_DATE - INTERVAL '30 days';
    WHEN '90_days' THEN v_start_date := CURRENT_DATE - INTERVAL '90 days';
    WHEN '1_year' THEN v_start_date := CURRENT_DATE - INTERVAL '1 year';
    ELSE v_start_date := CURRENT_DATE - INTERVAL '30 days';
  END CASE;
  
  -- Kullanıcı büyüme metriklerini al
  SELECT json_build_object(
    'time_range', p_time_range,
    'total_users', (
      SELECT COUNT(*) FROM users
    ),
    'new_users', (
      SELECT COUNT(*) FROM users 
      WHERE created_at >= v_start_date
    ),
    'growth_rate', CASE 
      WHEN (
        SELECT COUNT(*) FROM users 
        WHERE created_at < v_start_date
      ) > 0 THEN
        ROUND(
          (
            SELECT COUNT(*) FROM users 
            WHERE created_at >= v_start_date
          )::DECIMAL / 
          (
            SELECT COUNT(*) FROM users 
            WHERE created_at < v_start_date
          ) * 100, 2
        )
      ELSE 0
    END,
    'daily_growth', (
      SELECT json_agg(
        json_build_object(
          'date', date_series.date,
          'new_users', COALESCE(daily_stats.new_users, 0),
          'total_users', daily_stats.total_users
        )
      )
      FROM (
        SELECT generate_series(
          v_start_date,
          CURRENT_DATE,
          INTERVAL '1 day'
        )::date AS date
      ) date_series
      LEFT JOIN (
        SELECT 
          DATE(created_at) as date,
          COUNT(*) as new_users,
          (
            SELECT COUNT(*) FROM users u2 
            WHERE u2.created_at <= u1.created_at
          ) as total_users
        FROM users u1
        WHERE created_at >= v_start_date
        GROUP BY DATE(created_at)
      ) daily_stats ON date_series.date = daily_stats.date
      ORDER BY date_series.date
    )
  ) INTO v_metrics;
  
  RETURN v_metrics;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 2. XP dağılım istatistikleri
CREATE OR REPLACE FUNCTION get_xp_distribution_stats(
  p_group_by TEXT DEFAULT 'level'
)
RETURNS JSON AS $$
DECLARE
  v_stats JSON;
BEGIN
  CASE p_group_by
    WHEN 'level' THEN
      -- Seviyeye göre XP dağılımı
      SELECT json_build_object(
        'group_by', 'level',
        'distribution', json_agg(
          json_build_object(
            'level', level_group.level,
            'user_count', level_group.user_count,
            'avg_xp', level_group.avg_xp,
            'min_xp', level_group.min_xp,
            'max_xp', level_group.max_xp
          )
        )
      ) INTO v_stats
      FROM (
        SELECT 
          level,
          COUNT(*) as user_count,
          ROUND(AVG(total_xp), 0) as avg_xp,
          MIN(total_xp) as min_xp,
          MAX(total_xp) as max_xp
        FROM users
        GROUP BY level
        ORDER BY level
      ) level_group;
      
    WHEN 'xp_range' THEN
      -- XP aralığına göre dağılım
      SELECT json_build_object(
        'group_by', 'xp_range',
        'distribution', json_agg(
          json_build_object(
            'range', xp_range.range_label,
            'user_count', xp_range.user_count,
            'percentage', xp_range.percentage
          )
        )
      ) INTO v_stats
      FROM (
        SELECT 
          CASE 
            WHEN total_xp < 1000 THEN '0-1K'
            WHEN total_xp < 5000 THEN '1K-5K'
            WHEN total_xp < 10000 THEN '5K-10K'
            WHEN total_xp < 25000 THEN '10K-25K'
            WHEN total_xp < 50000 THEN '25K-50K'
            ELSE '50K+'
          END as range_label,
          COUNT(*) as user_count,
          ROUND(COUNT(*)::DECIMAL / (SELECT COUNT(*) FROM users) * 100, 1) as percentage
        FROM users
        GROUP BY range_label
        ORDER BY 
          CASE range_label
            WHEN '0-1K' THEN 1
            WHEN '1K-5K' THEN 2
            WHEN '5K-10K' THEN 3
            WHEN '10K-25K' THEN 4
            WHEN '25K-50K' THEN 5
            WHEN '50K+' THEN 6
          END
      ) xp_range;
      
    ELSE
      -- Varsayılan: seviyeye göre
      SELECT get_xp_distribution_stats('level') INTO v_stats;
  END CASE;
  
  RETURN v_stats;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 3. Görev tamamlama metrikleri
CREATE OR REPLACE FUNCTION get_task_completion_metrics(
  p_metric_type TEXT DEFAULT 'percentage'
)
RETURNS JSON AS $$
DECLARE
  v_metrics JSON;
BEGIN
  SELECT json_build_object(
    'completion_rate', ROUND(
      (
        SELECT COUNT(*) FROM user_tasks WHERE completed_at IS NOT NULL
      )::DECIMAL / 
      (
        SELECT COUNT(*) FROM user_tasks
      ) * 100, 2
    ),
    'total_tasks', (
      SELECT COUNT(*) FROM user_tasks
    ),
    'completed_tasks', (
      SELECT COUNT(*) FROM user_tasks WHERE completed_at IS NOT NULL
    ),
    'pending_tasks', (
      SELECT COUNT(*) FROM user_tasks WHERE completed_at IS NULL
    ),
    'daily_completion', (
      SELECT json_agg(
        json_build_object(
          'date', daily_stats.date,
          'completed', daily_stats.completed,
          'total', daily_stats.total,
          'rate', daily_stats.rate
        )
      )
      FROM (
        SELECT 
          DATE(created_at) as date,
          COUNT(*) as total,
          COUNT(CASE WHEN completed_at IS NOT NULL THEN 1 END) as completed,
          ROUND(
            COUNT(CASE WHEN completed_at IS NOT NULL THEN 1 END)::DECIMAL / COUNT(*) * 100, 1
          ) as rate
        FROM user_tasks
        WHERE created_at >= CURRENT_DATE - INTERVAL '30 days'
        GROUP BY DATE(created_at)
        ORDER BY DATE(created_at)
      ) daily_stats
    ),
    'category_performance', (
      SELECT json_agg(
        json_build_object(
          'category', cat_stats.category,
          'total_tasks', cat_stats.total_tasks,
          'completed_tasks', cat_stats.completed_tasks,
          'completion_rate', cat_stats.completion_rate
        )
      )
      FROM (
        SELECT 
          t.category,
          COUNT(*) as total_tasks,
          COUNT(CASE WHEN ut.completed_at IS NOT NULL THEN 1 END) as completed_tasks,
          ROUND(
            COUNT(CASE WHEN ut.completed_at IS NOT NULL THEN 1 END)::DECIMAL / COUNT(*) * 100, 1
          ) as completion_rate
        FROM user_tasks ut
        JOIN tasks t ON ut.task_id = t.id
        GROUP BY t.category
        ORDER BY completion_rate DESC
      ) cat_stats
    )
  ) INTO v_metrics;
  
  RETURN v_metrics;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 4. Rozet kazanım metrikleri
CREATE OR REPLACE FUNCTION get_badge_achievement_metrics(
  p_metric_type TEXT DEFAULT 'percentage'
)
RETURNS JSON AS $$
DECLARE
  v_metrics JSON;
BEGIN
  SELECT json_build_object(
    'achievement_rate', ROUND(
      (
        SELECT COUNT(*) FROM user_badges
      )::DECIMAL / 
      (
        SELECT COUNT(*) FROM badges WHERE active = true
      ) * 100, 2
    ),
    'total_badges', (
      SELECT COUNT(*) FROM badges WHERE active = true
    ),
    'earned_badges', (
      SELECT COUNT(*) FROM user_badges
    ),
    'available_badges', (
      SELECT COUNT(*) FROM badges WHERE active = true
    ),
    'rarity_distribution', (
      SELECT json_agg(
        json_build_object(
          'rarity', rarity_stats.rarity,
          'total_badges', rarity_stats.total_badges,
          'earned_badges', rarity_stats.earned_badges,
          'achievement_rate', rarity_stats.achievement_rate
        )
      )
      FROM (
        SELECT 
          b.rarity,
          COUNT(*) as total_badges,
          COUNT(ub.badge_id) as earned_badges,
          ROUND(
            COUNT(ub.badge_id)::DECIMAL / COUNT(*) * 100, 1
          ) as achievement_rate
        FROM badges b
        LEFT JOIN user_badges ub ON b.id = ub.badge_id
        WHERE b.active = true
        GROUP BY b.rarity
        ORDER BY 
          CASE b.rarity
            WHEN 'common' THEN 1
            WHEN 'rare' THEN 2
            WHEN 'epic' THEN 3
            WHEN 'legendary' THEN 4
          END
      ) rarity_stats
    ),
    'daily_achievements', (
      SELECT json_agg(
        json_build_object(
          'date', daily_stats.date,
          'badges_earned', daily_stats.badges_earned
        )
      )
      FROM (
        SELECT 
          DATE(awarded_at) as date,
          COUNT(*) as badges_earned
        FROM user_badges
        WHERE awarded_at >= CURRENT_DATE - INTERVAL '30 days'
        GROUP BY DATE(awarded_at)
        ORDER BY DATE(awarded_at)
      ) daily_stats
    )
  ) INTO v_metrics;
  
  RETURN v_metrics;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 5. Aktif kullanıcı metrikleri
CREATE OR REPLACE FUNCTION get_active_users_metric(
  p_metric_type TEXT DEFAULT 'count'
)
RETURNS JSON AS $$
DECLARE
  v_metrics JSON;
BEGIN
  SELECT json_build_object(
    'active_users_today', (
      SELECT COUNT(DISTINCT user_id) FROM user_daily_logins 
      WHERE login_date = CURRENT_DATE
    ),
    'active_users_week', (
      SELECT COUNT(DISTINCT user_id) FROM user_daily_logins 
      WHERE login_date >= CURRENT_DATE - INTERVAL '7 days'
    ),
    'active_users_month', (
      SELECT COUNT(DISTINCT user_id) FROM user_daily_logins 
      WHERE login_date >= CURRENT_DATE - INTERVAL '30 days'
    ),
    'retention_rate', CASE 
      WHEN (
        SELECT COUNT(*) FROM users
      ) > 0 THEN
        ROUND(
          (
            SELECT COUNT(DISTINCT user_id) FROM user_daily_logins 
            WHERE login_date >= CURRENT_DATE - INTERVAL '30 days'
          )::DECIMAL / 
          (
            SELECT COUNT(*) FROM users
          ) * 100, 1
        )
      ELSE 0
    END,
    'engagement_score', (
      SELECT ROUND(
        (
          SELECT AVG(daily_events) FROM (
            SELECT COUNT(*) as daily_events
            FROM event_logs 
            WHERE event_category = 'user_action'
            GROUP BY user_id, DATE(created_at)
          ) user_daily_activity
        ), 1
      )
    ),
    'peak_hours', (
      SELECT json_agg(
        json_build_object(
          'hour', hour_stats.hour,
          'active_users', hour_stats.active_users
        )
      )
      FROM (
        SELECT 
          EXTRACT(hour FROM created_at) as hour,
          COUNT(DISTINCT user_id) as active_users
        FROM event_logs 
        WHERE event_category = 'user_action'
        AND created_at >= CURRENT_DATE - INTERVAL '7 days'
        GROUP BY EXTRACT(hour FROM created_at)
        ORDER BY active_users DESC
        LIMIT 5
      ) hour_stats
    )
  ) INTO v_metrics;
  
  RETURN v_metrics;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 6. Sistem sağlık durumu
CREATE OR REPLACE FUNCTION get_system_health_status(
  p_gauge_type TEXT DEFAULT 'health'
)
RETURNS JSON AS $$
DECLARE
  v_health_score INTEGER;
  v_metrics JSON;
BEGIN
  -- Sistem sağlık skorunu hesapla (0-100)
  SELECT (
    -- Kullanıcı aktivite skoru (25%)
    CASE 
      WHEN (
        SELECT COUNT(DISTINCT user_id) FROM user_daily_logins 
        WHERE login_date = CURRENT_DATE
      ) > 0 THEN 25
      ELSE 0
    END +
    -- Görev tamamlama skoru (25%)
    CASE 
      WHEN (
        SELECT COUNT(*) FROM user_tasks WHERE completed_at IS NOT NULL
      ) > 0 THEN 25
      ELSE 0
    END +
    -- Webhook başarı skoru (25%)
    CASE 
      WHEN (
        SELECT COUNT(*) FROM webhook_logs WHERE success = true
      ) > 0 THEN 25
      ELSE 0
    END +
    -- Sistem performans skoru (25%)
    CASE 
      WHEN (
        SELECT COUNT(*) FROM event_logs 
        WHERE event_category = 'error' 
        AND created_at >= NOW() - INTERVAL '1 hour'
      ) < 10 THEN 25
      ELSE 0
    END
  ) INTO v_health_score;
  
  SELECT json_build_object(
    'health_score', v_health_score,
    'status', CASE 
      WHEN v_health_score >= 90 THEN 'excellent'
      WHEN v_health_score >= 70 THEN 'good'
      WHEN v_health_score >= 50 THEN 'fair'
      WHEN v_health_score >= 30 THEN 'poor'
      ELSE 'critical'
    END,
    'color', CASE 
      WHEN v_health_score >= 90 THEN '#10B981'
      WHEN v_health_score >= 70 THEN '#3B82F6'
      WHEN v_health_score >= 50 THEN '#F59E0B'
      WHEN v_health_score >= 30 THEN '#EF4444'
      ELSE '#7F1D1D'
    END,
    'metrics', json_build_object(
      'user_activity', (
        SELECT COUNT(DISTINCT user_id) FROM user_daily_logins 
        WHERE login_date = CURRENT_DATE
      ) > 0,
      'task_completion', (
        SELECT COUNT(*) FROM user_tasks WHERE completed_at IS NOT NULL
      ) > 0,
      'webhook_success', (
        SELECT COUNT(*) FROM webhook_logs WHERE success = true
      ) > 0,
      'low_error_rate', (
        SELECT COUNT(*) FROM event_logs 
        WHERE event_category = 'error' 
        AND created_at >= NOW() - INTERVAL '1 hour'
      ) < 10
    ),
    'last_updated', NOW()
  ) INTO v_metrics;
  
  RETURN v_metrics;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 7. Son event'ler
CREATE OR REPLACE FUNCTION get_recent_events(
  p_limit INTEGER DEFAULT 10,
  p_event_types TEXT[] DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
  v_events JSON;
BEGIN
  SELECT json_agg(
    json_build_object(
      'id', el.id,
      'event_type', el.event_type,
      'event_category', el.event_category,
      'user_id', el.user_id,
      'username', u.username,
      'metadata', el.metadata,
      'severity', el.severity,
      'source', el.source,
      'created_at', el.created_at,
      'time_ago', (
        SELECT EXTRACT(EPOCH FROM (NOW() - el.created_at)) / 60
      )
    )
  ) INTO v_events
  FROM event_logs el
  LEFT JOIN users u ON el.user_id = u.id
  WHERE (
    p_event_types IS NULL 
    OR el.event_type = ANY(p_event_types)
  )
  ORDER BY el.created_at DESC
  LIMIT p_limit;
  
  RETURN json_build_object(
    'events', COALESCE(v_events, '[]'::json),
    'total_count', (
      SELECT COUNT(*) FROM event_logs 
      WHERE (
        p_event_types IS NULL 
        OR event_type = ANY(p_event_types)
      )
    ),
    'limit', p_limit
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 8. Webhook durum tablosu
CREATE OR REPLACE FUNCTION get_webhook_status_table(
  p_columns TEXT[] DEFAULT ARRAY['name', 'status', 'last_success', 'success_rate']
)
RETURNS JSON AS $$
DECLARE
  v_webhooks JSON;
BEGIN
  SELECT json_agg(
    json_build_object(
      'id', we.id,
      'name', we.name,
      'service_type', we.service_type,
      'status', CASE 
        WHEN we.is_active THEN 'active'
        ELSE 'inactive'
      END,
      'last_success', (
        SELECT MAX(created_at) FROM webhook_logs 
        WHERE webhook_id = we.id AND success = true
      ),
      'success_rate', (
        SELECT ROUND(
          (
            SELECT COUNT(*) FROM webhook_logs 
            WHERE webhook_id = we.id AND success = true
          )::DECIMAL / 
          GREATEST(
            (SELECT COUNT(*) FROM webhook_logs WHERE webhook_id = we.id), 1
          ) * 100, 1
        )
      ),
      'total_requests', (
        SELECT COUNT(*) FROM webhook_logs WHERE webhook_id = we.id
      ),
      'last_request', (
        SELECT MAX(created_at) FROM webhook_logs WHERE webhook_id = we.id
      ),
      'avg_response_time', (
        SELECT ROUND(AVG(execution_time_ms), 0)
        FROM webhook_logs 
        WHERE webhook_id = we.id AND execution_time_ms IS NOT NULL
      )
    )
  ) INTO v_webhooks
  FROM webhook_endpoints we
  WHERE we.is_active = true
  ORDER BY we.name;
  
  RETURN json_build_object(
    'webhooks', COALESCE(v_webhooks, '[]'::json),
    'columns', p_columns,
    'total_webhooks', (
      SELECT COUNT(*) FROM webhook_endpoints WHERE is_active = true
    )
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 9. Kullanıcı aktivite heatmap'i
CREATE OR REPLACE FUNCTION get_user_activity_heatmap(
  p_chart_type TEXT DEFAULT 'heatmap',
  p_dimensions TEXT[] DEFAULT ARRAY['hour', 'day']
)
RETURNS JSON AS $$
DECLARE
  v_heatmap_data JSON;
BEGIN
  SELECT json_agg(
    json_build_object(
      'hour', hour_day.hour,
      'day', hour_day.day,
      'activity_level', hour_day.activity_level,
      'user_count', hour_day.user_count,
      'event_count', hour_day.event_count
    )
  ) INTO v_heatmap_data
  FROM (
    SELECT 
      EXTRACT(hour FROM el.created_at) as hour,
      EXTRACT(dow FROM el.created_at) as day,
      CASE 
        WHEN COUNT(*) >= 100 THEN 'high'
        WHEN COUNT(*) >= 50 THEN 'medium'
        WHEN COUNT(*) >= 10 THEN 'low'
        ELSE 'very_low'
      END as activity_level,
      COUNT(DISTINCT el.user_id) as user_count,
      COUNT(*) as event_count
    FROM event_logs el
    WHERE el.event_category = 'user_action'
    AND el.created_at >= CURRENT_DATE - INTERVAL '7 days'
    GROUP BY EXTRACT(hour FROM el.created_at), EXTRACT(dow FROM el.created_at)
    ORDER BY EXTRACT(dow FROM el.created_at), EXTRACT(hour FROM el.created_at)
  ) hour_day;
  
  RETURN json_build_object(
    'chart_type', p_chart_type,
    'dimensions', p_dimensions,
    'data', COALESCE(v_heatmap_data, '[]'::json),
    'time_range', '7_days',
    'activity_levels', json_build_object(
      'high', '100+ events',
      'medium', '50-99 events',
      'low', '10-49 events',
      'very_low', '<10 events'
    )
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 10. Performans metrikleri
CREATE OR REPLACE FUNCTION get_performance_metrics(
  p_metrics TEXT[] DEFAULT ARRAY['response_time', 'error_rate', 'throughput']
)
RETURNS JSON AS $$
DECLARE
  v_performance JSON;
BEGIN
  SELECT json_build_object(
    'response_time', json_build_object(
      'avg_response_time_ms', (
        SELECT ROUND(AVG(execution_time_ms), 0)
        FROM webhook_logs 
        WHERE execution_time_ms IS NOT NULL
      ),
      'p95_response_time_ms', (
        SELECT ROUND(PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY execution_time_ms), 0)
        FROM webhook_logs 
        WHERE execution_time_ms IS NOT NULL
      ),
      'max_response_time_ms', (
        SELECT MAX(execution_time_ms)
        FROM webhook_logs 
        WHERE execution_time_ms IS NOT NULL
      )
    ),
    'error_rate', json_build_object(
      'overall_error_rate', (
        SELECT ROUND(
          (
            SELECT COUNT(*) FROM webhook_logs WHERE success = false
          )::DECIMAL / 
          GREATEST(
            (SELECT COUNT(*) FROM webhook_logs), 1
          ) * 100, 2
        )
      ),
      'errors_last_hour', (
        SELECT COUNT(*) FROM webhook_logs 
        WHERE success = false 
        AND created_at >= NOW() - INTERVAL '1 hour'
      ),
      'errors_by_webhook', (
        SELECT json_agg(
          json_build_object(
            'webhook_name', we.name,
            'error_count', error_stats.error_count,
            'error_rate', error_stats.error_rate
          )
        )
        FROM (
          SELECT 
            we.id,
            we.name,
            COUNT(CASE WHEN wl.success = false THEN 1 END) as error_count,
            ROUND(
              COUNT(CASE WHEN wl.success = false THEN 1 END)::DECIMAL / 
              GREATEST(COUNT(*), 1) * 100, 2
            ) as error_rate
          FROM webhook_endpoints we
          LEFT JOIN webhook_logs wl ON we.id = wl.webhook_id
          WHERE we.is_active = true
          GROUP BY we.id, we.name
          HAVING COUNT(*) > 0
          ORDER BY error_rate DESC
        ) error_stats
      )
    ),
    'throughput', json_build_object(
      'requests_per_minute', (
        SELECT ROUND(
          COUNT(*)::DECIMAL / 60, 2
        )
        FROM webhook_logs 
        WHERE created_at >= NOW() - INTERVAL '1 hour'
      ),
      'requests_per_hour', (
        SELECT COUNT(*)
        FROM webhook_logs 
        WHERE created_at >= NOW() - INTERVAL '1 hour'
      ),
      'requests_per_day', (
        SELECT COUNT(*)
        FROM webhook_logs 
        WHERE created_at >= CURRENT_DATE
      )
    ),
    'last_updated', NOW()
  ) INTO v_performance;
  
  RETURN v_performance;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
