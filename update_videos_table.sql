-- Update videos table for new system architecture
-- Run this in Supabase SQL Editor

-- Add new columns to videos table
ALTER TABLE videos 
ADD COLUMN IF NOT EXISTS quality_score INTEGER DEFAULT 0,
ADD COLUMN IF NOT EXISTS dataset_ready BOOLEAN DEFAULT FALSE,
ADD COLUMN IF NOT EXISTS frame_rate INTEGER DEFAULT 2,
ADD COLUMN IF NOT EXISTS source VARCHAR(20) DEFAULT 'upload',
ADD COLUMN IF NOT EXISTS validation_status VARCHAR(20) DEFAULT 'pending',
ADD COLUMN IF NOT EXISTS total_frames INTEGER DEFAULT 0,
ADD COLUMN IF NOT EXISTS total_objects INTEGER DEFAULT 0,
ADD COLUMN IF NOT EXISTS average_confidence DECIMAL(3,2) DEFAULT 0.00;

-- Update existing videos with calculated quality scores
UPDATE videos 
SET 
  quality_score = CASE 
    WHEN analysis_result IS NOT NULL THEN 
      (COALESCE(analysis_result->>'total_frames', '0')::INTEGER * 2) +
      (COALESCE(analysis_result->>'total_objects', '0')::INTEGER * 2) +
      (COALESCE(analysis_result->>'average_confidence', '0')::DECIMAL * 30)
    ELSE 0
  END,
  total_frames = COALESCE(analysis_result->>'total_frames', '0')::INTEGER,
  total_objects = COALESCE(analysis_result->>'total_objects', '0')::INTEGER,
  average_confidence = COALESCE(analysis_result->>'average_confidence', '0')::DECIMAL
WHERE analysis_result IS NOT NULL;

-- Create index for better performance
CREATE INDEX IF NOT EXISTS idx_videos_quality_score ON videos(quality_score);
CREATE INDEX IF NOT EXISTS idx_videos_dataset_ready ON videos(dataset_ready);
CREATE INDEX IF NOT EXISTS idx_videos_validation_status ON videos(validation_status);

-- Add comments for documentation
COMMENT ON COLUMN videos.quality_score IS 'Quality score from 0-100 based on frame count, object count, and confidence';
COMMENT ON COLUMN videos.dataset_ready IS 'Whether this video is ready for dataset export';
COMMENT ON COLUMN videos.frame_rate IS 'Frame extraction rate (frames per second)';
COMMENT ON COLUMN videos.source IS 'Source of video: camera or upload';
COMMENT ON COLUMN videos.validation_status IS 'Validation status: pending, validated, rejected';
COMMENT ON COLUMN videos.total_frames IS 'Total number of frames extracted';
COMMENT ON COLUMN videos.total_objects IS 'Total number of objects detected';
COMMENT ON COLUMN videos.average_confidence IS 'Average confidence score of all detections';
