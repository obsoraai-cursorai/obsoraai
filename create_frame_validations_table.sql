-- Create frame_validations table
-- Run this in Supabase SQL Editor

CREATE TABLE IF NOT EXISTS frame_validations (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  video_id UUID REFERENCES videos(id) ON DELETE CASCADE,
  frame_number INTEGER NOT NULL,
  validated BOOLEAN DEFAULT FALSE,
  validation_notes TEXT,
  validated_by UUID REFERENCES auth.users(id),
  validated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  object_validations JSONB DEFAULT '[]',
  quality_score INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create indexes
CREATE INDEX IF NOT EXISTS idx_frame_validations_video_id ON frame_validations(video_id);
CREATE INDEX IF NOT EXISTS idx_frame_validations_frame_number ON frame_validations(frame_number);
CREATE INDEX IF NOT EXISTS idx_frame_validations_validated ON frame_validations(validated);

-- Enable RLS
ALTER TABLE frame_validations ENABLE ROW LEVEL SECURITY;

-- RLS Policies
CREATE POLICY "Users can view their own frame validations" ON frame_validations
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM videos WHERE videos.id = frame_validations.video_id AND videos.user_id = auth.uid()
    )
  );

CREATE POLICY "Users can create their own frame validations" ON frame_validations
  FOR INSERT WITH CHECK (
    EXISTS (
      SELECT 1 FROM videos WHERE videos.id = frame_validations.video_id AND videos.user_id = auth.uid()
    )
  );

CREATE POLICY "Users can update their own frame validations" ON frame_validations
  FOR UPDATE USING (
    EXISTS (
      SELECT 1 FROM videos WHERE videos.id = frame_validations.video_id AND videos.user_id = auth.uid()
    )
  );

-- Add comments
COMMENT ON TABLE frame_validations IS 'Stores validation information for individual frames';
COMMENT ON COLUMN frame_validations.object_validations IS 'JSON array of object validation details';
COMMENT ON COLUMN frame_validations.quality_score IS 'Individual frame quality score (0-100)';
