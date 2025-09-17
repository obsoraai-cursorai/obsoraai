import * as FileSystem from 'expo-file-system';
import { supabase } from './supabase';

// Backend API Configuration - Using Supabase as backend
const BACKEND_BASE_URL = 'http://localhost:8000'; // Development (Browser compatible)
// const BACKEND_BASE_URL = 'https://your-production-backend.com'; // Production

export interface BackendHealthResponse {
  status: string;
  message: string;
}

export interface VideoUploadResponse {
  video_id: string;
  filename: string;
  temp_path: string;
  message: string;
  uploaded_at?: string;
}

export interface FrameAnalysisResponse {
  frame_index: number;
  frame_path: string;
  labels: Array<{
    label: string;
    confidence: number;
    bbox: number[];
  }>;
  features: number[];
  confidence: number;
  processed_at: string;
}

export interface VideoAnalysisResult {
  video_id: string;
  frames: FrameAnalysisResponse[];
  total_labels: number;
  average_confidence: number;
  processed_at?: string;
}

class BackendApiService {
  private baseUrl: string;

  constructor() {
    this.baseUrl = BACKEND_BASE_URL;
  }

  /**
   * Check backend health - Test both Supabase and FastAPI backend
   */
  async checkHealth(): Promise<BackendHealthResponse> {
    try {
      console.log('🔍 Checking backend health...');
      
      // Test FastAPI backend first
      try {
        const response = await fetch(`${this.baseUrl}/health`, {
          method: 'GET',
          headers: {
            'Content-Type': 'application/json',
          },
        });
        
        if (response.ok) {
          const healthData = await response.json();
          console.log('✅ FastAPI backend health check successful:', healthData);
          
          // Test Supabase connection with a simple auth check
          try {
            const { data: { user }, error } = await supabase.auth.getUser();
            if (error && error.message !== 'Auth session missing!') {
              console.warn('⚠️ Supabase auth check failed:', error.message);
            } else {
              console.log('✅ Supabase connection successful');
            }
          } catch (supabaseError) {
            console.warn('⚠️ Supabase connection test failed:', supabaseError);
          }
          
          return {
            status: 'healthy',
            message: 'Backend services are connected and accessible'
          };
        } else {
          throw new Error(`FastAPI backend returned ${response.status}`);
        }
      } catch (fastApiError) {
        console.error('❌ FastAPI backend health check failed:', fastApiError);
        throw new Error('FastAPI backend is not accessible');
      }
    } catch (error) {
      console.error('❌ Backend health check failed:', error);
      throw new Error('Backend is not accessible');
    }
  }

  /**
   * Upload video to backend
   */
  async uploadVideo(videoUri: string, filename: string): Promise<VideoUploadResponse> {
    try {
      console.log('Uploading video to backend:', videoUri);
      
      // Create form data
      const formData = new FormData();
      
      // Get file info
      const fileInfo = await FileSystem.getInfoAsync(videoUri);
      if (!fileInfo.exists) {
        throw new Error('Video file not found');
      }

      // Create file object for upload
      const file = {
        uri: videoUri,
        type: 'video/mp4', // Adjust based on actual video type
        name: filename,
      } as any;

      formData.append('video', file);

      // Upload to backend
      console.log('📤 Uploading video to:', `${this.baseUrl}/upload_video`);
      const response = await fetch(`${this.baseUrl}/upload_video`, {
        method: 'POST',
        body: formData,
        headers: {
          'Accept': 'application/json',
        },
        // Add timeout for browser compatibility
        signal: AbortSignal.timeout(30000), // 30 second timeout for video upload
      });

      if (!response.ok) {
        const errorText = await response.text();
        throw new Error(`Upload failed: ${response.status} - ${errorText}`);
      }

      const result = await response.json();
      console.log('Video upload successful:', result);
      return result;
    } catch (error) {
      console.error('Video upload failed:', error);
      throw error;
    }
  }

  /**
   * Process video frames with AI
   */
  async processVideoFrames(videoId: string): Promise<VideoAnalysisResult> {
    try {
      console.log('Processing video frames:', videoId);
      
      const response = await fetch(`${this.baseUrl}/process_frames/${videoId}`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
        },
      });

      if (!response.ok) {
        const errorText = await response.text();
        throw new Error(`Processing failed: ${response.status} - ${errorText}`);
      }

      const result = await response.json();
      console.log('Frame processing successful:', result);
      return result;
    } catch (error) {
      console.error('Frame processing failed:', error);
      throw error;
    }
  }

  /**
   * Get model information
   */
  async getModelInfo() {
    try {
      const response = await fetch(`${this.baseUrl}/models/info`);
      if (!response.ok) {
        throw new Error(`HTTP error! status: ${response.status}`);
      }
      return await response.json();
    } catch (error) {
      console.error('Model info failed:', error);
      throw error;
    }
  }

  /**
   * Test backend connection - Using Supabase
   */
  async testConnection(): Promise<boolean> {
    try {
      await this.checkHealth();
      return true;
    } catch (error) {
      console.error('Supabase connection test failed:', error);
      return false;
    }
  }
}

export default new BackendApiService();
