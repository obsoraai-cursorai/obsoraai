import { supabase } from './supabase';

export interface VideoAnalysisResult {
  frames: Array<{
    frame_number: number;
    objects: Array<{
      label: string;
      confidence: number;
      bbox: [number, number, number, number]; // [x, y, width, height]
    }>;
  }>;
  metadata: {
    total_frames: number;
    total_objects: number;
    processing_time: number;
    model_version: string;
  };
}

export interface VideoMetadata {
  id?: string;
  user_id: string;
  title?: string;
  description?: string;
  duration?: number;
  status: string;
  analysis_result?: VideoAnalysisResult;
  created_at?: string;
}

class VideoService {
  private readonly STORAGE_KEY = 'obscuro_videos';

  async saveVideoAnalysis(
    videoId: string,
    analysisResult: VideoAnalysisResult,
    videoTitle?: string,
    description?: string
  ): Promise<string> {
    try {
      console.log('🔍 VideoService: Starting to save video analysis:', videoId);
      
      // Get current user
      const { data: { user }, error: userError } = await supabase.auth.getUser();
      if (userError || !user) {
        console.error('❌ VideoService: User not authenticated:', userError);
        throw new Error('User not authenticated');
      }

      const videoMetadata: VideoMetadata = {
        user_id: user.id,
        title: videoTitle || `Video ${videoId}`,
        description: description || 'AI analyzed video',
        status: 'completed',
        analysis_result: analysisResult,
      };

      console.log('🔍 VideoService: Inserting video metadata into Supabase:', videoMetadata);
      
      // Insert into videos table
      const { data, error } = await supabase
        .from('videos')
        .insert([videoMetadata])
        .select()
        .single();

      if (error) {
        console.error('❌ VideoService: Supabase insert error:', error);
        // Fallback: Save to localStorage for testing
        console.log('🔄 VideoService: Falling back to localStorage...');
        return this.saveToLocalStorage(videoId, analysisResult, videoTitle, description);
      }

      console.log('✅ VideoService: Video analysis saved successfully to Supabase:', data.id);
      
      // Also save to localStorage as backup
      try {
        this.saveToLocalStorage(videoId, analysisResult, videoTitle, description);
        console.log('✅ VideoService: Also saved to localStorage as backup');
      } catch (localError) {
        console.log('⚠️ VideoService: localStorage backup failed:', localError);
      }
      
      return data.id;

    } catch (error) {
      console.error('💥 VideoService: Failed to save video analysis:', error);
      // Fallback: Save to localStorage for testing
      console.log('🔄 VideoService: Falling back to localStorage...');
      try {
        return this.saveToLocalStorage(videoId, analysisResult, videoTitle, description);
      } catch (localError) {
        console.error('💥 VideoService: localStorage fallback also failed:', localError);
        throw new Error('Both Supabase and localStorage failed');
      }
    }
  }

  private saveToLocalStorage(
    videoId: string,
    analysisResult: VideoAnalysisResult,
    videoTitle?: string,
    description?: string
  ): string {
    try {
      const videoData = {
        id: videoId,
        title: videoTitle || `Video ${videoId}`,
        description: description || 'AI analyzed video',
        analysisResult,
        createdAt: new Date().toISOString(),
      };

      const existingVideos = this.getLocalVideos();
      existingVideos.push(videoData);
      
      localStorage.setItem(this.STORAGE_KEY, JSON.stringify(existingVideos));
      console.log('✅ VideoService: Saved to localStorage:', videoId);
      
      return videoId;
    } catch (error) {
      console.error('💥 VideoService: localStorage save failed:', error);
      throw error;
    }
  }

