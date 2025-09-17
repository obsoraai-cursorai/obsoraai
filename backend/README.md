# Obsora AI Video Processing Backend

FastAPI tabanlı AI video işleme backend'i. DINOv2 modeli ile video frame'lerini analiz eder ve feature extraction yapar.

## 🚀 Özellikler

- **Video Upload**: MP4, AVI, MOV, MKV formatlarında video yükleme
- **Frame Extraction**: FFmpeg ile video'dan frame çıkarma (her 1 saniyede bir)
- **AI Analysis**: DINOv2 modeli ile frame analizi
- **Feature Extraction**: 768-dimensional feature vectors
- **RESTful API**: FastAPI ile modern API endpoints
- **Async Processing**: Asenkron video işleme
- **Docker Support**: Containerized deployment

## 🛠️ Teknoloji Stack

- **Python 3.11+**
- **FastAPI** - Modern web framework
- **PyTorch** - Deep learning framework
- **Transformers** - HuggingFace model loading
- **FFmpeg** - Video processing
- **OpenCV** - Image processing (fallback)
- **Pydantic** - Data validation
- **Uvicorn** - ASGI server

## 📋 Gereksinimler

- Python 3.11+
- FFmpeg (video processing için)
- CUDA (opsiyonel, GPU acceleration için)
- 4GB+ RAM
- 2GB+ disk space (model cache için)

## 🔧 Kurulum

### 1. Repository Clone
```bash
git clone <repository-url>
cd obsora/backend
```

### 2. Virtual Environment
```bash
python -m venv venv
source venv/bin/activate  # Linux/Mac
# veya
venv\Scripts\activate  # Windows
```

### 3. Dependencies
```bash
pip install -r requirements.txt
```

### 4. Environment Variables
`.env` dosyası oluşturun:
```env
HUGGINGFACE_TOKEN=your_token_here
API_HOST=0.0.0.0
API_PORT=8000
```

### 5. FFmpeg Kurulumu
```bash
# Ubuntu/Debian
sudo apt update && sudo apt install ffmpeg

# macOS
brew install ffmpeg

# Windows
# https://ffmpeg.org/download.html adresinden indirin
```

## 🚀 Çalıştırma

### Development Mode
```bash
python main.py
```

### Production Mode
```bash
uvicorn main:app --host 0.0.0.0 --port 8000
```

### Docker ile
```bash
docker build -t obsora-backend .
docker run -p 8000:8000 obsora-backend
```

## 📡 API Endpoints

### Health Check
```http
GET /health
```

### Video Upload
```http
POST /upload_video
Content-Type: multipart/form-data

video: [video_file]
```

### Frame Processing
```http
POST /process_frames/{video_id}
```

### Model Info
```http
GET /models/info
```

## 🧪 Test

### 1. Health Check
```bash
curl http://localhost:8000/health
```

### 2. Video Upload Test
```bash
curl -X POST "http://localhost:8000/upload_video" \
  -H "accept: application/json" \
  -H "Content-Type: multipart/form-data" \
  -F "video=@test_video.mp4"
```

### 3. Frame Processing Test
```bash
curl -X POST "http://localhost:8000/process_frames/{video_id}"
```

## 📊 Response Format

### Video Upload Response
```json
{
  "video_id": "obsora_video_12345",
  "filename": "test_video.mp4",
  "temp_path": "/tmp/obsora_video_12345/test_video.mp4",
  "message": "Video uploaded successfully",
  "uploaded_at": "2024-01-15T10:30:00"
}
```

### Frame Analysis Response
```json
{
  "video_id": "obsora_video_12345",
  "frames": [
    {
      "frame_index": 0,
      "frame_path": "/tmp/obsora_frames/frame_000_0.0.jpg",
      "labels": [
        {
          "label": "complex_scene",
          "confidence": 0.85,
          "bbox": [0, 0, 224, 224]
        }
      ],
      "features": [0.1, 0.2, ...],
      "confidence": 0.85,
      "processed_at": "2024-01-15T10:30:05"
    }
  ],
  "total_labels": 1,
  "average_confidence": 0.85
}
```

## 🔍 Monitoring & Logging

### Log Levels
- **INFO**: Normal operations
- **WARNING**: Non-critical issues
- **ERROR**: Critical errors
- **DEBUG**: Detailed debugging info

### Health Check
```bash
curl http://localhost:8000/health
```

## 🐛 Troubleshooting

### Common Issues

#### 1. FFmpeg Not Found
```bash
# FFmpeg kurulumunu kontrol edin
ffmpeg -version

# PATH'e ekleyin
export PATH=$PATH:/usr/local/bin
```

#### 2. CUDA Out of Memory
```bash
# GPU memory'i temizleyin
nvidia-smi
# veya
torch.cuda.empty_cache()
```

#### 3. Model Download Issues
```bash
# HuggingFace token'ı kontrol edin
echo $HUGGINGFACE_TOKEN

# Cache'i temizleyin
rm -rf ~/.cache/huggingface/
```

## 📈 Performance

### Benchmarks
- **Frame Extraction**: ~0.1s per frame
- **DINOv2 Inference**: ~0.5s per frame (CPU), ~0.1s per frame (GPU)
- **Total Processing**: ~1-2s per frame

### Optimization Tips
1. **GPU Usage**: CUDA enabled GPU kullanın
2. **Batch Processing**: Multiple frames'leri batch halinde işleyin
3. **Model Quantization**: INT8 quantization kullanın
4. **Async Processing**: Multiple videos'ları paralel işleyin

## 🔒 Security

### Production Considerations
1. **CORS**: Specific origins belirleyin
2. **Rate Limiting**: API rate limiting ekleyin
3. **Authentication**: JWT token authentication ekleyin
4. **File Validation**: Uploaded file validation ekleyin
5. **HTTPS**: SSL/TLS encryption kullanın

## 📚 Dependencies

### Core Dependencies
- `fastapi==0.104.1` - Web framework
- `torch==2.1.1` - Deep learning
- `transformers==4.35.2` - HuggingFace models
- `opencv-python==4.8.1.78` - Image processing
- `ffmpeg-python==0.2.0` - Video processing

### Development Dependencies
- `uvicorn[standard]==0.24.0` - ASGI server
- `python-multipart==0.0.6` - File uploads
- `pydantic==2.5.0` - Data validation

## 🤝 Contributing

1. Fork the repository
2. Create feature branch
3. Commit changes
4. Push to branch
5. Create Pull Request

## 📄 License

MIT License - see LICENSE file for details

## 🆘 Support

- **Issues**: GitHub Issues
- **Documentation**: README.md
- **Email**: support@obsora.com
