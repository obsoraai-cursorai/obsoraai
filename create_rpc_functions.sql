-- Create RPC functions for new system architecture
-- Run this in Supabase SQL Editor

-- 1. Get Data Collection Metrics
CREATE OR REPLACE FUNCTION get_data_collection_metrics(time_range TEXT DEFAULT '30_days')
RETURNS JSON AS $$
DECLARE
  result JSON;
  start_date TIMESTAMP;
BEGIN
  -- Calculate start date based on time range
  CASE time_range
    WHEN '7_days' THEN start_date := NOW() - INTERVAL '7 days';
    WHEN '30_days' THEN start_date := NOW() - INTERVAL '30 days';
    WHEN '90_days' THEN start_date := NOW() - INTERVAL '90 days';
    WHEN '1_year' THEN start_date := NOW() - INTERVAL '1 year';
    ELSE start_date := NOW() - INTERVAL '30 days';
  END CASE;

  SELECT json_build_object(
    'totalVideos', COUNT(*),
    'totalFrames', COALESCE(SUM(total_frames), 0),
    'totalObjects', COALESCE(SUM(total_objects), 0),
    'averageQuality', COALESCE(AVG(quality_score), 0),
    'processingTime', COALESCE(AVG(EXTRACT(EPOCH FROM (updated_at - created_at))), 0),
    'dailyUploads', (
      SELECT json_agg(
        json_build_object(
          'date', date_trunc('day', created_at)::date,
          'count', COUNT(*)
        )
      )
      FROM (
        SELECT created_at
        FROM videos 
        WHERE created_at >= start_date
        GROUP BY date_trunc('day', created_at)
        ORDER BY date_trunc('day', created_at)
      ) daily_stats
    )
  ) INTO result
  FROM videos 
  WHERE created_at >= start_date;

  RETURN result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 2. Get Dataset Quality Stats
CREATE OR REPLACE FUNCTION get_dataset_quality_stats()
RETURNS JSON AS $$
DECLARE
  result JSON;
BEGIN
  SELECT json_build_object(
    'highQuality', COUNT(*) FILTER (WHERE quality_score >= 70),
    'mediumQuality', COUNT(*) FILTER (WHERE quality_score >= 40 AND quality_score < 70),
    'lowQuality', COUNT(*) FILTER (WHERE quality_score < 40),
    'readyForExport', COUNT(*) FILTER (WHERE dataset_ready = TRUE),
    'needsReview', COUNT(*) FILTER (WHERE validation_status = 'pending'),
    'totalVideos', COUNT(*),
    'averageQualityScore', COALESCE(AVG(quality_score), 0)
  ) INTO result
  FROM videos;

  RETURN result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 3. Get Sales Metrics
CREATE OR REPLACE FUNCTION get_sales_metrics(time_range TEXT DEFAULT '30_days')
RETURNS JSON AS $$
DECLARE
  result JSON;
  start_date TIMESTAMP;
BEGIN
  -- Calculate start date based on time range
  CASE time_range
    WHEN '7_days' THEN start_date := NOW() - INTERVAL '7 days';
    WHEN '30_days' THEN start_date := NOW() - INTERVAL '30 days';
    WHEN '90_days' THEN start_date := NOW() - INTERVAL '90 days';
    WHEN '1_year' THEN start_date := NOW() - INTERVAL '1 year';
    ELSE start_date := NOW() - INTERVAL '30 days';
  END CASE;

  SELECT json_build_object(
    'totalRevenue', 0, -- TODO: Implement actual revenue tracking
    'datasetsSold', 0, -- TODO: Implement actual sales tracking
    'activeCustomers', 0, -- TODO: Implement customer tracking
    'averagePrice', 0, -- TODO: Implement pricing
    'monthlyGrowth', 0, -- TODO: Implement growth calculation
    'topSellingFormats', '[]'::json -- TODO: Implement format tracking
  ) INTO result;

  RETURN result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 4. Get User Activity Stats
CREATE OR REPLACE FUNCTION get_user_activity_stats(time_range TEXT DEFAULT '30_days')
RETURNS JSON AS $$
DECLARE
  result JSON;
  start_date TIMESTAMP;
BEGIN
  -- Calculate start date based on time range
  CASE time_range
    WHEN '7_days' THEN start_date := NOW() - INTERVAL '7 days';
    WHEN '30_days' THEN start_date := NOW() - INTERVAL '30 days';
    WHEN '90_days' THEN start_date := NOW() - INTERVAL '90 days';
    WHEN '1_year' THEN start_date := NOW() - INTERVAL '1 year';
    ELSE start_date := NOW() - INTERVAL '30 days';
  END CASE;

  SELECT json_build_object(
    'activeUsers', (
      SELECT COUNT(DISTINCT user_id) 
      FROM videos 
      WHERE created_at >= start_date
    ),
    'newUsers', (
      SELECT COUNT(DISTINCT user_id) 
      FROM videos 
      WHERE created_at >= start_date 
      AND user_id NOT IN (
        SELECT DISTINCT user_id 
        FROM videos 
        WHERE created_at < start_date
      )
    ),
    'uploadsToday', (
      SELECT COUNT(*) 
      FROM videos 
      WHERE created_at >= date_trunc('day', NOW())
    ),
    'exportsToday', (
      SELECT COUNT(*) 
      FROM dataset_exports 
      WHERE created_at >= date_trunc('day', NOW())
    ),
    'averageSessionDuration', 0, -- TODO: Implement session tracking
    'topContributors', (
      SELECT json_agg(
        json_build_object(
          'userId', user_id,
          'uploads', upload_count,
          'qualityScore', avg_quality
        )
      )
      FROM (
        SELECT 
          user_id,
          COUNT(*) as upload_count,
          AVG(quality_score) as avg_quality
        FROM videos 
        WHERE created_at >= start_date
        GROUP BY user_id
        ORDER BY upload_count DESC
        LIMIT 5
      ) top_users
    )
  ) INTO result;

  RETURN result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 5. Update Video Quality
CREATE OR REPLACE FUNCTION update_video_quality(
  video_uuid UUID,
  new_quality_score INTEGER,
  new_dataset_ready BOOLEAN DEFAULT FALSE
)
RETURNS BOOLEAN AS $$
BEGIN
  UPDATE videos 
  SET 
    quality_score = new_quality_score,
    dataset_ready = new_dataset_ready,
    updated_at = NOW()
  WHERE id = video_uuid AND user_id = auth.uid();
  
  RETURN FOUND;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 6. Mark Dataset Ready
CREATE OR REPLACE FUNCTION mark_dataset_ready(video_uuid UUID)
RETURNS BOOLEAN AS $$
BEGIN
  UPDATE videos 
  SET 
    dataset_ready = TRUE,
    validation_status = 'validated',
    updated_at = NOW()
  WHERE id = video_uuid AND user_id = auth.uid();
  
  RETURN FOUND;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Grant execute permissions
GRANT EXECUTE ON FUNCTION get_data_collection_metrics(TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION get_dataset_quality_stats() TO authenticated;
GRANT EXECUTE ON FUNCTION get_sales_metrics(TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION get_user_activity_stats(TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION update_video_quality(UUID, INTEGER, BOOLEAN) TO authenticated;
GRANT EXECUTE ON FUNCTION mark_dataset_ready(UUID) TO authenticated;
