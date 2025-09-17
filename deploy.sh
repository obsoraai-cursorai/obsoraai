#!/bin/bash

# Obscuro Production Deployment Script
# Bu script'i EC2 instance'da çalıştırın

echo "🚀 Obscuro Production Deployment Başlıyor..."

# 1. Sistem güncellemeleri
echo "📦 Sistem güncellemeleri yapılıyor..."
sudo apt update && sudo apt upgrade -y

# 2. Gerekli paketleri kur
echo "🔧 Gerekli paketler kuruluyor..."
sudo apt install python3 python3-pip python3-venv nginx git curl -y

# 3. Node.js kur
echo "📱 Node.js kuruluyor..."
curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
sudo apt-get install -y nodejs

# 4. PM2 kur
echo "⚙️ PM2 kuruluyor..."
sudo npm install -g pm2

# 5. Proje dizinini oluştur
echo "📁 Proje dizini oluşturuluyor..."
mkdir -p /home/ubuntu/obscuro
cd /home/ubuntu/obscuro

# 6. Backend'i kopyala (GitHub'dan veya local'den)
echo "📥 Backend kodu kopyalanıyor..."
# Git clone komutu buraya gelecek
# git clone https://github.com/yourusername/obscuro.git .

# 7. Backend dependencies kur
echo "🐍 Python dependencies kuruluyor..."
cd backend
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt

# 8. Environment variables ayarla
echo "🔐 Environment variables ayarlanıyor..."
cat > .env << EOF
AWS_ACCESS_KEY_ID=YOUR_AWS_ACCESS_KEY_ID
AWS_SECRET_ACCESS_KEY=YOUR_AWS_SECRET_ACCESS_KEY
AWS_REGION=us-east-1
AWS_S3_BUCKET=obsora-video-storage
EXPO_PUBLIC_CDN_URL=https://cdn.app.obsora.ai
EOF

# 9. Nginx konfigürasyonu
echo "🌐 Nginx konfigürasyonu yapılıyor..."
sudo tee /etc/nginx/sites-available/obsora > /dev/null << EOF
server {
    listen 80;
    server_name api.app.obsora.ai;

    location / {
        proxy_pass http://127.0.0.1:8000;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }
}
EOF

# 10. Nginx'i etkinleştir
echo "🔄 Nginx etkinleştiriliyor..."
sudo ln -s /etc/nginx/sites-available/obsora /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl restart nginx

# 11. Backend'i PM2 ile başlat
echo "🚀 Backend başlatılıyor..."
pm2 start main.py --name "obsora-backend" --interpreter python3
pm2 startup
pm2 save

# 12. SSL certificate al
echo "🔒 SSL certificate alınıyor..."
sudo apt install certbot python3-certbot-nginx -y
sudo certbot --nginx -d api.app.obsora.ai --non-interactive --agree-tos --email your-email@example.com

echo "✅ Deployment tamamlandı!"
echo "🌐 API URL: https://api.app.obsora.ai"
echo "📊 PM2 Status: pm2 status"
echo "📝 Logs: pm2 logs obsora-backend"
