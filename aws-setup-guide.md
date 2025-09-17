# Obscuro AWS Production Deployment Guide

## 🏗️ 1. AWS HOSTING SETUP (S3 + CloudFront)

### Adım 1.1: AWS S3 Bucket Oluşturma

1. **AWS Console'a giriş yapın**: https://aws.amazon.com/
2. **S3 servisine gidin** ve "Create bucket" tıklayın
3. **Bucket ayarları**:
   ```
   Bucket name: obsora-video-storage
   Region: US East (N. Virginia) us-east-1
   Object Ownership: ACLs disabled (recommended)
   Block Public Access: Uncheck "Block all public access"
   Bucket Versioning: Enable
   Default encryption: Enable (AES-256)
   ```

4. **CORS konfigürasyonu** (Bucket → Permissions → CORS):
   ```json
   [
     {
       "AllowedHeaders": ["*"],
       "AllowedMethods": ["GET", "PUT", "POST", "DELETE", "HEAD"],
       "AllowedOrigins": [
         "https://app.obsora.ai",
         "http://localhost:19006",
         "http://localhost:19000"
       ],
       "ExposeHeaders": ["ETag"],
       "MaxAgeSeconds": 3000
     }
   ]
   ```

### Adım 1.2: CloudFront Distribution Oluşturma

1. **CloudFront servisine gidin**
2. **Create Distribution** tıklayın
3. **Origin ayarları**:
   ```
   Origin Domain: obsora-video-storage.s3.amazonaws.com
   Origin Path: (boş bırakın)
   Origin Access Control: Create new OAC
   ```

4. **Distribution ayarları**:
   ```
   Price Class: Use all edge locations
   Alternate Domain Names (CNAMEs): cdn.app.obsora.ai
   SSL Certificate: Request or import a certificate with ACM
   Default Root Object: index.html
   ```

5. **Behaviors**:
   ```
   Path Pattern: Default (*)
   Origin and Origin Groups: obsora-video-storage.s3.amazonaws.com
   Viewer Protocol Policy: Redirect HTTP to HTTPS
   Allowed HTTP Methods: GET, HEAD, OPTIONS, PUT, POST, PATCH, DELETE
   Cache Policy: CachingOptimized
   ```

### Adım 1.3: IAM User ve Credentials Oluşturma

1. **IAM servisine gidin** → Users → Create user
2. **User name**: `obsora-s3-user`
3. **Attach policies directly**:
   ```
   AmazonS3FullAccess
   CloudFrontFullAccess
   ```

4. **Security credentials** → Create access key
5. **Access key type**: Application running outside AWS
6. **Credentials'ları kaydedin**:
   ```
   Access Key ID: AKIA...
   Secret Access Key: ...
   ```

## 🗄️ 2. SUPABASE BACKEND INTEGRATION

### Adım 2.1: Supabase Projesini Güncelleme

1. **Supabase Dashboard'a gidin**: https://supabase.com/dashboard
2. **Projenizi seçin**: dsmaospsbxyzdzzblvngt
3. **SQL Editor'a gidin** ve `PRODUCTION_DATABASE_SCHEMA.sql` dosyasını çalıştırın

### Adım 2.2: API Keys'i Database'e Kaydetme

```sql
-- Hugging Face API key'i ekleyin
INSERT INTO api_configurations (service_name, api_key, base_url, is_active) 
VALUES ('huggingface', 'hf_YOUR_NEW_HUGGINGFACE_TOKEN_HERE', 'https://api-inference.huggingface.co', true);

-- AWS S3 credentials'ları ekleyin
INSERT INTO api_configurations (service_name, api_key, base_url, region, bucket_name, is_active) 
VALUES ('aws_s3', 'YOUR_AWS_ACCESS_KEY_ID', 'https://s3.amazonaws.com', 'us-east-1', 'obsora-video-storage', true);
```

### Adım 2.3: Environment Variables Güncelleme

`.env` dosyanızı güncelleyin:
```bash
# Supabase Configuration - PRODUCTION
EXPO_PUBLIC_SUPABASE_URL=https://dsmaospsbxyzdzzblvngt.supabase.co
EXPO_PUBLIC_SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImRzbWFvc3BzYnh5ZHp6Ymx2bmd0Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTgwMzk2MzAsImV4cCI6MjA3MzYxNTYzMH0.pAS9CzrnNDHpGPp1AHjz23_PSOadYVVQ7MCmjIiftXI

# AWS S3 Configuration
AWS_ACCESS_KEY_ID=YOUR_AWS_ACCESS_KEY_ID
AWS_SECRET_ACCESS_KEY=YOUR_AWS_SECRET_ACCESS_KEY
AWS_REGION=us-east-1
AWS_S3_BUCKET=obsora-video-storage

# Production URLs
EXPO_PUBLIC_BACKEND_URL=https://api.app.obsora.ai
EXPO_PUBLIC_CDN_URL=https://cdn.app.obsora.ai

# Hugging Face (Yeni token alın)
EXPO_PUBLIC_HUGGINGFACE_API_TOKEN=hf_YOUR_NEW_HUGGINGFACE_TOKEN_HERE
EXPO_PUBLIC_HUGGINGFACE_MODEL_URL=https://api-inference.huggingface.co/models/facebook/detr-resnet-50
```

## 🌐 3. GODADDY SUBDOMAIN SETUP

### Adım 3.1: GoDaddy DNS Konfigürasyonu

1. **GoDaddy Domain Manager'a gidin**
2. **obsora.ai domain'inizi seçin**
3. **DNS Management** → **Records** bölümüne gidin
4. **Aşağıdaki DNS kayıtlarını ekleyin**:

