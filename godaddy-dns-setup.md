# GoDaddy DNS Konfigürasyonu - app.obsora.ai

## 🌐 GoDaddy Domain Manager'da DNS Ayarları

### Adım 1: GoDaddy'ye Giriş
1. **GoDaddy.com**'a gidin ve giriş yapın
2. **My Products** → **All Products and Services**
3. **obsora.ai** domain'inizi bulun ve **DNS** butonuna tıklayın

### Adım 2: DNS Kayıtlarını Ekleme

#### 2.1: A Record (app subdomain)
```
Type: A
Name: app
Value: YOUR_EC2_PUBLIC_IP
TTL: 600 (10 minutes)
```

#### 2.2: CNAME Record (api subdomain)
```
Type: CNAME
Name: api
Value: YOUR_EC2_PUBLIC_IP
TTL: 600
```

#### 2.3: CNAME Record (cdn subdomain)
```
Type: CNAME
Name: cdn
Value: YOUR_CLOUDFRONT_DISTRIBUTION_DOMAIN
TTL: 600
```

### Adım 3: CloudFront Distribution Domain Bulma

1. **AWS Console** → **CloudFront**
2. **Distribution ID**'nizi bulun
3. **Domain Name**'i kopyalayın (örn: `d1234567890.cloudfront.net`)

### Adım 4: SSL Certificate Validation

SSL certificate aldıktan sonra, ACM'den verilen CNAME kayıtlarını ekleyin:

```
Type: CNAME
Name: _acme-challenge.app
Value: ACM_VALIDATION_STRING
TTL: 600
```

## 🔧 DNS Propagation Kontrolü

### Online Tools:
- **DNS Checker**: https://dnschecker.org/
- **What's My DNS**: https://whatsmydns.net/

### Terminal'den Kontrol:
```bash
# A record kontrolü
nslookup app.obsora.ai

# CNAME record kontrolü
nslookup api.app.obsora.ai
nslookup cdn.obsora.ai

# Tüm kayıtları görüntüle
dig obsora.ai ANY
```

## ⏱️ DNS Propagation Süreleri

- **A Records**: 5-30 dakika
- **CNAME Records**: 5-30 dakika
- **Global Propagation**: 24-48 saat

## 🚨 Troubleshooting

### Problem: DNS kayıtları görünmüyor
**Çözüm**: 
1. TTL değerini 300'e düşürün
2. Browser cache'ini temizleyin
3. Farklı DNS server kullanın (8.8.8.8, 1.1.1.1)

### Problem: SSL certificate validation başarısız
**Çözüm**:
1. CNAME kayıtlarının doğru eklendiğini kontrol edin
2. TTL değerini 300'e düşürün
3. 5-10 dakika bekleyin

### Problem: Subdomain erişilemiyor
**Çözüm**:
1. EC2 security group'da HTTP/HTTPS portlarının açık olduğunu kontrol edin
2. Nginx konfigürasyonunu kontrol edin
3. PM2 process'lerinin çalıştığını kontrol edin

## 📋 DNS Kayıtları Özeti

| Type | Name | Value | TTL | Açıklama |
|------|------|-------|-----|----------|
| A | app | EC2_IP | 600 | Ana uygulama |
| CNAME | api | EC2_IP | 600 | Backend API |
| CNAME | cdn | CloudFront_Domain | 600 | CDN |
| CNAME | _acme-challenge.app | ACM_Validation | 600 | SSL Validation |

## ✅ Kontrol Listesi

- [ ] GoDaddy DNS Manager'a erişim
- [ ] EC2 public IP adresi alındı
- [ ] CloudFront distribution oluşturuldu
- [ ] A record eklendi (app.obsora.ai)
- [ ] CNAME record eklendi (api.obsora.ai)
- [ ] CNAME record eklendi (cdn.obsora.ai)
- [ ] DNS propagation kontrol edildi
- [ ] SSL certificate alındı
- [ ] Tüm subdomain'ler erişilebilir

Bu adımları takip ederek GoDaddy'de subdomain'lerinizi başarıyla yapılandırabilirsiniz! 🎉
