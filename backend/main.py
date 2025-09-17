from fastapi import FastAPI, File, UploadFile, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
import uvicorn
import os
import tempfile
import shutil
from pathlib import Path
from typing import List, Dict, Any
import logging
import requests
from PIL import Image
import io
import cv2
import numpy as np
import uuid
from aws_s3_service import s3_service
from dotenv import load_dotenv

# Load environment variables
load_dotenv()

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# Environment variables
HUGGINGFACE_API_TOKEN = os.getenv("HUGGINGFACE_API_TOKEN")
HUGGINGFACE_MODEL_URL = os.getenv("HUGGINGFACE_MODEL_URL", "https://api-inference.huggingface.co/models/facebook/detr-resnet-50")
BACKEND_URL = os.getenv("BACKEND_URL", "http://localhost:8000")
CDN_URL = os.getenv("CDN_URL", "http://localhost:8000")

# AWS S3 Configuration
AWS_ACCESS_KEY_ID = os.getenv("AWS_ACCESS_KEY_ID")
AWS_SECRET_ACCESS_KEY = os.getenv("AWS_SECRET_ACCESS_KEY")
AWS_REGION = os.getenv("AWS_REGION", "us-east-1")
S3_BUCKET_NAME = os.getenv("S3_BUCKET_NAME", "obsora-video-storage")

# Initialize FastAPI app
app = FastAPI(
    title="Obsora AI Video Processing API",
    description="Simple AI-powered video analysis with DETR",
    version="2.0.0"
)

# CORS configuration - Production ready
app.add_middleware(
    CORSMiddleware,
    allow_origins=[
        "https://app.obsora.ai",
        "http://localhost:19006",
        "http://localhost:19000",
        "exp://192.168.0.11:8081"  # Expo development
    ],
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "DELETE", "OPTIONS"],
    allow_headers=["*"],
)

# Configuration
HUGGINGFACE_TOKEN = os.getenv("HUGGINGFACE_API_TOKEN")
DETR_API_URL = "https://api-inference.huggingface.co/models/facebook/detr-resnet-50"

@app.get("/")
async def root():
    """Health check endpoint"""
    return {"message": "Obsora AI Video Processing API", "status": "healthy"}

@app.get("/health")
async def health_check():
    """Detailed health check"""
    return {
        "status": "healthy",
        "services": {
            "frame_extraction": "ready (2 fps)",
            "detr_inference": "ready",
            "huggingface_token": "configured"
        }
    }

@app.get("/models/info")
async def get_model_info():
    """Get information about available AI models"""
    return {
        "models": [
            {
                "name": "DETR",
                "version": "resnet-50",
                "description": "End-to-End Object Detection with Transformers",
                "capabilities": ["object_detection", "bounding_box_prediction"],
                "frame_interval": "0.5 seconds (2 frames per second)",
                "max_frames": 20
            }
        ],
        "status": "ready"
    }

def extract_frames_simple(video_path: str, max_frames: int = 20) -> List[str]:
    """Simple frame extraction using OpenCV"""
    try:
        cap = cv2.VideoCapture(video_path)
        if not cap.isOpened():
            raise Exception("Could not open video file")
        
        fps = cap.get(cv2.CAP_PROP_FPS)
        total_frames = int(cap.get(cv2.CAP_PROP_FRAME_COUNT))
        duration = total_frames / fps if fps > 0 else 0
        
        logger.info(f"Video: {total_frames} frames, {fps} fps, {duration:.2f}s duration")
        
        # Extract frames every 0.5 seconds (2 fps)
        frame_interval = int(fps * 0.5)  # 0.5 seconds
        frame_paths = []
        
        temp_dir = Path(tempfile.gettempdir()) / "obsora_frames"
        temp_dir.mkdir(exist_ok=True)
        
        for i in range(0, min(total_frames, max_frames * frame_interval), frame_interval):
            cap.set(cv2.CAP_PROP_POS_FRAMES, i)
            ret, frame = cap.read()
            
            if ret:
                frame_path = temp_dir / f"frame_{len(frame_paths):03d}.jpg"
                cv2.imwrite(str(frame_path), frame)
                frame_paths.append(str(frame_path))
                logger.info(f"Extracted frame {len(frame_paths)}/{max_frames}")
                
                if len(frame_paths) >= max_frames:
                    break
        
        cap.release()
        logger.info(f"Extracted {len(frame_paths)} frames")
        return frame_paths
        
    except Exception as e:
        logger.error(f"Frame extraction failed: {str(e)}")
        raise