```
Type: A
Name: app
Value: YOUR_EC2_IP_ADDRESS (veya CloudFront IP)
TTL: 600

Type: CNAME
Name: api
Value: YOUR_EC2_IP_ADDRESS (veya Load Balancer DNS)
TTL: 600

Type: CNAME
Name: cdn
Value: YOUR_CLOUDFRONT_DISTRIBUTION_DOMAIN
TTL: 600
```

### Adım 3.2: SSL Certificate (ACM)

1. **AWS Certificate Manager'a gidin**
2. **Request a certificate** → **Request a public certificate**
3. **Domain names**:
   ```
   app.obsora.ai
   *.obsora.ai
   ```
4. **DNS validation** seçin
5. **GoDaddy'de CNAME kayıtlarını ekleyin** (ACM'den verilen)

## 🚀 4. PRODUCTION DEPLOYMENT

### Adım 4.1: EC2 Instance Oluşturma (Backend için)

1. **EC2 servisine gidin** → Launch Instance
2. **Instance ayarları**:
   ```
   Name: obsora-backend
   AMI: Ubuntu Server 22.04 LTS
   Instance Type: t3.medium (2 vCPU, 4 GB RAM)
   Key Pair: Create new key pair
   Security Group: 
     - SSH (22) - Your IP
     - HTTP (80) - 0.0.0.0/0
     - HTTPS (443) - 0.0.0.0/0
   ```

### Adım 4.2: Backend Deployment

EC2 instance'a bağlanın:
```bash
# Instance'a SSH ile bağlanın
ssh -i your-key.pem ubuntu@YOUR_EC2_IP

# Sistem güncellemeleri
sudo apt update && sudo apt upgrade -y

# Python ve pip kurulumu
sudo apt install python3 python3-pip python3-venv -y

# Node.js kurulumu (Expo için)
curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
sudo apt-get install -y nodejs

# Git kurulumu
sudo apt install git -y

# Projeyi klonlayın
git clone https://github.com/yourusername/obscuro.git
cd obscuro/backend

# Virtual environment oluşturun
python3 -m venv venv
source venv/bin/activate

# Dependencies kurun
pip install -r requirements.txt

# Environment variables ayarlayın
nano .env
# AWS credentials'ları ekleyin

# Nginx kurulumu
sudo apt install nginx -y

# Nginx konfigürasyonu
sudo nano /etc/nginx/sites-available/obsora
```

### Adım 4.3: Nginx Konfigürasyonu

```nginx
server {
    listen 80;
    server_name api.app.obsora.ai;

    location / {
        proxy_pass http://127.0.0.1:8000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

```bash
# Nginx'i etkinleştirin
sudo ln -s /etc/nginx/sites-available/obsora /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl restart nginx

# Backend'i başlatın
cd /home/ubuntu/obscuro/backend
source venv/bin/activate
python main.py
```

### Adım 4.4: PM2 ile Process Management

```bash
# PM2 kurulumu
sudo npm install -g pm2

# Backend'i PM2 ile başlatın
cd /home/ubuntu/obscuro/backend
pm2 start main.py --name "obsora-backend" --interpreter python3

# PM2'yi sistem başlangıcında çalıştırın
pm2 startup
pm2 save
```

### Adım 4.5: SSL Certificate (Let's Encrypt)

```bash
# Certbot kurulumu
sudo apt install certbot python3-certbot-nginx -y

# SSL certificate alın
sudo certbot --nginx -d api.app.obsora.ai

# Otomatik yenileme test edin
sudo certbot renew --dry-run
```

## 📱 5. MOBILE APP DEPLOYMENT

### Adım 5.1: Expo Production Build

```bash
# Proje dizininde
cd /path/to/obscuro

# Production build oluşturun
npx expo build:android --type apk
npx expo build:ios --type archive

# Veya EAS Build kullanın
npx eas build --platform android
npx eas build --platform ios
```

### Adım 5.2: App Store Deployment

1. **Google Play Console** (Android)
2. **App Store Connect** (iOS)
3. **APK/IPA dosyalarını yükleyin**
4. **Store listing'i tamamlayın**

## 🔧 6. MONITORING VE MAINTENANCE

### Adım 6.1: CloudWatch Monitoring

```bash
# CloudWatch agent kurulumu
wget https://s3.amazonaws.com/amazoncloudwatch-agent/ubuntu/amd64/latest/amazon-cloudwatch-agent.deb
sudo dpkg -i amazon-cloudwatch-agent.deb
```

### Adım 6.2: Backup Strategy

```bash
# Database backup (Supabase otomatik)
# S3 bucket versioning aktif
# EC2 snapshot'ları
```

## ✅ 7. DEPLOYMENT CHECKLIST

- [ ] AWS S3 bucket oluşturuldu
- [ ] CloudFront distribution aktif
- [ ] IAM credentials oluşturuldu
- [ ] Supabase database schema çalıştırıldı
- [ ] GoDaddy DNS kayıtları eklendi
- [ ] SSL certificate alındı
- [ ] EC2 instance çalışıyor
- [ ] Backend API erişilebilir
- [ ] Mobile app production build
- [ ] Store'lara yüklendi

## 🚨 TROUBLESHOOTING

### Common Issues:

1. **CORS Error**: S3 bucket CORS ayarlarını kontrol edin
2. **SSL Error**: Certificate validation'ı kontrol edin
3. **API Error**: Backend logs'ları kontrol edin
4. **DNS Error**: GoDaddy DNS propagation'ı bekleyin (24-48 saat)

Bu adımları takip ederek Obscuro projenizi production'da çalıştırabilirsiniz! 🎉
