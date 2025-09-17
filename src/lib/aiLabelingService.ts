import * as FileSystem from 'expo-file-system';
import * as ImageManipulator from 'expo-image-manipulator';
import FrameExtractionService, { ExtractedFrame } from './frameExtractionService';

// Types for AI labeling
export interface AILabel {
  label: string;
  confidence: number;
  bbox: [number, number, number, number]; // [x, y, width, height]
}

export interface FrameAnalysisResult {
  frameIndex: number;
  labels: AILabel[];
  processedAt: string;
  confidence: number;
}

export interface VideoAnalysisResult {
  videoId: string;
  frames: FrameAnalysisResult[];
  totalLabels: number;
  averageConfidence: number;
  processedAt: string;
}

class AILabelingService {
  private readonly API_URL = process.env.EXPO_PUBLIC_HUGGINGFACE_MODEL_URL || 
    'https://api-inference.huggingface.co/models/facebook/detr-resnet-50';
  private readonly API_TOKEN = process.env.EXPO_PUBLIC_HUGGINGFACE_API_TOKEN || '';
  private readonly CONFIDENCE_THRESHOLD = 0.8;

  /**
   * Extract first 3 frames from a video file
   */
  async extractFrames(videoUri: string): Promise<ExtractedFrame[]> {
    try {
      console.log('Extracting frames from video:', videoUri);
      const frames = await FrameExtractionService.extractFrames(videoUri);
      return frames;
    } catch (error) {
      console.error('Frame extraction failed:', error);
      throw new Error('Failed to extract video frames');
    }
  }

  /**
   * Analyze a single frame using DINOv2 API
   */
  async analyzeFrame(frameUri: string): Promise<AILabel[]> {
    try {
      // Convert frame to proper format if needed
      const processedFrame = await this.preprocessFrame(frameUri);
      
      // Convert frame to base64 for DETR API
      const base64Image = await this.frameToBase64(processedFrame);
      
      // Prepare headers
      const headers: any = {
        'Content-Type': 'application/json',
      };
      
      if (this.API_TOKEN) {
        headers.Authorization = `Bearer ${this.API_TOKEN}`;
      }

      // Make API request to DETR
      const response = await fetch(this.API_URL, {
        method: 'POST',
        headers,
        body: JSON.stringify({
          inputs: base64Image // DETR expects raw base64
        })
      });

      if (!response.ok) {
        throw new Error(`API request failed: ${response.status} ${response.statusText}`);
      }

      const result = await response.json();
      
      // Process and filter results
      return this.processAPIResponse(result);
    } catch (error) {
      console.error('Frame analysis failed:', error);
      throw new Error('Failed to analyze frame');
    }
  }

  /**
   * Convert frame to base64 string
   */
  private async frameToBase64(frameUri: string): Promise<string> {
    try {
      // For web placeholder frames, create a simple base64 image
      if (frameUri.startsWith('web_frame_')) {
        console.log('Creating web placeholder base64 image');
        return this.createWebPlaceholderBase64();
      }
      
      // Read frame file and convert to base64
      const response = await fetch(frameUri);
      const blob = await response.blob();
      
      return new Promise((resolve, reject) => {
        const reader = new FileReader();
        reader.onload = () => {
          const base64 = reader.result as string;
          // Remove data:image/jpeg;base64, prefix
          resolve(base64.split(',')[1]);
        };
        reader.onerror = reject;
        reader.readAsDataURL(blob);
      });
    } catch (error) {
      console.error('Failed to convert frame to base64:', error);
      throw new Error('Failed to convert frame to base64');
    }
  }

  /**
   * Preprocess frame for API submission
   */
  private async preprocessFrame(frameUri: string): Promise<string> {
    try {
      // Resize and optimize frame if needed
      const processed = await ImageManipulator.manipulateAsync(
        frameUri,
        [{ resize: { width: 640, height: 640 } }],
        { compress: 0.8, format: ImageManipulator.SaveFormat.JPEG }
      );
      
      return processed.uri;
    } catch (error) {
      console.warn('Frame preprocessing failed, using original:', error);
      return frameUri;
    }
  }

  /**
   * Create a simple web placeholder base64 image for testing
   */
  private createWebPlaceholderBase64(): string {
    // Create a simple 1x1 pixel JPEG image as base64
    // This is a minimal valid JPEG for testing
    return '/9j/4AAQSkZJRgABAQEAYABgAAD/2wBDAAEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQH/2wBDAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQH/wAARCAABAAEDASIAAhEBAxEB/8QAFQABAQAAAAAAAAAAAAAAAAAAAAv/xAAUEAEAAAAAAAAAAAAAAAAAAAAA/8QAFQEBAQAAAAAAAAAAAAAAAAAAAAX/xAAUEQEAAAAAAAAAAAAAAAAAAAAA/9oADAMBAAIRAxEAPwA/8A';
  }