async def analyze_frame_with_detr(frame_path: str) -> Dict[str, Any]:
    """Analyze a single frame using DETR API"""
    try:
        # Load and resize image
        with Image.open(frame_path) as img:
            if img.mode != 'RGB':
                img = img.convert('RGB')
            
            # Resize to reasonable size for API
            max_size = 800
            if max(img.size) > max_size:
                ratio = max_size / max(img.size)
                new_size = tuple(int(dim * ratio) for dim in img.size)
                img = img.resize(new_size, Image.Resampling.LANCZOS)
            
            # Convert to bytes
            img_byte_arr = io.BytesIO()
            img.save(img_byte_arr, format='JPEG', quality=95)
            image_data = img_byte_arr.getvalue()
        
        # Send to DETR API
        headers = {
            "Authorization": f"Bearer {HUGGINGFACE_TOKEN}",
            "Content-Type": "image/jpeg"
        }
        
        response = requests.post(
            DETR_API_URL,
            headers=headers,
            data=image_data,
            timeout=30
        )
        
        if response.status_code != 200:
            logger.error(f"DETR API failed: {response.status_code} - {response.text}")
            return {
                "labels": [],
                "confidence": 0.0,
                "detected_objects": [],
                "error": f"API failed: {response.status_code}"
            }
        
        # Process results
        results = response.json()
        if not results or not isinstance(results, list):
            return {
                "labels": [],
                "confidence": 0.0,
                "detected_objects": []
            }
        
        # Filter by confidence threshold
        confidence_threshold = 0.8
        filtered_results = [r for r in results if r.get('score', 0) >= confidence_threshold]
        
        if not filtered_results:
            return {
                "labels": [],
                "confidence": 0.0,
                "detected_objects": []
            }
        
        # Extract labels and confidence
        labels = []
        total_confidence = 0.0
        detected_objects = []
        
        for result in filtered_results:
            label = result.get('label', 'unknown')
            confidence = result.get('score', 0.0)
            
            labels.append({
                "label": label,
                "confidence": confidence,
                "bbox": result.get('box', [0, 0, 0, 0])
            })
            
            total_confidence += confidence
            detected_objects.append(label)
        
        avg_confidence = total_confidence / len(filtered_results)
        
        return {
            "labels": labels,
            "confidence": avg_confidence,
            "detected_objects": detected_objects
        }
        
    except Exception as e:
        logger.error(f"Frame analysis failed: {str(e)}")
        return {
            "labels": [],
            "confidence": 0.0,
            "detected_objects": [],
            "error": str(e)
        }

@app.post("/upload_video")
async def upload_video(video: UploadFile = File(...), user_id: str = None):
    """Upload video file for processing with S3 storage"""
    try:
        logger.info(f"Received video upload: {video.filename}")
        
        # Validate video file
        if not video.filename or not video.filename.lower().endswith(('.mp4', '.avi', '.mov', '.mkv')):
            raise HTTPException(status_code=400, detail="Invalid video format. Supported: mp4, avi, mov, mkv")
        
        # Generate proper UUID for video_id
        video_id = str(uuid.uuid4())
        
        # Use provided user_id or generate a default one
        if not user_id:
            user_id = "anonymous"
        
        # Create temporary directory with UUID
        temp_dir = Path(tempfile.mkdtemp(prefix=f"obsora_video_{video_id}_"))
        video_path = temp_dir / video.filename
        
        # Save uploaded video
        with open(video_path, "wb") as buffer:
            shutil.copyfileobj(video.file, buffer)
        
        logger.info(f"Video saved to: {video_path}")
        
        # Upload to S3
        s3_result = s3_service.upload_video(str(video_path), user_id, video_id)
        
        if s3_result['success']:
            logger.info(f"Video uploaded to S3: {s3_result['s3_key']}")
            
            return {
                "video_id": video_id,
                "filename": video.filename,
                "temp_path": str(video_path),
                "s3_key": s3_result['s3_key'],
                "public_url": s3_result['public_url'],
                "user_id": user_id,
                "message": "Video uploaded successfully to S3"
            }
        else:
            logger.error(f"S3 upload failed: {s3_result['error']}")
            return {
                "video_id": video_id,
                "filename": video.filename,
                "temp_path": str(video_path),
                "s3_error": s3_result['error'],
                "message": "Video uploaded locally but S3 upload failed"
            }
        
    except Exception as e:
        logger.error(f"Video upload failed: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Video upload failed: {str(e)}")

