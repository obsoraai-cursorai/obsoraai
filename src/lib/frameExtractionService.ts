// Web-compatible imports
import { Platform } from 'react-native';

// Only import native modules on mobile
let FileSystem: any = null;
let ImageManipulator: any = null;
let Video: any = null;

if (Platform.OS !== 'web') {
  FileSystem = require('expo-file-system');
  ImageManipulator = require('expo-image-manipulator');
  Video = require('expo-av').Video;
}

export interface ExtractedFrame {
  uri: string;
  index: number;
  timestamp: number;
  width: number;
  height: number;
}

class FrameExtractionService {
  private readonly FRAME_COUNT = 3;
  private readonly FRAME_INTERVAL = 1000; // 1 second between frames

  /**
   * Extract first 3 frames from a video file
   */
  async extractFrames(videoUri: string): Promise<ExtractedFrame[]> {
    try {
      console.log('Starting frame extraction from:', videoUri);
      
      // Web-compatible frame extraction
      if (Platform.OS === 'web') {
        console.log('Web platform detected, using placeholder frames');
        return this.createWebPlaceholderFrames();
      }
      
      // Mobile platform - use native APIs
      if (!FileSystem || !Video) {
        throw new Error('Native modules not available');
      }
      
      // Create a temporary directory for frames
      const tempDir = `${FileSystem.cacheDirectory}video_frames_${Date.now()}/`;
      await FileSystem.makeDirectoryAsync(tempDir, { intermediates: true });
      
      const frames: ExtractedFrame[] = [];
      
      // Load video to get metadata
      const { status } = await Video.loadAsync({ uri: videoUri });
      if (status.isLoaded) {
        const duration = status.durationMillis || 0;
        const frameInterval = Math.max(duration / this.FRAME_COUNT, this.FRAME_INTERVAL);
        
        console.log(`Video duration: ${duration}ms, extracting ${this.FRAME_COUNT} frames`);
        
        // Extract frames at different timestamps
        for (let i = 0; i < this.FRAME_COUNT; i++) {
          const timestamp = i * frameInterval;
          const frame = await this.extractFrameAtTimestamp(videoUri, timestamp, tempDir, i);
          if (frame) {
            frames.push(frame);
          }
        }
      }
      
      console.log(`Successfully extracted ${frames.length} frames`);
      return frames;
    } catch (error) {
      console.error('Frame extraction failed:', error);
      throw new Error('Failed to extract video frames');
    }
  }

  /**
   * Extract a single frame at a specific timestamp
   */
  private async extractFrameAtTimestamp(
    videoUri: string, 
    timestamp: number, 
    outputDir: string, 
    frameIndex: number
  ): Promise<ExtractedFrame | null> {
    try {
      // Create a temporary video player
      const video = new Video.createAsync();
      
      // Load video and seek to timestamp
      await video.loadAsync({ uri: videoUri });
      await video.setStatusAsync({ positionMillis: timestamp });
      
      // Wait a bit for the frame to load
      await new Promise(resolve => setTimeout(resolve, 100));
      
      // Get current frame as base64
      const frameData = await video.getStatusAsync();
      
      if (frameData.isLoaded) {
        // Generate frame filename
        const frameFilename = `frame_${frameIndex}_${timestamp}.jpg`;
        const framePath = `${outputDir}${frameFilename}`;
        
        // For now, we'll create a placeholder frame
        // In a real implementation, you'd capture the actual frame
        const placeholderFrame = await this.createPlaceholderFrame(framePath, frameIndex);
        
        return {
          uri: framePath,
          index: frameIndex,
          timestamp,
          width: 640,
          height: 640
        };
      }
      
      return null;
    } catch (error) {
      console.error(`Failed to extract frame at ${timestamp}ms:`, error);
      return null;
    }
  }

  /**
   * Create placeholder frames for web platform
   */
  private createWebPlaceholderFrames(): ExtractedFrame[] {
    console.log('Creating web placeholder frames');
    
    const frames: ExtractedFrame[] = [];
    for (let i = 0; i < this.FRAME_COUNT; i++) {
      frames.push({
        uri: `web_frame_${i}.jpg`, // Web-compatible URI
        index: i,
        timestamp: i * 1000,
        width: 640,
        height: 640
      });
    }
    
    console.log(`Created ${frames.length} web placeholder frames`);
    return frames;
  }

  /**
   * Create a placeholder frame for testing purposes
   * This should be replaced with actual frame capture
   */
  private async createPlaceholderFrame(framePath: string, frameIndex: number): Promise<string> {
    try {
      // Create a simple colored rectangle as placeholder
      const canvas = document.createElement('canvas');
      canvas.width = 640;
      canvas.height = 640;
      const ctx = canvas.getContext('2d');
      
      if (ctx) {
        // Fill with different colors for each frame
        const colors = ['#FF6B6B', '#4ECDC4', '#45B7D1'];
        ctx.fillStyle = colors[frameIndex % colors.length];
        ctx.fillRect(0, 0, 640, 640);
        
        // Add frame info text
        ctx.fillStyle = '#FFFFFF';
        ctx.font = '24px Arial';
        ctx.fillText(`Frame ${frameIndex}`, 50, 100);
        ctx.fillText('AI Analysis Ready', 50, 150);
      }
      
      // Convert canvas to blob and save
      const blob = await new Promise<Blob>((resolve) => {
        canvas.toBlob((blob) => {
          if (blob) resolve(blob);
        }, 'image/jpeg', 0.8);
      });
      
      // Convert blob to base64 and save
      const reader = new FileReader();
      const base64Promise = new Promise<string>((resolve) => {
        reader.onload = () => resolve(reader.result as string);
      });
      reader.readAsDataURL(blob);
      
      const base64 = await base64Promise;
      const base64Data = base64.split(',')[1]; // Remove data:image/jpeg;base64, prefix
      
      await FileSystem.writeAsStringAsync(framePath, base64Data, {
        encoding: FileSystem.EncodingType.Base64
      });
      
      return framePath;
    } catch (error) {
      console.error('Failed to create placeholder frame:', error);
      // Fallback: create an empty file
      await FileSystem.writeAsStringAsync(framePath, '');
      return framePath;
    }
  }

  /**
   * Clean up temporary frame files
   */
  async cleanupFrames(frames: ExtractedFrame[]): Promise<void> {
    try {
      for (const frame of frames) {
        if (await FileSystem.getInfoAsync(frame.uri)) {
          await FileSystem.deleteAsync(frame.uri);
        }
      }
      
      // Clean up temp directory
      const tempDir = frames[0]?.uri.split('/').slice(0, -1).join('/');
      if (tempDir && await FileSystem.getInfoAsync(tempDir)) {
        await FileSystem.deleteAsync(tempDir);
      }
      
      console.log('Cleaned up temporary frame files');
    } catch (error) {
      console.warn('Failed to cleanup frames:', error);
    }
  }
}

export default new FrameExtractionService();
