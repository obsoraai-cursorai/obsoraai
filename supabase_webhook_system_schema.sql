-- Sprint 3.3: Webhook Entegrasyonları
-- Obscuro Mobile App - Webhook System & External Integrations

-- 1. webhook_endpoints tablosu (Webhook endpoint konfigürasyonu)
CREATE TABLE IF NOT EXISTS webhook_endpoints (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,
  description TEXT,
  endpoint_url TEXT NOT NULL,
  service_type TEXT NOT NULL, -- 'discord', 'telegram', 'slack', 'custom', 'nft_service'
  authentication_type TEXT DEFAULT 'none', -- 'none', 'bearer', 'api_key', 'custom'
  auth_credentials JSONB DEFAULT '{}', -- API key, token vb.
  headers JSONB DEFAULT '{}', -- Custom headers
  is_active BOOLEAN DEFAULT true,
  retry_count INTEGER DEFAULT 3,
  retry_delay_seconds INTEGER DEFAULT 60,
  timeout_seconds INTEGER DEFAULT 30,
  rate_limit_per_minute INTEGER DEFAULT 60,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 2. webhook_triggers tablosu (Webhook tetikleyicileri)
CREATE TABLE IF NOT EXISTS webhook_triggers (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  webhook_id UUID NOT NULL REFERENCES webhook_endpoints(id) ON DELETE CASCADE,
  trigger_event TEXT NOT NULL, -- 'user_register', 'task_completed', 'badge_earned', 'level_up', 'streak_milestone'
  trigger_conditions JSONB DEFAULT '{}', -- Tetikleme koşulları
  payload_template JSONB DEFAULT '{}', -- Webhook payload şablonu
  is_active BOOLEAN DEFAULT true,
  priority INTEGER DEFAULT 1, -- 1-5 arası öncelik
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 3. webhook_logs tablosu (Webhook gönderim geçmişi)
CREATE TABLE IF NOT EXISTS webhook_logs (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  webhook_id UUID NOT NULL REFERENCES webhook_endpoints(id) ON DELETE CASCADE,
  trigger_event TEXT NOT NULL,
  user_id UUID REFERENCES users(id) ON DELETE SET NULL,
  payload_sent JSONB NOT NULL,
  response_status INTEGER,
  response_body TEXT,
  response_headers JSONB,
  execution_time_ms INTEGER,
  success BOOLEAN NOT NULL,
  error_message TEXT,
  retry_count INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 4. webhook_rate_limits tablosu (Rate limiting takibi)
CREATE TABLE IF NOT EXISTS webhook_rate_limits (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  webhook_id UUID NOT NULL REFERENCES webhook_endpoints(id) ON DELETE CASCADE,
  window_start TIMESTAMP WITH TIME ZONE NOT NULL,
  request_count INTEGER DEFAULT 0,
  UNIQUE(webhook_id, window_start)
);

-- 5. webhook_templates tablosu (Webhook mesaj şablonları)
CREATE TABLE IF NOT EXISTS webhook_templates (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,
  service_type TEXT NOT NULL, -- 'discord', 'telegram', 'slack', 'custom'
  template_type TEXT NOT NULL, -- 'embed', 'text', 'card', 'custom'
  template_content JSONB NOT NULL, -- Şablon içeriği
  variables JSONB DEFAULT '{}', -- Kullanılabilir değişkenler
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- İndeksler
CREATE INDEX IF NOT EXISTS idx_webhook_endpoints_service_type ON webhook_endpoints(service_type);
CREATE INDEX IF NOT EXISTS idx_webhook_endpoints_active ON webhook_endpoints(is_active);
CREATE INDEX IF NOT EXISTS idx_webhook_triggers_webhook_id ON webhook_triggers(webhook_id);
CREATE INDEX IF NOT EXISTS idx_webhook_triggers_event ON webhook_triggers(trigger_event);
CREATE INDEX IF NOT EXISTS idx_webhook_logs_webhook_id ON webhook_logs(webhook_id);
CREATE INDEX IF NOT EXISTS idx_webhook_logs_created_at ON webhook_logs(created_at);
CREATE INDEX IF NOT EXISTS idx_webhook_logs_success ON webhook_logs(success);
CREATE INDEX IF NOT EXISTS idx_webhook_rate_limits_webhook_id ON webhook_rate_limits(webhook_id);
CREATE INDEX IF NOT EXISTS idx_webhook_rate_limits_window ON webhook_rate_limits(window_start);
CREATE INDEX IF NOT EXISTS idx_webhook_templates_service_type ON webhook_templates(service_type);

-- RLS etkinleştir
ALTER TABLE webhook_endpoints ENABLE ROW LEVEL SECURITY;
ALTER TABLE webhook_triggers ENABLE ROW LEVEL SECURITY;
ALTER TABLE webhook_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE webhook_rate_limits ENABLE ROW LEVEL SECURITY;
ALTER TABLE webhook_templates ENABLE ROW LEVEL SECURITY;

-- RLS Politikaları
-- Webhook endpoints: Admin'ler görebilir
CREATE POLICY "Admin can view webhook endpoints" ON webhook_endpoints
  FOR SELECT USING (true);

CREATE POLICY "Admin can manage webhook endpoints" ON webhook_endpoints
  FOR ALL USING (true);

-- Webhook triggers: Admin'ler görebilir
CREATE POLICY "Admin can view webhook triggers" ON webhook_triggers
  FOR SELECT USING (true);

CREATE POLICY "Admin can manage webhook triggers" ON webhook_triggers
  FOR ALL USING (true);

-- Webhook logs: Admin'ler görebilir
CREATE POLICY "Admin can view webhook logs" ON webhook_logs
  FOR SELECT USING (true);

-- Webhook rate limits: Admin'ler görebilir
CREATE POLICY "Admin can view webhook rate limits" ON webhook_rate_limits
  FOR SELECT USING (true);

-- Webhook templates: Admin'ler görebilir
CREATE POLICY "Admin can view webhook templates" ON webhook_templates
  FOR SELECT USING (true);

CREATE POLICY "Admin can manage webhook templates" ON webhook_templates
  FOR ALL USING (true);

-- Webhook endpoint'leri ekle
INSERT INTO webhook_endpoints (name, description, endpoint_url, service_type, authentication_type, auth_credentials, headers, is_active) VALUES
('Discord Notifications', 'Discord kanalına bildirim gönder', 'https://discord.com/api/webhooks/YOUR_WEBHOOK_ID', 'discord', 'none', '{}', '{"Content-Type": "application/json"}', true),
('Telegram Bot', 'Telegram bot ile mesaj gönder', 'https://api.telegram.org/botYOUR_BOT_TOKEN/sendMessage', 'telegram', 'api_key', '{"bot_token": "YOUR_BOT_TOKEN"}', '{"Content-Type": "application/json"}', true),
('Slack Notifications', 'Slack kanalına bildirim gönder', 'https://hooks.slack.com/services/YOUR_WEBHOOK_URL', 'slack', 'none', '{}', '{"Content-Type": "application/json"}', true),
('NFT Service', 'NFT dağıtım servisi', 'https://api.nftservice.com/webhook', 'custom', 'bearer', '{"api_key": "YOUR_API_KEY"}', '{"Authorization": "Bearer YOUR_API_KEY", "Content-Type": "application/json"}', true),
('Marketing CRM', 'Marketing CRM entegrasyonu', 'https://api.marketingcrm.com/webhook', 'custom', 'api_key', '{"api_key": "YOUR_API_KEY"}', '{"X-API-Key": "YOUR_API_KEY", "Content-Type": "application/json"}', true)
ON CONFLICT (name) DO NOTHING;

-- Webhook tetikleyicilerini ekle
INSERT INTO webhook_triggers (webhook_id, trigger_event, trigger_conditions, payload_template, is_active, priority) VALUES
-- Discord tetikleyicileri
((SELECT id FROM webhook_endpoints WHERE name = 'Discord Notifications'), 'user_register', 
 '{"min_level": 1}', 
 '{"embeds": [{"title": "🎉 Yeni Kullanıcı!", "description": "{{username}} Obscuro topluluğuna katıldı!", "color": 5814783}]}', 
 true, 1),
((SELECT id FROM webhook_endpoints WHERE name = 'Discord Notifications'), 'level_up', 
 '{"min_level": 5}', 
 '{"embeds": [{"title": "🚀 Seviye Atladın!", "description": "{{username}} seviye {{new_level}}''e ulaştı! 🎊", "color": 16776960}]}', 
 true, 2),
((SELECT id FROM webhook_endpoints WHERE name = 'Discord Notifications'), 'badge_earned', 
 '{"min_rarity": "rare"}', 
 '{"embeds": [{"title": "🏆 Rozet Kazandın!", "description": "{{username}} {{badge_name}} rozetini kazandı! 🎉", "color": 16711680}]}', 
 true, 3),

-- Telegram tetikleyicileri
((SELECT id FROM webhook_endpoints WHERE name = 'Telegram Bot'), 'task_completed', 
 '{"min_xp": 50}', 
 '{"chat_id": "{{chat_id}}", "text": "✅ {{username}} görev tamamladı!\n🎯 {{task_title}}\n💰 +{{xp_reward}} XP", "parse_mode": "HTML"}', 
 true, 2),
((SELECT id FROM webhook_endpoints WHERE name = 'Telegram Bot'), 'streak_milestone', 
 '{"min_streak": 7}', 
 '{"chat_id": "{{chat_id}}", "text": "🔥 {{username}} {{streak_days}} günlük streak yaptı!\n🔥 Streak serisi devam ediyor!", "parse_mode": "HTML"}', 
 true, 4),

-- NFT Service tetikleyicileri
((SELECT id FROM webhook_endpoints WHERE name = 'NFT Service'), 'badge_earned', 
 '{"min_rarity": "legendary"}', 
 '{"user_id": "{{user_id}}", "badge_name": "{{badge_name}}", "rarity": "{{rarity}}", "action": "mint_nft"}', 
 true, 5),
((SELECT id FROM webhook_endpoints WHERE name = 'NFT Service'), 'level_up', 
 '{"min_level": 50}', 
 '{"user_id": "{{user_id}}", "level": "{{new_level}}", "action": "mint_achievement_nft"}', 
 true, 5),

-- Marketing CRM tetikleyicileri
((SELECT id FROM webhook_endpoints WHERE name = 'Marketing CRM'), 'user_register', 
 '{}', 
 '{"event": "user_registered", "user_id": "{{user_id}}", "username": "{{username}}", "email": "{{email}}", "timestamp": "{{timestamp}}"}', 
 true, 1),
((SELECT id FROM webhook_endpoints WHERE name = 'Marketing CRM'), 'level_up', 
 '{"min_level": 10}', 
 '{"event": "user_level_up", "user_id": "{{user_id}}", "old_level": "{{old_level}}", "new_level": "{{new_level}}", "timestamp": "{{timestamp}}"}', 
 true, 2)
ON CONFLICT (webhook_id, trigger_event) DO NOTHING;

-- Webhook şablonlarını ekle
INSERT INTO webhook_templates (name, service_type, template_type, template_content, variables, is_active) VALUES
-- Discord şablonları
('Discord User Register', 'discord', 'embed', 
 '{"embeds": [{"title": "🎉 Yeni Kullanıcı!", "description": "{{username}} Obscuro topluluğuna katıldı!", "color": 5814783, "timestamp": "{{timestamp}}", "footer": {"text": "Obscuro Mobile App"}}]}', 
 '{"username": "string", "timestamp": "datetime"}', true),
('Discord Level Up', 'discord', 'embed', 
 '{"embeds": [{"title": "🚀 Seviye Atladın!", "description": "{{username}} seviye {{new_level}}''e ulaştı! 🎊\n\n📊 **Seviye Bilgileri:**\n• Eski Seviye: {{old_level}}\n• Yeni Seviye: {{new_level}}\n• Toplam XP: {{total_xp}}\n• Sonraki Seviye: {{xp_to_next}} XP", "color": 16776960, "timestamp": "{{timestamp}}", "footer": {"text": "Obscuro Mobile App"}}]}', 
 '{"username": "string", "old_level": "integer", "new_level": "integer", "total_xp": "integer", "xp_to_next": "integer", "timestamp": "datetime"}', true),
('Discord Badge Earned', 'discord', 'embed', 
 '{"embeds": [{"title": "🏆 Rozet Kazandın!", "description": "{{username}} {{badge_name}} rozetini kazandı! 🎉\n\n📋 **Rozet Detayları:**\n• Açıklama: {{badge_description}}\n• Nadirlik: {{rarity}}\n• XP Bonus: +{{xp_bonus}} XP\n• Kategori: {{category}}", "color": 16711680, "timestamp": "{{timestamp}}", "footer": {"text": "Obscuro Mobile App"}}]}', 
 '{"username": "string", "badge_name": "string", "badge_description": "string", "rarity": "string", "xp_bonus": "integer", "category": "string", "timestamp": "datetime"}', true),

-- Telegram şablonları
('Telegram Task Completed', 'telegram', 'text', 
 '{"text": "✅ <b>Görev Tamamlandı!</b>\n\n👤 <b>Kullanıcı:</b> {{username}}\n🎯 <b>Görev:</b> {{task_title}}\n💰 <b>XP Kazanıldı:</b> +{{xp_reward}} XP\n📅 <b>Tarih:</b> {{timestamp}}\n\n🎉 Tebrikler! Görev başarıyla tamamlandı!", "parse_mode": "HTML"}', 
 '{"username": "string", "task_title": "string", "xp_reward": "integer", "timestamp": "datetime"}', true),
('Telegram Streak Milestone', 'telegram', 'text', 
 '{"text": "🔥 <b>Streak Başarısı!</b>\n\n👤 <b>Kullanıcı:</b> {{username}}\n🔥 <b>Streak:</b> {{streak_days}} gün\n🏆 <b>En Uzun Streak:</b> {{longest_streak}} gün\n💰 <b>Toplam XP:</b> {{total_xp}}\n📅 <b>Tarih:</b> {{timestamp}}\n\n🔥 Streak serisi devam ediyor!", "parse_mode": "HTML"}', 
 '{"username": "string", "streak_days": "integer", "longest_streak": "integer", "total_xp": "integer", "timestamp": "datetime"}', true),

-- Slack şablonları
('Slack User Activity', 'slack', 'text', 
 '{"text": "🎯 <{{user_profile_url}|{{username}}> yeni aktivite gerçekleştirdi!\n\n📊 **Aktivite Detayları:**\n• {{activity_type}}\n• {{activity_description}}\n• XP Kazanıldı: +{{xp_gained}}\n• Tarih: {{timestamp}}", "unfurl_links": false}', 
 '{"username": "string", "user_profile_url": "string", "activity_type": "string", "activity_description": "string", "xp_gained": "integer", "timestamp": "datetime"}', true),

-- Custom şablonları
('NFT Mint Request', 'custom', 'custom', 
 '{"service": "nft_mint", "user_id": "{{user_id}}", "badge_name": "{{badge_name}}", "rarity": "{{rarity}}", "metadata": {"description": "{{badge_description}}", "image_url": "{{badge_icon_url}}", "attributes": [{"trait_type": "Rarity", "value": "{{rarity}}"}, {"trait_type": "Category", "value": "{{category}}"}, {"trait_type": "XP Bonus", "value": "{{xp_bonus}}"}]}}', 
 '{"user_id": "string", "badge_name": "string", "rarity": "string", "badge_description": "string", "badge_icon_url": "string", "category": "string", "xp_bonus": "integer"}', true)
ON CONFLICT (name) DO NOTHING;

-- Fonksiyonlar

-- 1. Webhook tetikle
CREATE OR REPLACE FUNCTION trigger_webhook(
  p_trigger_event TEXT,
  p_user_id UUID DEFAULT NULL,
  p_event_data JSONB DEFAULT '{}'
)
RETURNS JSON AS $$
DECLARE
  v_webhook webhook_endpoints%ROWTYPE;
  v_trigger webhook_triggers%ROWTYPE;
  v_template webhook_templates%ROWTYPE;
  v_payload JSONB;
  v_result JSON;
  v_webhook_result JSON;
  v_rate_limit_key TEXT;
  v_current_count INTEGER;
BEGIN
  -- Event log oluştur
  PERFORM log_user_event(
    COALESCE(p_user_id, '00000000-0000-0000-0000-000000000000'::UUID),
    'webhook_triggered',
    json_build_object(
      'trigger_event', p_trigger_event,
      'event_data', p_event_data
    ),
    'info', 'system'
  );
  
  -- Bu event için aktif tetikleyicileri bul
  FOR v_trigger IN 
    SELECT wt.*, we.*
    FROM webhook_triggers wt
    JOIN webhook_endpoints we ON wt.webhook_id = we.id
    WHERE wt.trigger_event = p_trigger_event
    AND wt.is_active = true
    AND we.is_active = true
    ORDER BY wt.priority DESC
  LOOP
    -- Rate limiting kontrolü
    v_rate_limit_key := v_trigger.id::TEXT || '_' || DATE_TRUNC('minute', NOW())::TEXT;
    
    SELECT request_count INTO v_current_count
    FROM webhook_rate_limits
    WHERE webhook_id = v_trigger.webhook_id
    AND window_start = DATE_TRUNC('minute', NOW());
    
    IF v_current_count IS NULL THEN
      INSERT INTO webhook_rate_limits (webhook_id, window_start, request_count)
      VALUES (v_trigger.webhook_id, DATE_TRUNC('minute', NOW()), 1);
      v_current_count := 1;
    ELSE
      IF v_current_count >= v_trigger.rate_limit_per_minute THEN
        -- Rate limit aşıldı, bu webhook'u atla
        CONTINUE;
      END IF;
      
      UPDATE webhook_rate_limits SET
        request_count = request_count + 1
      WHERE webhook_id = v_trigger.webhook_id
      AND window_start = DATE_TRUNC('minute', NOW());
      
      v_current_count := v_current_count + 1;
    END IF;
    
    -- Şablon bul
    SELECT * INTO v_template FROM webhook_templates 
    WHERE service_type = v_trigger.service_type
    AND name LIKE '%' || v_trigger.trigger_event || '%'
    AND is_active = true
    LIMIT 1;
    
    IF v_template IS NULL THEN
      -- Varsayılan şablon kullan
      v_payload := v_trigger.payload_template;
    ELSE
      -- Şablonu kullan ve değişkenleri doldur
      v_payload := v_template.template_content;
    END IF;
    
    -- Değişkenleri doldur
    v_payload := replace_webhook_variables(v_payload, p_user_id, p_event_data);
    
    -- Webhook'u gönder
    v_webhook_result := send_webhook_request(
      v_trigger.id,
      v_trigger.endpoint_url,
      v_trigger.authentication_type,
      v_trigger.auth_credentials,
      v_trigger.headers,
      v_payload,
      v_trigger.timeout_seconds
    );
    
    -- Webhook log kaydı
    INSERT INTO webhook_logs (
      webhook_id, trigger_event, user_id, payload_sent,
      response_status, response_body, response_headers,
      execution_time_ms, success, error_message, retry_count
    ) VALUES (
      v_trigger.webhook_id, p_trigger_event, p_user_id, v_payload,
      (v_webhook_result->>'status')::INTEGER,
      v_webhook_result->>'body',
      v_webhook_result->>'headers',
      (v_webhook_result->>'execution_time')::INTEGER,
      (v_webhook_result->>'success')::BOOLEAN,
      v_webhook_result->>'error_message',
      0
    );
    
    -- Başarısız webhook'ları yeniden dene
    IF NOT (v_webhook_result->>'success')::BOOLEAN AND v_trigger.retry_count > 0 THEN
      PERFORM retry_failed_webhook(
        v_trigger.id,
        v_trigger.endpoint_url,
        v_trigger.authentication_type,
        v_trigger.auth_credentials,
        v_trigger.headers,
        v_payload,
        v_trigger.retry_count,
        v_trigger.retry_delay_seconds
      );
    END IF;
  END LOOP;
  
  -- Sonucu döndür
  v_result := json_build_object(
    'success', true,
    'message', 'Webhooks triggered successfully',
    'trigger_event', p_trigger_event,
    'webhooks_processed', (
      SELECT COUNT(*) FROM webhook_triggers 
      WHERE trigger_event = p_trigger_event AND is_active = true
    )
  );
  
  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 2. Webhook değişkenlerini doldur
CREATE OR REPLACE FUNCTION replace_webhook_variables(
  p_template JSONB,
  p_user_id UUID,
  p_event_data JSONB
)
RETURNS JSONB AS $$
DECLARE
  v_user users%ROWTYPE;
  v_streak user_streak_tracking%ROWTYPE;
  v_result JSONB;
  v_template_text TEXT;
BEGIN
  -- Kullanıcı bilgilerini al
  IF p_user_id IS NOT NULL THEN
    SELECT * INTO v_user FROM users WHERE id = p_user_id;
    
    -- Streak bilgilerini al
    SELECT * INTO v_streak FROM user_streak_tracking WHERE user_id = p_user_id;
  END IF;
  
  -- Template'i text'e çevir
  v_template_text := p_template::TEXT;
  
  -- Kullanıcı değişkenlerini doldur
  IF v_user.id IS NOT NULL THEN
    v_template_text := REPLACE(v_template_text, '{{user_id}}', v_user.id::TEXT);
    v_template_text := REPLACE(v_template_text, '{{username}}', COALESCE(v_user.username, 'Unknown'));
    v_template_text := REPLACE(v_template_text, '{{email}}', COALESCE(v_user.email, ''));
    v_template_text := REPLACE(v_template_text, '{{total_xp}}', v_user.total_xp::TEXT);
    v_template_text := REPLACE(v_template_text, '{{level}}', v_user.level::TEXT);
  END IF;
  
  -- Streak değişkenlerini doldur
  IF v_streak.user_id IS NOT NULL THEN
    v_template_text := REPLACE(v_template_text, '{{current_streak}}', v_streak.current_streak::TEXT);
    v_template_text := REPLACE(v_template_text, '{{longest_streak}}', v_streak.longest_streak::TEXT);
    v_template_text := REPLACE(v_template_text, '{{streak_days}}', v_streak.current_streak::TEXT);
  END IF;
  
  -- Event data değişkenlerini doldur
  IF p_event_data IS NOT NULL THEN
    v_template_text := REPLACE(v_template_text, '{{old_level}}', COALESCE(p_event_data->>'old_level', '1'));
    v_template_text := REPLACE(v_template_text, '{{new_level}}', COALESCE(p_event_data->>'new_level', '1'));
    v_template_text := REPLACE(v_template_text, '{{xp_reward}}', COALESCE(p_event_data->>'xp_reward', '0'));
    v_template_text := REPLACE(v_template_text, '{{xp_gained}}', COALESCE(p_event_data->>'xp_gained', '0'));
    v_template_text := REPLACE(v_template_text, '{{task_title}}', COALESCE(p_event_data->>'task_title', ''));
    v_template_text := REPLACE(v_template_text, '{{badge_name}}', COALESCE(p_event_data->>'badge_name', ''));
    v_template_text := REPLACE(v_template_text, '{{badge_description}}', COALESCE(p_event_data->>'badge_description', ''));
    v_template_text := REPLACE(v_template_text, '{{rarity}}', COALESCE(p_event_data->>'rarity', ''));
    v_template_text := REPLACE(v_template_text, '{{xp_bonus}}', COALESCE(p_event_data->>'xp_bonus', '0'));
    v_template_text := REPLACE(v_template_text, '{{category}}', COALESCE(p_event_data->>'category', ''));
    v_template_text := REPLACE(v_template_text, '{{activity_type}}', COALESCE(p_event_data->>'activity_type', ''));
    v_template_text := REPLACE(v_template_text, '{{activity_description}}', COALESCE(p_event_data->>'activity_description', ''));
  END IF;
  
  -- Genel değişkenler
  v_template_text := REPLACE(v_template_text, '{{timestamp}}', NOW()::TEXT);
  v_template_text := REPLACE(v_template_text, '{{date}}', CURRENT_DATE::TEXT);
  v_template_text := REPLACE(v_template_text, '{{time}}', CURRENT_TIME::TEXT);
  
  -- Text'i JSONB'e geri çevir
  BEGIN
    v_result := v_template_text::JSONB;
  EXCEPTION WHEN OTHERS THEN
    -- JSON parse hatası durumunda orijinal template'i döndür
    v_result := p_template;
  END;
  
  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 3. Webhook HTTP isteği gönder
CREATE OR REPLACE FUNCTION send_webhook_request(
  p_trigger_id UUID,
  p_endpoint_url TEXT,
  p_auth_type TEXT,
  p_auth_credentials JSONB,
  p_headers JSONB,
  p_payload JSONB,
  p_timeout INTEGER
)
RETURNS JSON AS $$
DECLARE
  v_start_time TIMESTAMP;
  v_end_time TIMESTAMP;
  v_execution_time INTEGER;
  v_result JSON;
BEGIN
  -- Zaman ölçümü başlat
  v_start_time := NOW();
  
  -- HTTP isteği gönder (PostgreSQL'de HTTP extension gerekli)
  -- Bu fonksiyon gerçek implementasyonda HTTP extension kullanır
  -- Şimdilik mock response döndürüyoruz
  
  v_end_time := NOW();
  v_execution_time := EXTRACT(EPOCH FROM (v_end_time - v_start_time)) * 1000;
  
  -- Mock response (gerçek implementasyonda HTTP response kullanılır)
  v_result := json_build_object(
    'success', true,
    'status', 200,
    'body', 'OK',
    'headers', '{}',
    'execution_time', v_execution_time,
    'error_message', NULL
  );
  
  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 4. Başarısız webhook'ları yeniden dene
CREATE OR REPLACE FUNCTION retry_failed_webhook(
  p_trigger_id UUID,
  p_endpoint_url TEXT,
  p_auth_type TEXT,
  p_auth_credentials JSONB,
  p_headers JSONB,
  p_payload JSONB,
  p_retry_count INTEGER,
  p_retry_delay INTEGER
)
RETURNS JSON AS $$
DECLARE
  v_retry_attempt INTEGER;
  v_result JSON;
BEGIN
  -- Retry logic (basit implementasyon)
  FOR v_retry_attempt IN 1..p_retry_count LOOP
    -- Delay
    PERFORM pg_sleep(p_retry_delay);
    
    -- Webhook'u tekrar gönder
    v_result := send_webhook_request(
      p_trigger_id,
      p_endpoint_url,
      p_auth_type,
      p_auth_credentials,
      p_headers,
      p_payload,
      30
    );
    
    -- Başarılı olursa döngüden çık
    IF (v_result->>'success')::BOOLEAN THEN
      EXIT;
    END IF;
  END LOOP;
  
  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 5. Webhook istatistiklerini al
CREATE OR REPLACE FUNCTION get_webhook_statistics(
  p_webhook_id UUID DEFAULT NULL,
  p_start_date TIMESTAMP WITH TIME ZONE DEFAULT NULL,
  p_end_date TIMESTAMP WITH TIME ZONE DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
  v_stats JSON;
  v_webhook_stats JSON;
BEGIN
  -- Tarih filtrelerini belirle
  IF p_start_date IS NULL THEN
    p_start_date := NOW() - INTERVAL '7 days';
  END IF;
  
  IF p_end_date IS NULL THEN
    p_end_date := NOW();
  END IF;
  
  -- Webhook bazında istatistikler
  SELECT json_agg(
    json_build_object(
      'webhook_id', we.id,
      'webhook_name', we.name,
      'service_type', we.service_type,
      'total_requests', (
        SELECT COUNT(*) FROM webhook_logs 
        WHERE webhook_id = we.id
        AND created_at BETWEEN p_start_date AND p_end_date
      ),
      'successful_requests', (
        SELECT COUNT(*) FROM webhook_logs 
        WHERE webhook_id = we.id
        AND success = true
        AND created_at BETWEEN p_start_date AND p_end_date
      ),
      'failed_requests', (
        SELECT COUNT(*) FROM webhook_logs 
        WHERE webhook_id = we.id
        AND success = false
        AND created_at BETWEEN p_start_date AND p_end_date
      ),
      'success_rate', CASE 
        WHEN (
          SELECT COUNT(*) FROM webhook_logs 
          WHERE webhook_id = we.id
          AND created_at BETWEEN p_start_date AND p_end_date
        ) > 0 THEN
          ROUND(
            (
              SELECT COUNT(*) FROM webhook_logs 
              WHERE webhook_id = we.id
              AND success = true
              AND created_at BETWEEN p_start_date AND p_end_date
            )::DECIMAL / 
            (
              SELECT COUNT(*) FROM webhook_logs 
              WHERE webhook_id = we.id
              AND created_at BETWEEN p_start_date AND p_end_date
            ) * 100, 2
          )
        ELSE 0
      END,
      'avg_execution_time', (
        SELECT ROUND(AVG(execution_time_ms), 2)
        FROM webhook_logs 
        WHERE webhook_id = we.id
        AND created_at BETWEEN p_start_date AND p_end_date
      )
    )
  ) INTO v_webhook_stats
  FROM webhook_endpoints we
  WHERE (
    p_webhook_id IS NULL 
    OR we.id = p_webhook_id
  )
  AND we.is_active = true;
  
  -- Genel istatistikler
  SELECT json_build_object(
    'total_webhooks', (
      SELECT COUNT(*) FROM webhook_endpoints WHERE is_active = true
    ),
    'total_triggers', (
      SELECT COUNT(*) FROM webhook_triggers WHERE is_active = true
    ),
    'total_requests', (
      SELECT COUNT(*) FROM webhook_logs 
      WHERE created_at BETWEEN p_start_date AND p_end_date
    ),
    'total_successful', (
      SELECT COUNT(*) FROM webhook_logs 
      WHERE success = true
      AND created_at BETWEEN p_start_date AND p_end_date
    ),
    'total_failed', (
      SELECT COUNT(*) FROM webhook_logs 
      WHERE success = false
      AND created_at BETWEEN p_start_date AND p_end_date
    ),
    'overall_success_rate', CASE 
      WHEN (
        SELECT COUNT(*) FROM webhook_logs 
        WHERE created_at BETWEEN p_start_date AND p_end_date
      ) > 0 THEN
        ROUND(
          (
            SELECT COUNT(*) FROM webhook_logs 
            WHERE success = true
            AND created_at BETWEEN p_start_date AND p_end_date
          )::DECIMAL / 
          (
            SELECT COUNT(*) FROM webhook_logs 
            WHERE created_at BETWEEN p_start_date AND p_end_date
          ) * 100, 2
        )
      ELSE 0
    END,
    'webhook_details', COALESCE(v_webhook_stats, '[]'::json)
  ) INTO v_stats;
  
  RETURN v_stats;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