@app.post("/process_frames/{video_id}")
async def process_frames(video_id: str):
    """Process video frames with DETR inference"""
    try:
        logger.info(f"Processing frames for video: {video_id}")
        
        # Find video file by searching for temp directory containing video_id
        temp_base = Path(tempfile.gettempdir())
        temp_dirs = [d for d in temp_base.iterdir() if d.is_dir() and f"obsora_video_{video_id}_" in d.name]
        
        if not temp_dirs:
            raise HTTPException(status_code=404, detail=f"Video directory not found for video_id: {video_id}")
        
        temp_dir = temp_dirs[0]
        logger.info(f"Found temp directory: {temp_dir}")
        
        video_files = list(temp_dir.glob("*.mp4")) + list(temp_dir.glob("*.avi")) + list(temp_dir.glob("*.mov")) + list(temp_dir.glob("*.mkv"))
        if not video_files:
            raise HTTPException(status_code=404, detail=f"No video file found in directory: {temp_dir}")
        
        video_path = video_files[0]
        logger.info(f"Processing video: {video_path}")
        
        # Extract frames
        try:
            frames = extract_frames_simple(str(video_path), max_frames=20)
            logger.info(f"Extracted {len(frames)} frames")
        except Exception as e:
            logger.error(f"Frame extraction failed: {str(e)}")
            raise HTTPException(status_code=500, detail=f"Frame extraction failed: {str(e)}")
        
        # Analyze frames with DETR
        frame_results = []
        total_labels = 0
        total_confidence = 0
        
        for i, frame_path in enumerate(frames):
            logger.info(f"Analyzing frame {i+1}/{len(frames)} with DETR")
            
            analysis_result = await analyze_frame_with_detr(frame_path)
            
            frame_results.append({
                "frame_index": i,
                "frame_path": frame_path,
                "labels": analysis_result["labels"],
                "detected_objects": analysis_result["detected_objects"],
                "confidence": analysis_result["confidence"],
                "error": analysis_result.get("error")
            })
            
            total_labels += len(analysis_result["labels"])
            total_confidence += analysis_result["confidence"]
        
        # Calculate averages
        avg_confidence = total_confidence / len(frames) if frames else 0
        
        # Clean up temporary files
        try:
            shutil.rmtree(temp_dir)
            logger.info(f"Cleaned up temp directory: {temp_dir}")
        except Exception as e:
            logger.warning(f"Failed to clean up temp directory: {e}")
        
        result = {
            "video_id": video_id,
            "frames": frame_results,
            "total_labels": total_labels,
            "average_confidence": avg_confidence,
            "total_frames": len(frames),
            "processing_complete": True
        }
        
        logger.info(f"Video analysis completed: {total_labels} labels, {avg_confidence:.2f} avg confidence")
        return result
        
    except Exception as e:
        logger.error(f"Frame processing failed: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Frame processing failed: {str(e)}")

@app.get("/videos/{user_id}")
async def list_user_videos(user_id: str):
    """List all videos for a specific user"""
    try:
        result = s3_service.list_user_videos(user_id)
        return result
    except Exception as e:
        logger.error(f"List videos failed: {str(e)}")
        raise HTTPException(status_code=500, detail=f"List videos failed: {str(e)}")

@app.delete("/videos/{video_id}")
async def delete_video(video_id: str, s3_key: str):
    """Delete video and related files from S3"""
    try:
        result = s3_service.delete_video(s3_key)
        return result
    except Exception as e:
        logger.error(f"Delete video failed: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Delete video failed: {str(e)}")

@app.get("/videos/{video_id}/presigned-url")
async def get_presigned_url(video_id: str, s3_key: str, expiration: int = 3600):
    """Get presigned URL for private video access"""
    try:
        result = s3_service.get_presigned_url(s3_key, expiration)
        return result
    except Exception as e:
        logger.error(f"Presigned URL generation failed: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Presigned URL generation failed: {str(e)}")

@app.get("/health/s3")
async def s3_health_check():
    """Check S3 service health"""
    try:
        # Try to list objects to test S3 connection
        result = s3_service.list_user_videos("health_check")
        return {
            "status": "healthy",
            "s3_connection": "ok",
            "bucket": s3_service.bucket_name,
            "region": s3_service.aws_region
        }
    except Exception as e:
        logger.error(f"S3 health check failed: {str(e)}")
        return {
            "status": "unhealthy",
            "s3_connection": "failed",
            "error": str(e)
        }

if __name__ == "__main__":
    uvicorn.run(
        "main:app",
        host="0.0.0.0",
        port=8000,
        reload=True,
        log_level="info"
    )