  async getVideos(): Promise<VideoMetadata[]> {
    try {
      console.log('🔍 VideoService: Fetching videos from Supabase...');
      
      // BYPASS AUTH - Use mock user for development
      const bypassAuth = true;
      if (bypassAuth) {
        console.log('🚀 VideoService: Bypassing auth - using mock user');
        const mockUser = { id: 'mock-user-id' };
        
        // Fetch from Supabase with mock user
        const { data, error } = await supabase
          .from('videos')
          .select('*')
          .eq('user_id', mockUser.id)
          .order('created_at', { ascending: false });

        if (error) {
          console.error('❌ VideoService: Supabase error:', error);
          console.log('🔄 VideoService: Falling back to localStorage...');
          return this.getLocalVideos();
        }

        console.log('✅ VideoService: Fetched videos from Supabase:', data?.length || 0);
        return data || [];
      }
      
      // Get current user
      const { data: { user }, error: userError } = await supabase.auth.getUser();
      console.log('🔍 VideoService: Current user:', user?.id);
      
      if (userError || !user) {
        console.error('❌ VideoService: User not authenticated:', userError);
        console.log('🔄 VideoService: Falling back to localStorage...');
        return this.getLocalVideos();
      }

      console.log('🔍 VideoService: User authenticated, fetching from Supabase...');
      
      // Fetch from Supabase
      const { data, error } = await supabase
        .from('videos')
        .select('*')
        .eq('user_id', user.id)
        .order('created_at', { ascending: false });

      console.log('🔍 VideoService: Supabase query result:', { data, error });

      if (error) {
        console.error('❌ VideoService: Supabase fetch error:', error);
        console.log('🔄 VideoService: Falling back to localStorage...');
        return this.getLocalVideos();
      }

      console.log('✅ VideoService: Fetched videos from Supabase:', data?.length || 0);
      console.log('✅ VideoService: Videos data:', data);
      
      if (data && Array.isArray(data)) {
        return data;
      } else {
        console.warn('⚠️ VideoService: Supabase returned non-array data:', data);
        return [];
      }

    } catch (error) {
      console.error('💥 VideoService: Failed to fetch videos:', error);
      return this.getLocalVideos();
    }
  }

  private getLocalVideos(): VideoMetadata[] {
    try {
      const stored = localStorage.getItem(this.STORAGE_KEY);
      if (stored) {
        const videos = JSON.parse(stored);
        console.log('📱 VideoService: Retrieved from localStorage:', videos.length);
        return videos;
      }
      return [];
    } catch (error) {
      console.error('💥 VideoService: localStorage read failed:', error);
      return [];
    }
  }

  async deleteVideo(videoId: string): Promise<boolean> {
    try {
      console.log('🗑️ VideoService: Deleting video:', videoId);
      
      // Get current user
      const { data: { user }, error: userError } = await supabase.auth.getUser();
      if (userError || !user) {
        console.error('❌ VideoService: User not authenticated:', userError);
        return this.deleteLocalVideo(videoId);
      }

      // Delete from Supabase
      const { error } = await supabase
        .from('videos')
        .delete()
        .eq('id', videoId)
        .eq('user_id', user.id);

      if (error) {
        console.error('❌ VideoService: Supabase delete error:', error);
        return this.deleteLocalVideo(videoId);
      }

      console.log('✅ VideoService: Video deleted from Supabase:', videoId);
      
      // Also delete from localStorage
      this.deleteLocalVideo(videoId);
      
      return true;

    } catch (error) {
      console.error('💥 VideoService: Failed to delete video:', error);
      return this.deleteLocalVideo(videoId);
    }
  }

  private deleteLocalVideo(videoId: string): boolean {
    try {
      const existingVideos = this.getLocalVideos();
      const filteredVideos = existingVideos.filter(video => video.id !== videoId);
      localStorage.setItem(this.STORAGE_KEY, JSON.stringify(filteredVideos));
      console.log('✅ VideoService: Deleted from localStorage:', videoId);
      return true;
    } catch (error) {
      console.error('💥 VideoService: localStorage delete failed:', error);
      return false;
    }
  }

