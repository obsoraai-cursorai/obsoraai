# Recly Mobile App

A React Native mobile application for video data labeling and monetization, built with Expo.

## 🎯 Overview

Recly is a mobile platform that allows users to:
- Upload and record videos
- Complete AI-powered data labeling tasks
- Earn REC tokens for contributions
- Manage their video library and datasets
- Connect cryptocurrency wallets

## 🎨 Design Features

- **Dark Theme**: Sleek dark blue color scheme matching the mockups
- **Consistent UI**: Unified design system with proper spacing, typography, and components
- **Responsive Layout**: Optimized for both iOS and Android devices
- **Modern Components**: Reusable Button, Card, and navigation components

## 🔐 Authentication Setup

### Supabase Configuration

1. **Create Supabase Project**
   - Go to [supabase.com](https://supabase.com)
   - Create a new project
   - Get your project URL and anon key

2. **Environment Variables**
   Create a `.env` file in the root directory:
   ```env
   EXPO_PUBLIC_SUPABASE_URL=https://your-project.supabase.co
   EXPO_PUBLIC_SUPABASE_ANON_KEY=your_anon_key_here
   ```

3. **Database Schema**
   ```sql
   -- Users table (automatically created by Supabase Auth)
   -- profiles table for additional user data
   CREATE TABLE profiles (
     id UUID REFERENCES auth.users(id) PRIMARY KEY,
     full_name TEXT,
     avatar_url TEXT,
     global_rank INTEGER DEFAULT 0,
     total_videos INTEGER DEFAULT 0,
     total_datasets INTEGER DEFAULT 0,
     rec_tokens DECIMAL(10,2) DEFAULT 0,
     created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
     updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
   );
   ```

4. **Enable Authentication Providers**
   - Go to Authentication > Providers in Supabase dashboard
   - Enable Email, Google, and Apple providers
   - Configure OAuth redirect URLs

### Features Implemented

- ✅ **Email/Password Authentication**
- ✅ **Google OAuth Integration**
- ✅ **Apple OAuth Integration**
- ✅ **User Session Management**
- ✅ **Protected Routes**
- ✅ **Logout Functionality**
- ✅ **Loading States**
- ✅ **Error Handling**

## 🚀 Getting Started

### Prerequisites

- Node.js (v16 or higher)
- npm or yarn
- Expo CLI (`npm install -g @expo/cli`)
- iOS Simulator (for iOS development) or Android Studio (for Android development)

### Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd recly-mobile
   ```

2. **Install dependencies**
   ```bash
   npm install
   # or
   yarn install
   ```

3. **Start the development server**
   ```bash
   npm start
   # or
   yarn start
   ```

4. **Run on device/simulator**
   - Press `i` for iOS Simulator
   - Press `a` for Android Emulator
   - Scan QR code with Expo Go app on physical device

## 📱 App Structure

```
src/
├── components/          # Reusable UI components
│   ├── Button.tsx      # Custom button component
│   ├── Card.tsx        # Card container component
│   └── TabBarIcon.tsx  # Tab bar icon component
├── constants/           # Design system constants
│   └── theme.ts        # Colors, fonts, spacing, etc.
└── screens/            # App screens
    ├── LoginScreen.tsx     # Authentication screen
    ├── DashboardScreen.tsx # Main dashboard
    ├── VideoScreen.tsx     # Video recording/upload
    ├── LibraryScreen.tsx   # Video library
    ├── WalletScreen.tsx    # Wallet management
    └── ProfileScreen.tsx   # User profile
```

## 🎨 Design System

### Colors
- **Primary**: `#3B82F6` (Light blue accent)
- **Background**: `#0A0F1C` (Dark blue)
- **Surface**: `#1E293B` (Card background)
- **Text Primary**: `#FFFFFF` (White)
- **Text Secondary**: `#94A3B8` (Light gray)

### Typography
- **Font Sizes**: 12px to 36px scale
- **Font Weights**: 400 (normal) to 700 (bold)
- **Line Heights**: Optimized for readability

### Spacing
- **Base Unit**: 4px
- **Scale**: 4, 8, 16, 24, 32, 48, 64px

## 🔧 Configuration

### Environment Variables
Create a `.env` file in the root directory:

```env
# AWS Configuration
AWS_ACCESS_KEY_ID=your_access_key
AWS_SECRET_ACCESS_KEY=your_secret_key
AWS_REGION=us-east-1
S3_BUCKET_NAME=your_bucket_name

# Hugging Face Configuration
HUGGINGFACE_API_TOKEN=your_api_token
HUGGINGFACE_MODEL=hustvl/yolos-tiny

# Video Processing
FRAME_EXTRACTION_RATE=1
CONFIDENCE_THRESHOLD=0.8
```

## 📱 Screens

### 1. Login Screen
- Social login (Google, Apple)
- Email/password authentication
- Wallet connection (MetaMask, WalletConnect)

### 2. Dashboard
- REC token balance display
- Platform statistics
- Daily tasks with rewards
- Quick action buttons

### 3. Video Screen
- Large camera icon
- Record new video option
- Upload existing video option

### 4. Library
- Video grid with thumbnails
- My Videos / Data Sets tabs
- Play button overlays

### 5. Wallet
- REC token balance
- Transaction history
- Connection status

### 6. Profile
- User information
- Statistics (rank, videos, datasets)
- Settings (language, AI assistant)

## 🚀 Next Steps

### Backend Integration
- [ ] AWS S3 video upload
- [ ] Hugging Face API integration
- [ ] Frame extraction service
- [ ] Object detection pipeline
- [ ] Confidence filtering

### 🧠 AI Labeling - HuggingFace Integration ile DINOv3 & DETR Entegrasyonu (Sprint 7)
- [x] Hugging Face Inference API ile DETR modelini test et: https://api-inference.huggingface.co/models/facebook/detr-resnet-50
- [x] DINOv3 model entegrasyonu: facebook/dinov3-convnext-tiny-pretrain-lvd1689m
- [x] Her video yüklendiğinde ilk 3 frame'i `.jpg` formatında çıkar
- [x] Bu frame'leri Hugging Face Inference API'sine POST et (`multipart/form-data`)
- [x] Cevap olarak gelen label, bbox ve confidence değerlerini al
- [x] `confidence < 0.8` olanları filtrele, duplicate label'ları temizle
- [x] Temizlenmiş AI label'ları frame metadata'sına ekle
- [x] Frame viewer'da bu yeni AI sonuçlarını göster (etiketler ve bounding box'lar opsiyonel)
- [x] Bu sistemi mevcut pipeline'a entegre et (backend/video işleme sonrasında trigger olacak şekilde)
- [x] Hugging Face token kullanımı için `.env` desteği eklendi
- [x] AI Model seçimi (DINOv3 vs DETR) kullanıcı arayüzü

### Features
- [ ] Video recording with camera
- [ ] Video playback
- [ ] Task completion system
- [ ] Real-time notifications
- [ ] Push notifications

### Testing
- [ ] Unit tests for components
- [ ] Integration tests
- [ ] E2E testing with Detox
- [ ] Performance testing

## 📦 Dependencies

### Core
- React Native 0.72.6
- Expo 49.0.15
- TypeScript 5.1.3

### Navigation
- React Navigation 6.x
- Safe Area Context

### UI Components
- Expo Vector Icons
- Expo Linear Gradient
- React Native Reanimated

### Media
- Expo Camera
- Expo Image Picker
- Expo AV

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests if applicable
5. Submit a pull request

## 📄 License

This project is licensed under the MIT License.

## 🆘 Support

For support and questions:
- Create an issue in the repository
- Contact the development team
- Check the documentation

---

**Note**: This is a UI/UX implementation. Backend services and API integrations need to be implemented separately.
