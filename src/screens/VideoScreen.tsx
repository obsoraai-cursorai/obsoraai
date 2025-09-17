import React, { useState, useEffect } from 'react';
import { View, Text, Alert, SafeAreaView, StyleSheet, ScrollView, Dimensions } from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import * as ImagePicker from 'expo-image-picker';
import { COLORS, FONTS, SPACING, BORDER_RADIUS } from '../constants/theme';
import Button from '../components/Button';
import AILabelingService from '../lib/aiLabelingService';
import BackendApiService from '../lib/backendApiService';
import { videoService } from '../lib/videoService';
import { VideoAnalysisResult as AIVideoAnalysisResult } from '../lib/aiLabelingService';
import { useXP } from '../contexts/XPContext';

const { width } = Dimensions.get('window');

const VideoScreen: React.FC = () => {
  const [isAnalyzing, setIsAnalyzing] = useState(false);
  const [analysisResult, setAnalysisResult] = useState<AIVideoAnalysisResult | null>(null);
  const [backendStatus, setBackendStatus] = useState<'checking' | 'connected' | 'disconnected'>('checking');
  const [uploadedVideos, setUploadedVideos] = useState<any[]>([]);
  const { awardVideoAnalysisXP } = useXP();

  useEffect(() => {
    checkBackendStatus();
    loadUploadedVideos();
    
    // Set up real-time subscription for live updates
    const unsubscribe = videoService.subscribeToVideoUpdates((updatedVideos) => {
      console.log('🔄 VideoScreen: Real-time update received:', updatedVideos.length);
      setUploadedVideos(updatedVideos);
    });
    
    // Cleanup subscription on unmount
    return () => {
      if (unsubscribe) {
        unsubscribe();
      }
    };
  }, []);

  const checkBackendStatus = async () => {
    try {
      setBackendStatus('checking');
      const health = await BackendApiService.checkHealth();
      
      if (health.status === 'healthy') {
        setBackendStatus('connected');
      } else {
        setBackendStatus('disconnected');
      }
    } catch (error) {
      console.error('Backend health check failed:', error);
      setBackendStatus('disconnected');
    }
  };

  const loadUploadedVideos = async () => {
    try {
      const videos = await videoService.getVideos();
      setUploadedVideos(videos || []);
    } catch (error) {
      console.error('Failed to load videos:', error);
    }
  };

  const handleRecordNewVideo = async () => {
    try {
      const permissionResult = await ImagePicker.requestCameraPermissionsAsync();
      
      if (permissionResult.granted === false) {
        Alert.alert('Permission Required', 'Camera permission is required to record videos');
        return;
      }

      const result = await ImagePicker.launchCameraAsync({
        mediaTypes: ImagePicker.MediaTypeOptions.Videos,
        allowsEditing: true,
        aspect: [16, 9],
        quality: 1,
        videoMaxDuration: 60, // Max 60 seconds for dataset quality
      });

      if (!result.canceled && result.assets[0]) {
        const videoUri = result.assets[0].uri;
        await startVideoAnalysis(videoUri, 'camera');
      }
    } catch (error) {
      console.error('Video recording failed:', error);
      Alert.alert('Error', 'Failed to record video');
    }
  };

  const handleUploadVideo = async () => {
    try {
      const permissionResult = await ImagePicker.requestMediaLibraryPermissionsAsync();
      
      if (permissionResult.granted === false) {
        Alert.alert('Permission Required', 'Media library permission is required to upload videos');
        return;
      }

      const result = await ImagePicker.launchImageLibraryAsync({
        mediaTypes: ImagePicker.MediaTypeOptions.Videos,
        allowsEditing: true,
        aspect: [16, 9],
        quality: 1,
        videoMaxDuration: 120, // Max 2 minutes for uploaded videos
      });

      if (!result.canceled && result.assets[0]) {
        const videoUri = result.assets[0].uri;
        await startVideoAnalysis(videoUri, 'upload');
      }
    } catch (error) {
      console.error('Video upload failed:', error);
      Alert.alert('Error', 'Failed to upload video');
    }
  };

  const startVideoAnalysis = async (videoUri: string, source: 'camera' | 'upload') => {
    try {
      setIsAnalyzing(true);
      
      // Use DETR Object Detection via Backend API
      console.log('Starting DETR Object Detection analysis...');
      const aiResult = await AILabelingService.analyzeVideo(videoUri);
      
      // Get the UUID from backend response
      const backendVideoId = aiResult.videoId || `video_${Date.now()}_${source}`;
      console.log('🔍 Backend analysis result:', JSON.stringify(aiResult, null, 2));
      
      // Debug: Check AI result fields
      console.log('🔍 AI Result fields:');
      console.log('  - totalLabels:', aiResult.totalLabels);
      console.log('  - frames.length:', aiResult.frames?.length);
      console.log('  - averageConfidence:', aiResult.averageConfidence);
      
      // Calculate total objects from frames if totalLabels is missing
      const totalObjects = aiResult.totalLabels || aiResult.frames?.reduce((total, frame) => total + (frame.labels?.length || 0), 0) || 0;
      
      console.log('🔍 Calculated total objects:', totalObjects);
      
      // Convert AILabelingService result to videoService format
      const result = {
        frames: aiResult.frames.map(frame => ({
          frame_number: frame.frameIndex,
          objects: frame.labels.map(label => ({
            label: label.label,
            confidence: label.confidence,
            bbox: label.bbox
          }))
        })),
        metadata: {
          total_frames: aiResult.frames.length,
          total_objects: totalObjects,
          processing_time: 0,
          model_version: 'DETR-ResNet-50',
          frame_rate: 2, // 2 fps (0.5s intervals)
          source: source,
          quality_score: calculateQualityScore(aiResult),
          dataset_ready: false, // Will be set to true after manual review
        }
      };
      
      console.log('🔍 Final result to save:', JSON.stringify(result, null, 2));
      
      setAnalysisResult(aiResult);
      
      // Save to Supabase
      try {
        console.log('🔍 VideoScreen: Saving video to Supabase...');
        const savedVideoId = await videoService.saveVideoAnalysis(
          backendVideoId,
          result,
          `Video ${backendVideoId}`,
          `AI analyzed video with ${aiResult.totalLabels} objects detected`
        );
        console.log('✅ VideoScreen: Video saved to Supabase with ID:', savedVideoId);
        
        // Award XP for video analysis (but don't let it fail video save)
        try {
          console.log('🔍 VideoScreen: Awarding XP for video analysis...');
          await awardVideoAnalysisXP(
            backendVideoId,
            aiResult.totalLabels || 0,
            aiResult.averageConfidence || 0
          );
          console.log('✅ VideoScreen: XP awarded for video analysis');
        } catch (xpError) {
          console.error('⚠️ VideoScreen: Failed to award XP (but video was saved):', xpError);
        }
        
        // Reload videos list
        await loadUploadedVideos();
        
        Alert.alert(
          '🎯 Data Collection Complete!', 
          `✅ ${aiResult.totalLabels || 0} objects detected\n✅ ${(aiResult.averageConfidence || 0).toFixed(1)}% average confidence\n✅ ${aiResult.frames.length} frames extracted\n✅ Video saved to library!\n\n📊 Quality Score: ${calculateQualityScore(aiResult)}/100\n\n🎁 +${Math.min(50, Math.max(5, (aiResult.totalLabels || 0) * 2 + Math.floor((aiResult.averageConfidence || 0) * 10)))} XP earned!\n\n📁 Next: Go to Dataset tab to review & export!`
        );
      } catch (saveError) {
        console.error('❌ VideoScreen: Failed to save video to Supabase:', saveError);
        Alert.alert(
          'Analysis Complete', 
          `Found ${aiResult.totalLabels || 0} objects with ${(aiResult.averageConfidence || 0).toFixed(2)} average confidence\n\nWarning: Failed to save to library`
        );
      }
    } catch (error) {
      console.error('Video analysis failed:', error);
      Alert.alert('Analysis Failed', 'Failed to analyze video. Please try again.');
    } finally {
      setIsAnalyzing(false);
    }
  };

  const calculateQualityScore = (aiResult: AIVideoAnalysisResult): number => {
    let score = 0;
    
    // Frame count score (max 30 points)
    const frameCount = aiResult.frames?.length || 0;
    score += Math.min(30, frameCount * 2);
    
    // Object detection score (max 40 points)
    const totalObjects = aiResult.totalLabels || 0;
    score += Math.min(40, totalObjects * 2);
    
    // Confidence score (max 30 points)
    const confidence = aiResult.averageConfidence || 0;
    score += Math.floor(confidence * 30);
    
    return Math.min(100, score);
  };

  const getVideoStatusIcon = (video: any) => {
    if (video.analysis_result?.metadata?.dataset_ready) {
      return { name: 'checkmark-circle', color: COLORS.success };
    } else if (video.analysis_result?.metadata?.quality_score >= 70) {
      return { name: 'star', color: COLORS.warning };
    } else {
      return { name: 'time', color: COLORS.textSecondary };
    }
  };

  const getVideoStatusText = (video: any) => {
    if (video.analysis_result?.metadata?.dataset_ready) {
      return 'Ready for Export';
    } else if (video.analysis_result?.metadata?.quality_score >= 70) {
      return 'High Quality';
    } else {
      return 'Needs Review';
    }
  };

  return (
    <SafeAreaView style={styles.container}>
      <ScrollView style={styles.scrollView} showsVerticalScrollIndicator={false}>
        <View style={styles.content}>
          {/* Header */}
          <View style={styles.header}>
            <Text style={styles.headerTitle}>🎥 Data Collection</Text>
            <Text style={styles.headerSubtitle}>Upload videos for AI analysis & dataset creation</Text>
          </View>

          {/* AI Model Info */}
          <View style={styles.modelSelection}>
            <Text style={styles.modelSelectionTitle}>🤖 AI Object Detection System</Text>
            <View style={styles.modelInfoContainer}>
              <Ionicons name="eye" size={20} color={COLORS.primary} />
              <Text style={styles.modelInfoDescription}>
                DETR Model - Real-time Object Detection
              </Text>
            </View>
            <Text style={styles.modelDescription}>
              📊 Extracts frames every 0.5s (2 fps) for optimal dataset quality
            </Text>
            <Text style={styles.modelDescription}>
              🎯 Detects: people, cars, objects, animals, furniture, etc.
            </Text>
          </View>

          {/* Action Buttons Section */}
          <View style={styles.actionsSection}>
            <Button
              title="📹 Record New Video"
              onPress={handleRecordNewVideo}
              variant="outline"
              size="large"
              style={styles.actionButton}
            />
            
            <Button
              title={isAnalyzing ? "🔍 Analyzing..." : "📁 Upload Video"}
              onPress={handleUploadVideo}
              variant="outline"
              size="large"
              style={styles.actionButton}
              disabled={isAnalyzing}
            />
          </View>

          {/* Backend Status */}
          <View style={styles.backendStatus}>
            <Ionicons 
              name={backendStatus === 'connected' ? 'checkmark-circle' : backendStatus === 'checking' ? 'time' : 'close-circle'} 
              size={20} 
              color={backendStatus === 'connected' ? COLORS.success : backendStatus === 'checking' ? COLORS.warning : COLORS.error} 
            />
            <Text style={[styles.backendStatusText, { color: backendStatus === 'connected' ? COLORS.success : backendStatus === 'checking' ? COLORS.warning : COLORS.error }]}>
              Backend: {backendStatus === 'connected' ? 'Connected' : backendStatus === 'checking' ? 'Checking...' : 'Disconnected'}
            </Text>
          </View>

          {/* Analysis Status */}
          {isAnalyzing && (
            <View style={styles.analysisStatus}>
              <Ionicons name="analytics" size={24} color={COLORS.primary} />
              <Text style={styles.analysisText}>AI Analysis in Progress...</Text>
              <Text style={styles.analysisSubtext}>Extracting frames & detecting objects...</Text>
            </View>
          )}

          {/* Analysis Results */}
          {analysisResult && (
            <View style={styles.resultsContainer}>
              <Text style={styles.resultsTitle}>🎯 Analysis Results</Text>
              <View style={styles.resultRow}>
                <Text style={styles.resultLabel}>Objects Detected:</Text>
                <Text style={styles.resultValue}>{analysisResult.totalLabels}</Text>
              </View>
              <View style={styles.resultRow}>
                <Text style={styles.resultLabel}>Average Confidence:</Text>
                <Text style={styles.resultValue}>{(analysisResult.averageConfidence * 100).toFixed(1)}%</Text>
              </View>
              <View style={styles.resultRow}>
                <Text style={styles.resultLabel}>Frames Analyzed:</Text>
                <Text style={styles.resultValue}>{analysisResult.frames.length}</Text>
              </View>
              <View style={styles.resultRow}>
                <Text style={styles.resultLabel}>Quality Score:</Text>
                <Text style={styles.resultValue}>{calculateQualityScore(analysisResult)}/100</Text>
              </View>
              <View style={styles.resultRow}>
                <Text style={styles.resultLabel}>Detection Model:</Text>
                <Text style={styles.resultValue}>DETR ResNet-50</Text>
              </View>
            </View>
          )}

          {/* Uploaded Videos List */}
          {uploadedVideos.length > 0 && (
            <View style={styles.videosSection}>
              <Text style={styles.videosSectionTitle}>📚 Recent Videos</Text>
              <Text style={styles.videosSectionSubtitle}>Ready for dataset creation</Text>
              
              {uploadedVideos.slice(0, 3).map((video, index) => (
                <View key={video.id || index} style={styles.videoCard}>
                  <View style={styles.videoCardHeader}>
                    <Ionicons 
                      name={getVideoStatusIcon(video).name} 
                      size={20} 
                      color={getVideoStatusIcon(video).color} 
                    />
                    <Text style={styles.videoTitle}>{video.title || `Video ${index + 1}`}</Text>
                    <Text style={[styles.videoStatus, { color: getVideoStatusIcon(video).color }]}>
                      {getVideoStatusText(video)}
                    </Text>
                  </View>
                  
                  <View style={styles.videoCardDetails}>
                    <View style={styles.videoDetail}>
                      <Ionicons name="eye" size={16} color={COLORS.textSecondary} />
                      <Text style={styles.videoDetailText}>
                        {video.analysis_result?.metadata?.total_objects || 0} objects
                      </Text>
                    </View>
                    <View style={styles.videoDetail}>
                      <Ionicons name="images" size={16} color={COLORS.textSecondary} />
                      <Text style={styles.videoDetailText}>
                        {video.analysis_result?.metadata?.total_frames || 0} frames
                      </Text>
                    </View>
                    <View style={styles.videoDetail}>
                      <Ionicons name="star" size={16} color={COLORS.textSecondary} />
                      <Text style={styles.videoDetailText}>
                        {video.analysis_result?.metadata?.quality_score || 0}/100
                      </Text>
                    </View>
                  </View>
                </View>
              ))}
              
              {uploadedVideos.length > 3 && (
                <Text style={styles.moreVideosText}>
                  +{uploadedVideos.length - 3} more videos in Library
                </Text>
              )}
            </View>
          )}

          {/* Bottom Spacing */}
          <View style={styles.bottomSpacing} />
        </View>
      </ScrollView>
    </SafeAreaView>
  );
};

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: COLORS.background,
  },
  scrollView: {
    flex: 1,
  },
  content: {
    paddingHorizontal: SPACING.lg,
    paddingVertical: SPACING.lg,
  },
  header: {
    alignItems: 'center',
    marginBottom: SPACING.xl,
  },
  headerTitle: {
    fontSize: FONTS.xl,
    color: COLORS.textPrimary,
    fontWeight: '700',
    marginBottom: SPACING.sm,
  },
  headerSubtitle: {
    fontSize: FONTS.sm,
    color: COLORS.textSecondary,
    textAlign: 'center',
  },
  modelSelection: {
    width: '100%',
    marginBottom: SPACING.lg,
    alignItems: 'center',
    backgroundColor: COLORS.surface,
    padding: SPACING.lg,
    borderRadius: BORDER_RADIUS.lg,
  },
  modelSelectionTitle: {
    fontSize: FONTS.lg,
    color: COLORS.textPrimary,
    fontWeight: '600',
    marginBottom: SPACING.md,
  },
  modelInfoContainer: {
    flexDirection: 'row',
    alignItems: 'center',
    marginBottom: SPACING.sm,
  },
  modelInfoDescription: {
    fontSize: FONTS.sm,
    color: COLORS.textSecondary,
    marginLeft: SPACING.sm,
  },
  modelDescription: {
    fontSize: FONTS.sm,
    color: COLORS.textSecondary,
    textAlign: 'center',
    marginBottom: SPACING.xs,
  },
  actionsSection: {
    width: '100%',
    marginBottom: SPACING.lg,
  },
  actionButton: {
    marginBottom: SPACING.md,
  },
  backendStatus: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingVertical: SPACING.sm,
    paddingHorizontal: SPACING.md,
    backgroundColor: COLORS.surface,
    borderRadius: BORDER_RADIUS.md,
    marginBottom: SPACING.md,
  },
  backendStatusText: {
    fontSize: FONTS.sm,
    fontWeight: '500',
    marginLeft: SPACING.sm,
  },
  analysisStatus: {
    alignItems: 'center',
    paddingVertical: SPACING.md,
    paddingHorizontal: SPACING.lg,
    backgroundColor: COLORS.primary,
    borderRadius: BORDER_RADIUS.md,
    marginBottom: SPACING.md,
  },
  analysisText: {
    color: COLORS.textPrimary,
    fontSize: FONTS.sm,
    fontWeight: '500',
    marginBottom: SPACING.xs,
  },
  analysisSubtext: {
    color: COLORS.textPrimary,
    fontSize: FONTS.xs,
    opacity: 0.8,
  },
  resultsContainer: {
    width: '100%',
    backgroundColor: COLORS.surface,
    borderRadius: BORDER_RADIUS.md,
    padding: SPACING.lg,
    marginBottom: SPACING.lg,
  },
  resultsTitle: {
    fontSize: FONTS.lg,
    color: COLORS.textPrimary,
    fontWeight: '600',
    marginBottom: SPACING.md,
    textAlign: 'center',
  },
  resultRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    paddingVertical: SPACING.sm,
    borderBottomWidth: 1,
    borderBottomColor: COLORS.border,
  },
  resultLabel: {
    fontSize: FONTS.sm,
    color: COLORS.textSecondary,
    fontWeight: '500',
  },
  resultValue: {
    fontSize: FONTS.sm,
    color: COLORS.textPrimary,
    fontWeight: '600',
  },
  videosSection: {
    width: '100%',
    marginBottom: SPACING.lg,
  },
  videosSectionTitle: {
    fontSize: FONTS.lg,
    color: COLORS.textPrimary,
    fontWeight: '600',
    marginBottom: SPACING.xs,
  },
  videosSectionSubtitle: {
    fontSize: FONTS.sm,
    color: COLORS.textSecondary,
    marginBottom: SPACING.md,
  },
  videoCard: {
    backgroundColor: COLORS.surface,
    borderRadius: BORDER_RADIUS.md,
    padding: SPACING.md,
    marginBottom: SPACING.sm,
    borderLeftWidth: 4,
    borderLeftColor: COLORS.primary,
  },
  videoCardHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    marginBottom: SPACING.sm,
  },
  videoTitle: {
    fontSize: FONTS.sm,
    color: COLORS.textPrimary,
    fontWeight: '500',
    flex: 1,
    marginLeft: SPACING.sm,
  },
  videoStatus: {
    fontSize: FONTS.xs,
    fontWeight: '500',
  },
  videoCardDetails: {
    flexDirection: 'row',
    justifyContent: 'space-between',
  },
  videoDetail: {
    flexDirection: 'row',
    alignItems: 'center',
  },
  videoDetailText: {
    fontSize: FONTS.xs,
    color: COLORS.textSecondary,
    marginLeft: SPACING.xs,
  },
  moreVideosText: {
    fontSize: FONTS.sm,
    color: COLORS.primary,
    textAlign: 'center',
    marginTop: SPACING.sm,
    fontStyle: 'italic',
  },
  bottomSpacing: {
    height: SPACING.lg,
  },
});

export default VideoScreen;
