-- Create dataset_exports table
-- Run this in Supabase SQL Editor

CREATE TABLE IF NOT EXISTS dataset_exports (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  video_id UUID REFERENCES videos(id) ON DELETE CASCADE,
  name VARCHAR(255) NOT NULL,
  description TEXT,
  format VARCHAR(20) NOT NULL CHECK (format IN ('COCO', 'YOLO', 'CSV', 'ZIP')),
  status VARCHAR(20) NOT NULL DEFAULT 'processing' CHECK (status IN ('processing', 'ready', 'downloaded', 'error')),
  download_url TEXT,
  file_size BIGINT,
  metadata JSONB DEFAULT '{}',
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE
);

-- Create indexes
CREATE INDEX IF NOT EXISTS idx_dataset_exports_video_id ON dataset_exports(video_id);
CREATE INDEX IF NOT EXISTS idx_dataset_exports_status ON dataset_exports(status);
CREATE INDEX IF NOT EXISTS idx_dataset_exports_format ON dataset_exports(format);
CREATE INDEX IF NOT EXISTS idx_dataset_exports_user_id ON dataset_exports(user_id);

-- Enable RLS
ALTER TABLE dataset_exports ENABLE ROW LEVEL SECURITY;

-- RLS Policies
CREATE POLICY "Users can view their own exports" ON dataset_exports
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can create their own exports" ON dataset_exports
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own exports" ON dataset_exports
  FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own exports" ON dataset_exports
  FOR DELETE USING (auth.uid() = user_id);

-- Add comments
COMMENT ON TABLE dataset_exports IS 'Stores dataset export information for videos';
COMMENT ON COLUMN dataset_exports.format IS 'Export format: COCO, YOLO, CSV, or ZIP';
COMMENT ON COLUMN dataset_exports.status IS 'Export status: processing, ready, downloaded, or error';
COMMENT ON COLUMN dataset_exports.metadata IS 'Additional export metadata (file info, processing details)';