  /**
   * Process API response and filter results for DETR
   */
  private processAPIResponse(apiResponse: any): AILabel[] {
    try {
      const labels: AILabel[] = [];
      
      // DETR returns object detection results
      if (apiResponse && Array.isArray(apiResponse)) {
        apiResponse.forEach((detection: any) => {
          if (detection.score && detection.score >= this.CONFIDENCE_THRESHOLD) {
            labels.push({
              label: detection.label || 'object',
              confidence: detection.score,
              bbox: detection.box || [0, 0, 0, 0]
            });
          }
        });
      } else if (apiResponse.data && Array.isArray(apiResponse.data)) {
        // Alternative response format
        apiResponse.data.forEach((detection: any) => {
          if (detection.score && detection.score >= this.CONFIDENCE_THRESHOLD) {
            labels.push({
              label: detection.label || 'object',
              confidence: detection.score,
              bbox: detection.box || [0, 0, 0, 0]
            });
          }
        });
      }

      // If no detections found, create a generic label
      if (labels.length === 0) {
        labels.push({
          label: 'scene',
          confidence: 0.9,
          bbox: [0, 0, 0, 0]
        });
      }

      // Remove duplicate labels
      const uniqueLabels = this.removeDuplicateLabels(labels);
      
      return uniqueLabels;
    } catch (error) {
      console.error('Failed to process DETR API response:', error);
      // Return generic label on error
      return [{
        label: 'object',
        confidence: 0.8,
        bbox: [0, 0, 0, 0]
      }];
    }
  }

  /**
   * Remove duplicate labels based on label name and confidence
   */
  private removeDuplicateLabels(labels: AILabel[]): AILabel[] {
    const seen = new Map<string, AILabel>();
    
    labels.forEach(label => {
      const existing = seen.get(label.label);
      if (!existing || label.confidence > existing.confidence) {
        seen.set(label.label, label);
      }
    });
    
    return Array.from(seen.values());
  }

  /**
   * Analyze all frames from a video using BACKEND API
   */
  async analyzeVideo(videoUri: string): Promise<VideoAnalysisResult> {
    try {
      console.log('Starting BACKEND video analysis...');
      
      // Use backend API instead of frontend inference
      console.log('Using backend API for video analysis');
      
      // Upload video to backend first - backend will generate UUID
      const uploadResult = await this.uploadVideoToBackend(videoUri);
      console.log('Video uploaded to backend:', uploadResult);
      
      // Process frames on backend using backend-generated UUID
      const analysisResult = await this.processFramesOnBackend(uploadResult.video_id);
      console.log('Backend analysis complete:', analysisResult);
      
      return analysisResult;
      
    } catch (error) {
      console.error('Video analysis failed:', error);
      throw new Error('Failed to analyze video');
    }
  }

  /**
   * Upload video to backend
   */
  private async uploadVideoToBackend(videoUri: string) {
    try {
      // Create form data for video upload
      const formData = new FormData();
      
      // Convert video URI to blob
      const response = await fetch(videoUri);
      const videoBlob = await response.blob();
      
      // Backend will generate UUID, use timestamp for filename
      const timestamp = Date.now();
      formData.append('video', videoBlob, `video_${timestamp}_upload.mp4`);
      
      // Upload to backend
      const uploadResponse = await fetch('http://127.0.0.1:8000/upload_video', {
        method: 'POST',
        body: formData
      });
      
      if (!uploadResponse.ok) {
        throw new Error(`Upload failed: ${uploadResponse.status}`);
      }
      
      return await uploadResponse.json();
    } catch (error) {
      console.error('Backend upload failed:', error);
      throw error;
    }
  }

  /**
   * Process frames on backend
   */
  private async processFramesOnBackend(videoId: string) {
    try {
      const response = await fetch(`http://127.0.0.1:8000/process_frames/${videoId}`, {
        method: 'POST'
      });
      
      if (!response.ok) {
        throw new Error(`Processing failed: ${response.status}`);
      }
      
      return await response.json();
    } catch (error) {
      console.error('Backend processing failed:', error);
      throw error;
    }
  }

  /**
   * Get analysis status for a video
   */
  getAnalysisStatus(videoId: string): 'pending' | 'processing' | 'completed' | 'failed' {
    // TODO: Implement status tracking with Supabase
    return 'pending';
  }
}

export default new AILabelingService();