  async getVideoById(videoId: string): Promise<VideoMetadata | null> {
    try {
      console.log('🔍 VideoService: Fetching video by ID:', videoId);
      
      // Get current user
      const { data: { user }, error: userError } = await supabase.auth.getUser();
      if (userError || !user) {
        console.error('❌ VideoService: User not authenticated:', userError);
        return this.getLocalVideoById(videoId);
      }

      // Fetch from Supabase
      const { data, error } = await supabase
        .from('videos')
        .select('*')
        .eq('id', videoId)
        .eq('user_id', user.id)
        .single();

      if (error) {
        console.error('❌ VideoService: Supabase fetch error:', error);
        return this.getLocalVideoById(videoId);
      }

      console.log('✅ VideoService: Fetched video from Supabase:', data?.id);
      return data;

    } catch (error) {
      console.error('💥 VideoService: Failed to fetch video:', error);
      return this.getLocalVideoById(videoId);
    }
  }

  private getLocalVideoById(videoId: string): VideoMetadata | null {
    try {
      const videos = this.getLocalVideos();
      const video = videos.find(v => v.id === videoId);
      console.log('📱 VideoService: Retrieved from localStorage:', video?.id || 'not found');
      return video || null;
    } catch (error) {
      console.error('💥 VideoService: localStorage read failed:', error);
      return null;
    }
  }

  async updateVideoStatus(
    videoId: string,
    status: string,
    reviewNotes?: string
  ): Promise<boolean> {
    try {
      console.log('🔄 VideoService: Updating video status:', { videoId, status, reviewNotes });
      
      // Get current user
      const { data: { user }, error: userError } = await supabase.auth.getUser();
      if (userError || !user) {
        console.error('❌ VideoService: User not authenticated:', userError);
        return this.updateLocalVideoStatus(videoId, status, reviewNotes);
      }

      // Update in Supabase
      const updateData: any = {
        status,
        updated_at: new Date().toISOString()
      };

      if (reviewNotes) {
        updateData.review_notes = reviewNotes;
        updateData.reviewed_at = new Date().toISOString();
        updateData.reviewed_by = user.id;
      }

      const { error } = await supabase
        .from('videos')
        .update(updateData)
        .eq('id', videoId)
        .eq('user_id', user.id);

      if (error) {
        console.error('❌ VideoService: Supabase update error:', error);
        return this.updateLocalVideoStatus(videoId, status, reviewNotes);
      }

      console.log('✅ VideoService: Video status updated in Supabase:', videoId);
      
      // Also update localStorage
      this.updateLocalVideoStatus(videoId, status, reviewNotes);
      
      return true;

    } catch (error) {
      console.error('💥 VideoService: Failed to update video status:', error);
      return this.updateLocalVideoStatus(videoId, status, reviewNotes);
    }
  }

  private updateLocalVideoStatus(
    videoId: string,
    status: string,
    reviewNotes?: string
  ): boolean {
    try {
      const existingVideos = this.getLocalVideos();
      const videoIndex = existingVideos.findIndex(video => video.id === videoId);
      
      if (videoIndex !== -1) {
        existingVideos[videoIndex].status = status;
        
        if (reviewNotes) {
          existingVideos[videoIndex].review_notes = reviewNotes;
          existingVideos[videoIndex].reviewed_at = new Date().toISOString();
        }
        
        localStorage.setItem(this.STORAGE_KEY, JSON.stringify(existingVideos));
        console.log('✅ VideoService: Updated status in localStorage:', videoId);
        return true;
      }
      
      return false;
    } catch (error) {
      console.error('💥 VideoService: localStorage update failed:', error);
      return false;
    }
  }

  // Real-time updates için localStorage polling fallback
  subscribeToVideoUpdates(callback: (videos: VideoMetadata[]) => void): () => void {
    console.log('🔄 VideoService: Real-time updates başlatıldı (localStorage polling)');
    
    // İlk çağrı
    const videos = this.getLocalVideos();
    callback(videos);
    
    // Her 5 saniyede bir güncelle
    const interval = setInterval(() => {
      const updatedVideos = this.getLocalVideos();
      callback(updatedVideos);
    }, 5000);
    
    // Cleanup function
    return () => {
      clearInterval(interval);
      console.log('🔄 VideoService: Real-time updates durduruldu');
    };
  }
}

export const videoService = new VideoService();
