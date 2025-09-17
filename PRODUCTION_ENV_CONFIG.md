# Obscuro Production Environment Configuration

## 🌐 Domain Configuration
- **Production Domain**: `app.obsora.ai`
- **Supabase Project**: `dsmaospsbxyzdzzblvngt.supabase.co`

## 🔑 Environment Variables

### Supabase Configuration
```bash
# Supabase Configuration - PRODUCTION
EXPO_PUBLIC_SUPABASE_URL=https://dsmaospsbxyzdzzblvngt.supabase.co
EXPO_PUBLIC_SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImRzbWFvc3BzYnh5ZHp6Ymx2bmd0Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTgwMzk2MzAsImV4cCI6MjA3MzYxNTYzMH0.pAS9CzrnNDHpGPp1AHjz23_PSOadYVVQ7MCmjIiftXI

# Service Role Key (for backend operations)
SUPABASE_SERVICE_ROLE_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImRzbWFvc3BzYnh5ZHp6Ymx2bmd0Iiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc1ODAzOTYzMCwiZXhwIjoyMDczNjE1NjMwfQ.hbwmPj6GHo27oh_ETgqHH7W3_h9-zLCemeBFz-TiGG8
```

### Hugging Face Configuration
```bash
# Hugging Face API - NEW TOKEN NEEDED
EXPO_PUBLIC_HUGGINGFACE_API_TOKEN=hf_YOUR_NEW_HUGGINGFACE_TOKEN_HERE
EXPO_PUBLIC_HUGGINGFACE_MODEL_URL=https://api-inference.huggingface.co/models/facebook/detr-resnet-50
```

### AWS S3 Configuration
```bash
# AWS S3 Configuration - NEW CREDENTIALS NEEDED
AWS_ACCESS_KEY_ID=YOUR_AWS_ACCESS_KEY_ID
AWS_SECRET_ACCESS_KEY=YOUR_AWS_SECRET_ACCESS_KEY
AWS_REGION=us-east-1
AWS_S3_BUCKET=obsora-video-storage
```

### Production Backend Configuration
```bash
# Backend API Configuration
EXPO_PUBLIC_BACKEND_URL=https://api.app.obsora.ai
EXPO_PUBLIC_CDN_URL=https://cdn.app.obsora.ai
```

## 🗄️ Database Setup

1. **Run the Production Schema**:
   - Copy `PRODUCTION_DATABASE_SCHEMA.sql` into Supabase SQL Editor
   - Execute the entire script

2. **Configure API Keys in Database**:
   ```sql
   -- Insert Hugging Face configuration
   INSERT INTO api_configurations (service_name, api_key, base_url, is_active) 
   VALUES ('huggingface', 'hf_YOUR_NEW_HUGGINGFACE_TOKEN_HERE', 'https://api-inference.huggingface.co', true);

   -- Insert AWS S3 configuration
   INSERT INTO api_configurations (service_name, api_key, base_url, region, bucket_name, is_active) 
   VALUES ('aws_s3', 'YOUR_AWS_ACCESS_KEY_ID', 'https://s3.amazonaws.com', 'us-east-1', 'obsora-video-storage', true);
   ```

## 🚀 Deployment Checklist

### Frontend (React Native/Expo)
- [ ] Update `app.json` with production domain
- [ ] Configure production environment variables
- [ ] Update Supabase client configuration
- [ ] Test video upload and AI processing

### Backend (FastAPI)
- [ ] Deploy to production server (api.app.obsora.ai)
- [ ] Configure AWS S3 integration
- [ ] Update Hugging Face API integration
- [ ] Set up SSL certificates

### Database (Supabase)
- [ ] Run production schema
- [ ] Configure API keys in database
- [ ] Set up proper RLS policies
- [ ] Test all functions

### CDN (AWS S3)
- [ ] Create S3 bucket for video storage
- [ ] Configure CORS for app.obsora.ai
- [ ] Set up CloudFront distribution
- [ ] Test file upload/download

## 🔧 Required API Keys

### 1. New Hugging Face Token
- Go to: https://huggingface.co/settings/tokens
- Create new token with "Read" permissions
- Replace in environment variables

### 2. AWS S3 Credentials
- Go to: https://aws.amazon.com/
- Create IAM user with S3 permissions
- Generate Access Key ID and Secret Access Key
- Create S3 bucket: `obsora-video-storage`

### 3. Domain Configuration
- Configure DNS for `app.obsora.ai`
- Set up SSL certificates
- Configure CORS for API endpoints

## 📱 Mobile App Updates

### Update app.json
```json
{
  "expo": {
    "name": "Obscuro",
    "slug": "obscuro-mobile",
    "version": "1.0.0",
    "orientation": "portrait",
    "icon": "./assets/icon.png",
    "userInterfaceStyle": "dark",
    "splash": {
      "image": "./assets/splash.png",
      "resizeMode": "contain",
      "backgroundColor": "#0A0F1C"
    },
    "ios": {
      "supportsTablet": true,
      "bundleIdentifier": "ai.obsora.mobile"
    },
    "android": {
      "adaptiveIcon": {
        "foregroundImage": "./assets/adaptive-icon.png",
        "backgroundColor": "#0A0F1C"
      },
      "package": "ai.obsora.mobile"
    },
    "web": {
      "favicon": "./assets/favicon.png"
    }
  }
}
```

## 🔒 Security Considerations

1. **API Keys**: Store securely, never commit to version control
2. **RLS Policies**: All tables have proper row-level security
3. **CORS**: Configure for production domain only
4. **SSL**: Use HTTPS for all endpoints
5. **Rate Limiting**: Implement on API endpoints

## 📊 Monitoring

1. **Supabase Dashboard**: Monitor database performance
2. **AWS CloudWatch**: Monitor S3 and API usage
3. **Hugging Face**: Monitor API usage and limits
4. **Application Logs**: Set up logging for debugging

This configuration is ready for production deployment at `app.obsora.ai`! 🚀
