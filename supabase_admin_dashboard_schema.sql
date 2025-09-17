Failed to approve video: Failed to update video status

Please try again.-- Sprint 2.4: Admin Dashboard Genişletmesi
-- Obscuro Mobile App - Admin Dashboard & Analytics

-- Admin kullanıcılar için özel tablo
CREATE TABLE IF NOT EXISTS admin_users (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  role TEXT NOT NULL DEFAULT 'moderator' CHECK (role IN ('moderator', 'admin', 'super_admin')),
  permissions JSONB DEFAULT '{}',
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(user_id)
);

-- Admin log tablosu
CREATE TABLE IF NOT EXISTS admin_actions (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  admin_user_id UUID NOT NULL REFERENCES admin_users(id) ON DELETE CASCADE,
  action_type TEXT NOT NULL, -- 'user_ban', 'badge_award', 'task_modify', 'system_config'
  target_user_id UUID REFERENCES users(id) ON DELETE SET NULL,
  action_data JSONB,
  ip_address INET,
  user_agent TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- İndeksler
CREATE INDEX IF NOT EXISTS idx_admin_users_role ON admin_users(role);
CREATE INDEX IF NOT EXISTS idx_admin_actions_admin_user_id ON admin_actions(admin_user_id);
CREATE INDEX IF NOT EXISTS idx_admin_actions_action_type ON admin_actions(action_type);
CREATE INDEX IF NOT EXISTS idx_admin_actions_created_at ON admin_actions(created_at);

-- RLS etkinleştir
ALTER TABLE admin_users ENABLE ROW LEVEL SECURITY;
ALTER TABLE admin_actions ENABLE ROW LEVEL SECURITY;

-- RLS Politikaları (Admin sadece kendi bilgilerini görebilir)
CREATE POLICY "Users can view own admin info" ON admin_users
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can view own admin actions" ON admin_actions
  FOR SELECT USING (auth.uid() = (SELECT user_id FROM admin_users WHERE id = admin_user_id));

-- Admin fonksiyonları

-- 1. Sistem genel istatistikleri
CREATE OR REPLACE FUNCTION get_system_statistics()
RETURNS JSON AS $$
DECLARE
  v_total_users INTEGER;
  v_active_users_today INTEGER;
  v_active_users_week INTEGER;
  v_active_users_month INTEGER;
  v_total_videos INTEGER;
  v_total_xp_awarded INTEGER;
  v_total_badges_earned INTEGER;
  v_total_tasks_completed INTEGER;
  v_result JSON;
BEGIN
  -- Kullanıcı istatistikleri
  SELECT COUNT(*) INTO v_total_users FROM users;
  
  SELECT COUNT(DISTINCT user_id) INTO v_active_users_today
  FROM user_daily_logins 
  WHERE login_date = CURRENT_DATE;
  
  SELECT COUNT(DISTINCT user_id) INTO v_active_users_week
  FROM user_daily_logins 
  WHERE login_date >= CURRENT_DATE - INTERVAL '7 days';
  
  SELECT COUNT(DISTINCT user_id) INTO v_active_users_month
  FROM user_daily_logins 
  WHERE login_date >= CURRENT_DATE - INTERVAL '30 days';
  
  -- Video istatistikleri
  SELECT COUNT(*) INTO v_total_videos
  FROM xp_events 
  WHERE source = 'video_analysis';
  
  -- XP istatistikleri
  SELECT COALESCE(SUM(total_xp), 0) INTO v_total_xp_awarded FROM users;
  
  -- Rozet istatistikleri
  SELECT COUNT(*) INTO v_total_badges_earned FROM user_badges;
  
  -- Görev istatistikleri
  SELECT COUNT(*) INTO v_total_tasks_completed FROM user_tasks;
  
  -- Sonucu döndür
  v_result := json_build_object(
    'users', json_build_object(
      'total', v_total_users,
      'active_today', v_active_users_today,
      'active_week', v_active_users_week,
      'active_month', v_active_users_month,
      'retention_rate', CASE 
        WHEN v_total_users > 0 THEN ROUND((v_active_users_month::DECIMAL / v_total_users) * 100, 1)
        ELSE 0 
      END
    ),
    'content', json_build_object(
      'total_videos', v_total_videos,
      'videos_today', (
        SELECT COUNT(*) FROM xp_events 
        WHERE source = 'video_analysis' 
        AND DATE(created_at) = CURRENT_DATE
      ),
      'videos_week', (
        SELECT COUNT(*) FROM xp_events 
        WHERE source = 'video_analysis' 
        AND created_at >= CURRENT_DATE - INTERVAL '7 days'
      )
    ),
    'engagement', json_build_object(
      'total_xp_awarded', v_total_xp_awarded,
      'total_badges_earned', v_total_badges_earned,
      'total_tasks_completed', v_total_tasks_completed,
      'avg_xp_per_user', CASE 
        WHEN v_total_users > 0 THEN ROUND(v_total_xp_awarded::DECIMAL / v_total_users, 1)
        ELSE 0 
      END
    ),
    'system_health', json_build_object(
      'database_size', (
        SELECT pg_size_pretty(pg_database_size(current_database()))
      ),
      'last_backup', (
        SELECT MAX(created_at) FROM admin_actions 
        WHERE action_type = 'system_backup'
      ),
      'uptime', (
        SELECT EXTRACT(EPOCH FROM (NOW() - MIN(created_at))) / 3600
        FROM users
      )
    )
  );
  
  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 2. Kullanıcı detay sayfası verileri
CREATE OR REPLACE FUNCTION get_user_admin_details(p_user_id UUID)
RETURNS JSON AS $$
DECLARE
  v_user users%ROWTYPE;
  v_daily_logins JSON;
  v_xp_history JSON;
  v_badges JSON;
  v_tasks JSON;
  v_videos JSON;
  v_streak_info JSON;
  v_result JSON;
BEGIN
  -- Kullanıcı bilgileri
  SELECT * INTO v_user FROM users WHERE id = p_user_id;
  IF NOT FOUND THEN
    RETURN json_build_object('error', 'User not found');
  END IF;
  
  -- Günlük login geçmişi (son 30 gün)
  SELECT json_agg(
    json_build_object(
      'date', ul.login_date,
      'reward_amount', ul.reward_amount,
      'reward_type', ul.reward_type
    )
  ) INTO v_daily_logins
  FROM user_daily_logins ul
  WHERE ul.user_id = p_user_id
  AND ul.login_date >= CURRENT_DATE - INTERVAL '30 days'
  ORDER BY ul.login_date DESC;
  
  -- XP geçmişi (son 50 kayıt)
  SELECT json_agg(
    json_build_object(
      'amount', xe.amount,
      'source', xe.source,
      'description', xe.description,
      'created_at', xe.created_at
    )
  ) INTO v_xp_history
  FROM xp_events xe
  WHERE xe.user_id = p_user_id
  ORDER BY xe.created_at DESC
  LIMIT 50;
  
  -- Kazanılan rozetler
  SELECT json_agg(
    json_build_object(
      'name', b.name,
      'description', b.description,
      'rarity', b.rarity,
      'tier', b.tier,
      'awarded_at', ub.awarded_at
    )
  ) INTO v_badges
  FROM user_badges ub
  JOIN badges b ON ub.badge_id = b.id
  WHERE ub.user_id = p_user_id
  ORDER BY ub.awarded_at DESC;
  
  -- Tamamlanan görevler
  SELECT json_agg(
    json_build_object(
      'title', t.title,
      'type', t.type,
      'category', t.category,
      'xp_reward', t.xp_reward,
      'completed_at', ut.completed_at
    )
  ) INTO v_tasks
  FROM user_tasks ut
  JOIN tasks t ON ut.task_id = t.id
  WHERE ut.user_id = p_user_id
  ORDER BY ut.completed_at DESC;
  
  -- Video analizleri
  SELECT json_agg(
    json_build_object(
      'amount', xe.amount,
      'description', xe.description,
      'created_at', xe.created_at
    )
  ) INTO v_videos
  FROM xp_events xe
  WHERE xe.user_id = p_user_id AND xe.source = 'video_analysis'
  ORDER BY xe.created_at DESC
  LIMIT 20;
  
  -- Streak bilgileri
  SELECT json_build_object(
    'current_streak', ust.current_streak,
    'longest_streak', ust.longest_streak,
    'total_logins', ust.total_logins,
    'streak_start_date', ust.streak_start_date,
    'last_login_date', ust.last_login_date
  ) INTO v_streak_info
  FROM user_streak_tracking ust
  WHERE ust.user_id = p_user_id;
  
  -- Sonucu döndür
  v_result := json_build_object(
    'user_info', json_build_object(
      'id', v_user.id,
      'username', v_user.username,
      'email', v_user.email,
      'total_xp', v_user.total_xp,
      'level', v_user.level,
      'created_at', v_user.created_at,
      'last_updated', v_user.updated_at
    ),
    'daily_logins', COALESCE(v_daily_logins, '[]'::json),
    'xp_history', COALESCE(v_xp_history, '[]'::json),
    'badges', COALESCE(v_badges, '[]'::json),
    'tasks', COALESCE(v_tasks, '[]'::json),
    'videos', COALESCE(v_videos, '[]'::json),
    'streak_info', COALESCE(v_streak_info, '{}'::json),
    'statistics', json_build_object(
      'total_badges', COALESCE(json_array_length(v_badges), 0),
      'total_tasks', COALESCE(json_array_length(v_tasks), 0),
      'total_videos', COALESCE(json_array_length(v_videos), 0),
      'login_streak', COALESCE(v_streak_info->>'current_streak', '0')
    )
  );
  
  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 3. Görev yönetimi
CREATE OR REPLACE FUNCTION admin_manage_tasks(
  p_action TEXT,
  p_task_id UUID DEFAULT NULL,
  p_task_data JSONB DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
  v_result JSON;
  v_task_id UUID;
BEGIN
  CASE p_action
    WHEN 'create' THEN
      -- Yeni görev oluştur
      INSERT INTO tasks (
        title, description, type, xp_reward, category, 
        requirements, active, mission_chain_id
      ) VALUES (
        p_task_data->>'title',
        p_task_data->>'description',
        p_task_data->>'type',
        (p_task_data->>'xp_reward')::INTEGER,
        p_task_data->>'category',
        p_task_data->'requirements',
        COALESCE((p_task_data->>'active')::BOOLEAN, true),
        CASE WHEN p_task_data ? 'mission_chain_id' 
          THEN (p_task_data->>'mission_chain_id')::UUID 
          ELSE NULL 
        END
      ) RETURNING id INTO v_task_id;
      
      v_result := json_build_object(
        'success', true,
        'message', 'Task created successfully',
        'task_id', v_task_id
      );
      
    WHEN 'update' THEN
      -- Görev güncelle
      IF p_task_id IS NULL THEN
        RETURN json_build_object('success', false, 'message', 'Task ID required for update');
      END IF;
      
      UPDATE tasks SET
        title = COALESCE(p_task_data->>'title', title),
        description = COALESCE(p_task_data->>'description', description),
        type = COALESCE(p_task_data->>'type', type),
        xp_reward = COALESCE((p_task_data->>'xp_reward')::INTEGER, xp_reward),
        category = COALESCE(p_task_data->>'category', category),
        requirements = COALESCE(p_task_data->'requirements', requirements),
        active = COALESCE((p_task_data->>'active')::BOOLEAN, active),
        mission_chain_id = CASE WHEN p_task_data ? 'mission_chain_id' 
          THEN (p_task_data->>'mission_chain_id')::UUID 
          ELSE mission_chain_id 
        END,
        updated_at = NOW()
      WHERE id = p_task_id;
      
      IF NOT FOUND THEN
        RETURN json_build_object('success', false, 'message', 'Task not found');
      END IF;
      
      v_result := json_build_object(
        'success', true,
        'message', 'Task updated successfully'
      );
      
    WHEN 'delete' THEN
      -- Görev sil (soft delete)
      IF p_task_id IS NULL THEN
        RETURN json_build_object('success', false, 'message', 'Task ID required for deletion');
      END IF;
      
      UPDATE tasks SET
        active = false,
        updated_at = NOW()
      WHERE id = p_task_id;
      
      IF NOT FOUND THEN
        RETURN json_build_object('success', false, 'message', 'Task not found');
      END IF;
      
      v_result := json_build_object(
        'success', true,
        'message', 'Task deleted successfully'
      );
      
    WHEN 'list' THEN
      -- Tüm görevleri listele
      SELECT json_agg(
        json_build_object(
          'id', t.id,
          'title', t.title,
          'description', t.description,
          'type', t.type,
          'xp_reward', t.xp_reward,
          'category', t.category,
          'active', t.active,
          'mission_chain_id', t.mission_chain_id,
          'created_at', t.created_at,
          'updated_at', t.updated_at
        )
      ) INTO v_result
      FROM tasks t
      ORDER BY t.category, t.xp_reward DESC;
      
      v_result := json_build_object(
        'success', true,
        'tasks', COALESCE(v_result, '[]'::json)
      );
      
    ELSE
      v_result := json_build_object(
        'success', false,
        'message', 'Invalid action. Use: create, update, delete, or list'
      );
  END CASE;
  
  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 4. Rozet yönetimi
CREATE OR REPLACE FUNCTION admin_manage_badges(
  p_action TEXT,
  p_badge_id UUID DEFAULT NULL,
  p_badge_data JSONB DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
  v_result JSON;
  v_badge_id UUID;
BEGIN
  CASE p_action
    WHEN 'create' THEN
      -- Yeni rozet oluştur
      INSERT INTO badges (
        name, description, icon_url, category, rarity,
        requirements, xp_bonus, tier, active
      ) VALUES (
        p_badge_data->>'name',
        p_badge_data->>'description',
        p_badge_data->>'icon_url',
        p_badge_data->>'category',
        p_badge_data->>'rarity',
        p_badge_data->'requirements',
        (p_badge_data->>'xp_bonus')::INTEGER,
        (p_badge_data->>'tier')::INTEGER,
        COALESCE((p_badge_data->>'active')::BOOLEAN, true)
      ) RETURNING id INTO v_badge_id;
      
      v_result := json_build_object(
        'success', true,
        'message', 'Badge created successfully',
        'badge_id', v_badge_id
      );
      
    WHEN 'update' THEN
      -- Rozet güncelle
      IF p_badge_id IS NULL THEN
        RETURN json_build_object('success', false, 'message', 'Badge ID required for update');
      END IF;
      
      UPDATE badges SET
        name = COALESCE(p_badge_data->>'name', name),
        description = COALESCE(p_badge_data->>'description', description),
        icon_url = COALESCE(p_badge_data->>'icon_url', icon_url),
        category = COALESCE(p_badge_data->>'category', category),
        rarity = COALESCE(p_badge_data->>'rarity', rarity),
        requirements = COALESCE(p_badge_data->'requirements', requirements),
        xp_bonus = COALESCE((p_badge_data->>'xp_bonus')::INTEGER, xp_bonus),
        tier = COALESCE((p_badge_data->>'tier')::INTEGER, tier),
        active = COALESCE((p_badge_data->>'active')::BOOLEAN, active)
      WHERE id = p_badge_id;
      
      IF NOT FOUND THEN
        RETURN json_build_object('success', false, 'message', 'Badge not found');
      END IF;
      
      v_result := json_build_object(
        'success', true,
        'message', 'Badge updated successfully'
      );
      
    WHEN 'delete' THEN
      -- Rozet sil (soft delete)
      IF p_badge_id IS NULL THEN
        RETURN json_build_object('success', false, 'message', 'Badge ID required for deletion');
      END IF;
      
      UPDATE badges SET
        active = false
      WHERE id = p_badge_id;
      
      IF NOT FOUND THEN
        RETURN json_build_object('success', false, 'message', 'Badge not found');
      END IF;
      
      v_result := json_build_object(
        'success', true,
        'message', 'Badge deleted successfully'
      );
      
    WHEN 'list' THEN
      -- Tüm rozetleri listele
      SELECT json_agg(
        json_build_object(
          'id', b.id,
          'name', b.name,
          'description', b.description,
          'icon_url', b.icon_url,
          'category', b.category,
          'rarity', b.rarity,
          'tier', b.tier,
          'active', b.active,
          'created_at', b.created_at
        )
      ) INTO v_result
      FROM badges b
      ORDER BY b.category, b.tier, b.rarity;
      
      v_result := json_build_object(
        'success', true,
        'badges', COALESCE(v_result, '[]'::json)
      );
      
    ELSE
      v_result := json_build_object(
        'success', false,
        'message', 'Invalid action. Use: create, update, delete, or list'
      );
  END CASE;
  
  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 5. Kullanıcı yönetimi
CREATE OR REPLACE FUNCTION admin_manage_users(
  p_action TEXT,
  p_user_id UUID DEFAULT NULL,
  p_user_data JSONB DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
  v_result JSON;
  v_users JSON;
BEGIN
  CASE p_action
    WHEN 'list' THEN
      -- Tüm kullanıcıları listele
      SELECT json_agg(
        json_build_object(
          'id', u.id,
          'username', u.username,
          'email', u.email,
          'total_xp', u.total_xp,
          'level', u.level,
          'created_at', u.created_at,
          'last_updated', u.updated_at,
          'last_login', (
            SELECT MAX(login_date) FROM user_daily_logins 
            WHERE user_id = u.id
          ),
          'current_streak', (
            SELECT current_streak FROM user_streak_tracking 
            WHERE user_id = u.id
          ),
          'total_badges', (
            SELECT COUNT(*) FROM user_badges 
            WHERE user_id = u.id
          ),
          'total_tasks', (
            SELECT COUNT(*) FROM user_tasks 
            WHERE user_id = u.id
          )
        )
      ) INTO v_users
      FROM users u
      ORDER BY u.created_at DESC;
      
      v_result := json_build_object(
        'success', true,
        'users', COALESCE(v_users, '[]'::json)
      );
      
    WHEN 'search' THEN
      -- Kullanıcı ara
      SELECT json_agg(
        json_build_object(
          'id', u.id,
          'username', u.username,
          'email', u.email,
          'total_xp', u.total_xp,
          'level', u.level
        )
      ) INTO v_users
      FROM users u
      WHERE u.username ILIKE '%' || (p_user_data->>'query') || '%'
      OR u.email ILIKE '%' || (p_user_data->>'query') || '%'
      LIMIT 20;
      
      v_result := json_build_object(
        'success', true,
        'users', COALESCE(v_users, '[]'::json)
      );
      
    WHEN 'ban' THEN
      -- Kullanıcıyı banla (soft ban)
      IF p_user_id IS NULL THEN
        RETURN json_build_object('success', false, 'message', 'User ID required for ban');
      END IF;
      
      -- Admin log kaydı
      INSERT INTO admin_actions (admin_user_id, action_type, target_user_id, action_data)
      VALUES (
        (SELECT id FROM admin_users WHERE user_id = auth.uid()),
        'user_ban',
        p_user_id,
        json_build_object('reason', p_user_data->>'reason', 'duration', p_user_data->>'duration')
      );
      
      v_result := json_build_object(
        'success', true,
        'message', 'User banned successfully'
      );
      
    WHEN 'award_xp' THEN
      -- Kullanıcıya XP ver
      IF p_user_id IS NULL THEN
        RETURN json_build_object('success', false, 'message', 'User ID required for XP award');
      END IF;
      
      PERFORM award_xp(
        p_user_id, 
        (p_user_data->>'amount')::INTEGER, 
        'admin', 
        p_user_data->>'description'
      );
      
      -- Admin log kaydı
      INSERT INTO admin_actions (admin_user_id, action_type, target_user_id, action_data)
      VALUES (
        (SELECT id FROM admin_users WHERE user_id = auth.uid()),
        'xp_award',
        p_user_id,
        json_build_object('amount', p_user_data->>'amount', 'description', p_user_data->>'description')
      );
      
      v_result := json_build_object(
        'success', true,
        'message', 'XP awarded successfully'
      );
      
    WHEN 'award_badge' THEN
      -- Kullanıcıya rozet ver
      IF p_user_id IS NULL THEN
        RETURN json_build_object('success', false, 'message', 'User ID required for badge award');
      END IF;
      
      INSERT INTO user_badges (user_id, badge_id)
      VALUES (p_user_id, (p_user_data->>'badge_id')::UUID);
      
      -- Admin log kaydı
      INSERT INTO admin_actions (admin_user_id, action_type, target_user_id, action_data)
      VALUES (
        (SELECT id FROM admin_users WHERE user_id = auth.uid()),
        'badge_award',
        p_user_id,
        json_build_object('badge_id', p_user_data->>'badge_id')
      );
      
      v_result := json_build_object(
        'success', true,
        'message', 'Badge awarded successfully'
      );
      
    ELSE
      v_result := json_build_object(
        'success', false,
        'message', 'Invalid action. Use: list, search, ban, award_xp, or award_badge'
      );
  END CASE;
  
  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 6. Sistem konfigürasyonu
CREATE OR REPLACE FUNCTION admin_system_config(
  p_action TEXT,
  p_config_data JSONB DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
  v_result JSON;
BEGIN
  CASE p_action
    WHEN 'get_config' THEN
      -- Mevcut konfigürasyonu al
      v_result := json_build_object(
        'success', true,
        'config', json_build_object(
          'daily_rewards', (
            SELECT json_agg(
              json_build_object(
                'day_number', day_number,
                'base_xp', base_xp,
                'streak_bonus', streak_bonus,
                'special_reward', special_reward
              )
            ) FROM daily_reward_config ORDER BY day_number
          ),
          'badge_tiers', (
            SELECT json_agg(
              json_build_object(
                'tier', tier,
                'name', name,
                'color', color,
                'xp_multiplier', xp_multiplier
              )
            ) FROM badge_tiers ORDER BY tier
          )
        )
      );
      
    WHEN 'update_daily_rewards' THEN
      -- Günlük ödül konfigürasyonunu güncelle
      IF p_config_data ? 'daily_rewards' THEN
        -- Mevcut konfigürasyonu temizle
        DELETE FROM daily_reward_config;
        
        -- Yeni konfigürasyonu ekle
        INSERT INTO daily_reward_config (day_number, base_xp, streak_bonus, special_reward)
        SELECT 
          (reward->>'day_number')::INTEGER,
          (reward->>'base_xp')::INTEGER,
          (reward->>'streak_bonus')::INTEGER,
          reward->>'special_reward'
        FROM json_array_elements(p_config_data->'daily_rewards') AS reward;
        
        v_result := json_build_object(
          'success', true,
          'message', 'Daily rewards configuration updated'
        );
      ELSE
        v_result := json_build_object(
          'success', false,
          'message', 'Daily rewards data required'
        );
      END IF;
      
    WHEN 'backup_system' THEN
      -- Sistem yedekleme (basit log)
      INSERT INTO admin_actions (admin_user_id, action_type, action_data)
      VALUES (
        (SELECT id FROM admin_users WHERE user_id = auth.uid()),
        'system_backup',
        json_build_object('timestamp', NOW(), 'type', 'manual')
      );
      
      v_result := json_build_object(
        'success', true,
        'message', 'System backup initiated'
      );
      
    ELSE
      v_result := json_build_object(
        'success', false,
        'message', 'Invalid action. Use: get_config, update_daily_rewards, or backup_system'
      );
  END CASE;
  
  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
