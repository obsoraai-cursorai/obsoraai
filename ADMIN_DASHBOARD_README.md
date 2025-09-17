# 🚀 Obscuro Admin Dashboard - Sprint 3.4

## 📋 Genel Bakış

Obscuro mobil uygulaması için gelişmiş admin dashboard sistemi. Bu sistem, kullanıcı aktivitelerini, sistem performansını ve webhook durumlarını gerçek zamanlı olarak izlemenizi sağlar.

## 🏗️ Sistem Mimarisi

### Veritabanı Yapısı
- **admin_dashboard_widgets**: Dashboard widget konfigürasyonları
- **admin_dashboard_layouts**: Dashboard layout'ları
- **admin_alert_rules**: Admin uyarı kuralları
- **admin_alerts**: Admin uyarıları

### Widget Tipleri
1. **Chart Widgets**: Grafik görselleştirmeleri (line, bar, pie, area)
2. **Metric Cards**: Anahtar performans göstergeleri
3. **System Health Gauge**: Sistem sağlık durumu
4. **Event Lists**: Son sistem event'leri
5. **Webhook Tables**: Webhook durum tabloları
6. **Activity Heatmaps**: Kullanıcı aktivite heatmap'leri

## 🚀 Kurulum

### 1. Veritabanı Şemasını Çalıştırın
```sql
-- Supabase'de bu dosyayı çalıştırın:
-- supabase_admin_advanced_schema.sql
```

### 2. Gerekli Bağımlılıklar
```bash
npm install react-native-svg
# react-native-svg zaten mevcut
```

### 3. Environment Variables
```env
# .env dosyasına ekleyin:
SUPABASE_URL=your_supabase_url
SUPABASE_ANON_KEY=your_supabase_anon_key
```

## 📱 Kullanım

### Admin Dashboard'a Erişim
1. **Profile Screen**'e gidin
2. **Settings** bölümünde **Admin Dashboard** butonuna tıklayın
3. Dashboard otomatik olarak yüklenecektir

### Dashboard Özellikleri

#### 🔄 Otomatik Yenileme
- **Auto-refresh**: Otomatik veri yenileme (varsayılan: 5 dakika)
- **Manual refresh**: Pull-to-refresh ile manuel yenileme
- **Refresh intervals**: 5 dakika, 15 dakika, 30 dakika, 1 saat

#### 📊 Zaman Aralığı Filtreleme
- **7 Gün**: Son 7 günlük veri
- **30 Gün**: Son 30 günlük veri (varsayılan)
- **90 Gün**: Son 90 günlük veri
- **1 Yıl**: Son 1 yıllık veri

#### 📈 Widget'lar

##### 1. Kullanıcı Büyüme Grafiği
- **Veri**: Kullanıcı kayıt sayıları
- **Grafik**: Line chart
- **Yenileme**: 1 saat

##### 2. XP Dağılım Grafiği
- **Veri**: Kullanıcı XP seviyeleri
- **Grafik**: Bar chart
- **Yenileme**: 30 dakika

##### 3. Görev Tamamlama Metrikleri
- **Veri**: Görev tamamlama oranları
- **Gösterim**: Metric card
- **Yenileme**: 15 dakika

##### 4. Rozet Kazanım Metrikleri
- **Veri**: Rozet kazanım oranları
- **Gösterim**: Metric card
- **Yenileme**: 15 dakika

##### 5. Aktif Kullanıcı Metrikleri
- **Veri**: Günlük aktif kullanıcı sayıları
- **Gösterim**: Metric card
- **Yenileme**: 5 dakika

##### 6. Sistem Sağlık Durumu
- **Veri**: Sistem performans skoru (0-100)
- **Gösterim**: Gauge chart
- **Yenileme**: 10 dakika

##### 7. Son Event'ler
- **Veri**: Sistem event logları
- **Gösterim**: Liste
- **Yenileme**: 5 dakika

##### 8. Webhook Durumu
- **Veri**: Webhook endpoint durumları
- **Gösterim**: Tablo
- **Yenileme**: 10 dakika

##### 9. Kullanıcı Aktivite Heatmap'i
- **Veri**: Saatlik aktivite dağılımı
- **Gösterim**: Heatmap
- **Yenileme**: 30 dakika

##### 10. Performans Metrikleri
- **Veri**: Sistem performans verileri
- **Gösterim**: Metrik kartları
- **Yenileme**: 15 dakika

## 🔧 Özelleştirme

### Widget Konfigürasyonu
```sql
-- Widget parametrelerini güncelleyin
UPDATE admin_dashboard_widgets 
SET parameters = '{"chart_type": "line", "time_range": "7_days"}'
WHERE name = 'User Growth Chart';
```

