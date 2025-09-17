export interface AILabel {
  label: string;
  confidence: number;
  bbox?: [number, number, number, number]; // [xmin, ymin, xmax, ymax]
}

export interface FrameAnalysisResult {
  frame_index: number;
  frame_path: string;
  labels: AILabel[];
  detected_objects: string[];
  confidence: number;
  error?: string;
}

export interface VideoAnalysisResult {
  video_id: string;
  frames: FrameAnalysisResult[];
  total_labels: number;
  average_confidence: number;
  total_frames: number;
  processing_complete: boolean;
  created_at?: string;
  user_id?: string;
}

export interface VideoMetadata {
  id: string;
  title?: string;
  description?: string;
  duration?: number;
  frame_count?: number;
  ai_labels?: VideoAnalysisResult; // Old structure
  analysis_result?: {
    frames: Array<{
      frame_number: number;
      objects: Array<{
        label: string;
        confidence: number;
        bbox: [number, number, number, number];
      }>;
    }>;
    metadata: {
      total_frames: number;
      total_objects: number;
      processing_time: number;
      model_version: string;
      frame_rate: number;
      source: 'camera' | 'upload';
      quality_score: number;
      dataset_ready: boolean;
    };
  }; // New structure from videoService
  created_at?: string;
  updated_at?: string;
  user_id: string;
  status?: string;
  review_notes?: string;
  reviewed_at?: string;
  reviewed_by?: string;
  // Additional properties for localStorage compatibility
  createdAt?: string; // For localStorage compatibility
  analysisResult?: any; // For localStorage compatibility
}

// New interfaces for the updated system architecture

export interface DatasetExport {
  id: string;
  video_id: string;
  name: string;
  description?: string;
  format: 'COCO' | 'YOLO' | 'CSV' | 'ZIP';
  status: 'processing' | 'ready' | 'downloaded' | 'error';
  download_url?: string;
  file_size?: number;
  created_at: string;
  user_id: string;
}

export interface DatasetQuality {
  video_id: string;
  quality_score: number;
  frame_count: number;
  object_count: number;
  average_confidence: number;
  validation_status: 'pending' | 'validated' | 'rejected';
  validation_notes?: string;
  validated_by?: string;
  validated_at?: string;
}

export interface SalesMetrics {
  total_revenue: number;
  datasets_sold: number;
  active_customers: number;
  average_price: number;
  monthly_growth: number;
  top_selling_formats: Array<{
    format: string;
    sales_count: number;
    revenue: number;
  }>;
}

export interface DataCollectionMetrics {
  total_videos: number;
  total_frames: number;
  total_objects: number;
  average_quality: number;
  processing_time: number;
  daily_uploads: Array<{
    date: string;
    count: number;
  }>;
}

export interface UserActivity {
  active_users: number;
  new_users: number;
  uploads_today: number;
  exports_today: number;
  average_session_duration: number;
  top_contributors: Array<{
    user_id: string;
    uploads: number;
    quality_score: number;
  }>;
}

export interface SystemHealth {
  status: 'healthy' | 'warning' | 'critical';
  uptime: number;
  error_rate: number;
  response_time: number;
  cpu_usage: number;
  memory_usage: number;
  disk_usage: number;
  network_latency: number;
}

export interface WebhookEvent {
  id: string;
  event_type: 'video_processed' | 'dataset_exported' | 'quality_validated' | 'sale_completed';
  payload: any;
  status: 'pending' | 'sent' | 'failed';
  retry_count: number;
  created_at: string;
  sent_at?: string;
  error_message?: string;
}

export interface ExportFormat {
  name: string;
  description: string;
  file_extension: string;
  mime_type: string;
  supported_features: string[];
  price_multiplier: number;
}

export interface DatasetMarketplace {
  id: string;
  name: string;
  description: string;
  category: string;
  tags: string[];
  sample_frames: string[];
  total_frames: number;
  object_categories: string[];
  quality_score: number;
  price: number;
  license_type: 'commercial' | 'academic' | 'open';
  download_count: number;
  rating: number;
  created_by: string;
  created_at: string;
  updated_at: string;
}
