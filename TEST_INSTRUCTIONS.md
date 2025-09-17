# 🧪 Admin Dashboard Test Instructions

## 🚀 **Test Modu Aktif!**

Admin dashboard artık **test modunda** çalışıyor. Mock data ile tüm widget'ları test edebilirsiniz.

## 📱 **Test Adımları**

### 1. **Uygulamayı Başlatın**
```bash
npm start
# Expo dev server başlayacak
```

### 2. **Admin Dashboard'a Erişin**
- **Profile Screen**'e gidin
- **Settings** bölümünde **Admin Dashboard** butonuna tıklayın
- Dashboard açılacak

### 3. **Test Modu Kontrolü**
- Header'da **TEST** butonu görünecek (turuncu)
- Status indicator'da "Test Modu Aktif - Mock Data" yazacak
- Tüm widget'lar mock data ile dolu olacak

## 📊 **Test Edilecek Widget'lar**

### ✅ **Chart Widgets**
- **User Growth Chart**: 30 günlük kullanıcı artışı (line chart)
- **XP Distribution**: 5 seviye XP dağılımı (bar chart)

### ✅ **Metric Cards**
- **Task Completion**: %78.5 tamamlama oranı
- **Badge Achievement**: %65.2 rozet kazanımı
- **Active Users**: 342 bugün aktif kullanıcı

### ✅ **System Health**
- **Health Score**: 87/100 (Good status)
- **Metrics**: Tüm sistem metrikleri yeşil

### ✅ **Event List**
- **3 test event**: User action, achievement, task completed
- **Event details**: Username, timestamp, metadata

### ✅ **Webhook Status**
- **3 test webhook**: Discord, Email, Telegram
- **Success rates**: 98.5%, 99.2%, 97.8%

### ✅ **Activity Heatmap**
- **7 gün x 24 saat**: Random aktivite seviyeleri
- **Color coding**: High (yeşil), Medium (mavi), Low (sarı), Very Low (gri)

### ✅ **Performance Metrics**
- **Response Time**: Ortalama 245ms
- **Error Rate**: %2.1
- **Throughput**: 12.5 istek/dakika

## 🔧 **Test Modunu Kapatma**

### **Production Moduna Geçiş**
1. `AdminDashboardScreen.tsx`'de `isTestMode` flag'ini `false` yapın
2. Supabase'de `supabase_admin_advanced_schema.sql`'i çalıştırın
3. Uygulamayı yeniden başlatın

### **Test Modu Flag'i**
```typescript
// AdminDashboardScreen.tsx - Line 67
const isTestMode = true; // false yaparak production moduna geçin
```

## 🐛 **Bilinen Hatalar (Test Modunda)**

### **1. Mock Data Randomness**
- Her yenilemede veriler değişecek (random)
- Bu normal, test amaçlı

### **2. Chart Rendering**
- SVG chart'lar bazen yavaş render olabilir
- Bu React Native SVG performans sorunu

### **3. Memory Usage**
- Mock data büyük, memory kullanımı yüksek
- Production'da gerçek API verisi daha optimize

## ✅ **Test Checklist**

- [ ] Dashboard açılıyor
- [ ] Tüm widget'lar görünüyor
- [ ] Charts render oluyor
- [ ] Metrics doğru gösteriliyor
- [ ] System health gauge çalışıyor
- [ ] Event list scroll ediliyor
- [ ] Webhook table görünüyor
- [ ] Activity heatmap render oluyor
- [ ] Performance metrics gösteriliyor
- [ ] Auto-refresh çalışıyor
- [ ] Pull-to-refresh çalışıyor
- [ ] Filter chips çalışıyor
- [ ] Navigation geri dönüyor

## 🚨 **Hata Durumunda**

### **Dashboard Açılmıyor**
1. Console log'ları kontrol edin
2. React Native debugger kullanın
3. Expo dev tools'da hataları görün

### **Widget'lar Render Olmuyor**
1. Component import'larını kontrol edin
2. Mock data structure'ını kontrol edin
3. React Native SVG kurulumunu kontrol edin

### **Performance Issues**
1. Mock data boyutunu azaltın
2. Chart complexity'yi düşürün
3. Memory usage'ı izleyin

## 🎯 **Test Sonuçları**

### **Başarılı Test**
- Tüm widget'lar görünüyor
- Mock data doğru gösteriliyor
- Navigation çalışıyor
- Performance kabul edilebilir

### **Başarısız Test**
- Widget'lar eksik
- Data görünmüyor
- Uygulama çöküyor
- Performance çok kötü

## 📞 **Destek**

Test sırasında sorun yaşarsanız:
1. Console log'ları kontrol edin
2. React Native debugger kullanın
3. Expo dev tools'da hataları görün
4. GitHub issues'da rapor edin

---

**Test modu aktif! Şimdi tüm widget'ları test edebilirsiniz.** 🎉