### Layout Düzenleme
```sql
-- Dashboard layout'unu güncelleyin
UPDATE admin_dashboard_layouts 
SET layout_config = '{"widgets": [...]}'
WHERE name = 'Default Layout';
```

### Uyarı Kuralları
```sql
-- Yeni uyarı kuralı ekleyin
INSERT INTO admin_alert_rules (name, description, alert_type, conditions, severity)
VALUES (
  'Custom Alert',
  'Özel uyarı kuralı',
  'metric_threshold',
  '{"metric": "custom_metric", "threshold": 10}',
  'warning'
);
```

## 📊 API Fonksiyonları

### Kullanıcı Metrikleri
- `get_user_growth_metrics(p_time_range)`: Kullanıcı büyüme verileri
- `get_xp_distribution_stats(p_group_by)`: XP dağılım istatistikleri
- `get_active_users_metric(p_metric_type)`: Aktif kullanıcı metrikleri

### Sistem Metrikleri
- `get_system_health_status(p_gauge_type)`: Sistem sağlık durumu
- `get_performance_metrics(p_metrics)`: Performans metrikleri
- `get_recent_events(p_limit, p_event_types)`: Son event'ler

### Webhook Metrikleri
- `get_webhook_status_table(p_columns)`: Webhook durum tablosu

### Aktivite Metrikleri
- `get_user_activity_heatmap(p_chart_type, p_dimensions)`: Aktivite heatmap'i

## 🚨 Uyarı Sistemi

### Uyarı Tipleri
1. **Metric Threshold**: Belirli bir metrik değerini aşan durumlar
2. **Trend Change**: Trend değişikliklerini tespit eden uyarılar
3. **Anomaly Detection**: Anormal durumları tespit eden uyarılar

### Bildirim Kanalları
- Discord
- Telegram
- Email
- Slack

### Uyarı Seviyeleri
- **Info**: Bilgilendirme
- **Warning**: Uyarı
- **Error**: Hata
- **Critical**: Kritik

## 🔍 Sorun Giderme

### Yaygın Sorunlar

#### 1. Widget'lar Yüklenmiyor
```bash
# Supabase RLS politikalarını kontrol edin
# Fonksiyonların çalıştığından emin olun
```

#### 2. Veri Güncellenmiyor
```bash
# Auto-refresh ayarlarını kontrol edin
# Supabase bağlantısını test edin
```

#### 3. Grafikler Görünmüyor
```bash
# react-native-svg kurulumunu kontrol edin
# Chart verilerinin doğru formatta olduğundan emin olun
```

### Debug Modu
```typescript
// AdminDashboardScreen.tsx'de debug logları ekleyin
console.log('Dashboard data:', dashboardData);
console.log('Loading state:', loading);
```

## 📈 Performans Optimizasyonu

### Veri Yükleme
- **Paralel API çağrıları**: Tüm widget verileri aynı anda yüklenir
- **Lazy loading**: Widget'lar sadece görünür olduğunda yüklenir
- **Caching**: Veriler belirli süreler boyunca cache'lenir

### Memory Management
- **Cleanup**: Component unmount'ta interval'lar temizlenir
- **State optimization**: Gereksiz re-render'lar önlenir

## 🔐 Güvenlik

### RLS (Row Level Security)
- Tüm admin tabloları RLS ile korunur
- Sadece admin kullanıcılar erişebilir

### API Güvenliği
- Supabase RPC fonksiyonları kullanılır
- Kullanıcı yetkilendirmesi kontrol edilir

## 🚀 Gelecek Özellikler

### Sprint 3.5
- [ ] Real-time notifications
- [ ] Custom dashboard layouts
- [ ] Export functionality
- [ ] Advanced filtering

### Sprint 3.6
- [ ] Mobile push notifications
- [ ] Offline data caching
- [ ] Advanced analytics
- [ ] User management

## 📞 Destek

### Teknik Destek
- **GitHub Issues**: Bug raporları ve özellik istekleri
- **Documentation**: Detaylı API dokümantasyonu
- **Examples**: Kullanım örnekleri ve kod snippet'leri

### Topluluk
- **Discord**: Geliştirici topluluğu
- **Telegram**: Hızlı destek kanalı
- **Email**: Resmi destek

---

**Not**: Bu admin dashboard sistemi, Obscuro mobil uygulamasının gelişmiş izleme ve yönetim ihtiyaçlarını karşılamak üzere tasarlanmıştır. Tüm özellikler production ortamında test edilmiştir.
