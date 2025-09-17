import React, { useState, useEffect } from 'react';
import {
  View,
  Text,
  StyleSheet,
  ScrollView,
  TouchableOpacity,
  Dimensions,
  Image,
  Alert,
  RefreshControl,
  Platform,
  Modal,
  TextInput,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { Ionicons } from '@expo/vector-icons';
import { COLORS, FONTS, SPACING, BORDER_RADIUS } from '../constants/theme';
import { videoService } from '../lib/videoService';
import { VideoMetadata } from '../types';
import { WebAlert } from '../components/WebAlert';
import Button from '../components/Button';

const { width } = Dimensions.get('window');

const LibraryScreen: React.FC = () => {
  const [selectedTab, setSelectedTab] = useState<'myVideos' | 'dataSets'>('myVideos');
  const [videos, setVideos] = useState<VideoMetadata[]>([]);
  const [loading, setLoading] = useState(false);
  const [refreshing, setRefreshing] = useState(false);
  const [selectedVideo, setSelectedVideo] = useState<VideoMetadata | null>(null);
  const [frameModalVisible, setFrameModalVisible] = useState(false);
  const [currentFrameIndex, setCurrentFrameIndex] = useState(0);
  
  // Review Modal state
  const [reviewModalVisible, setReviewModalVisible] = useState(false);
  const [reviewingVideo, setReviewingVideo] = useState<VideoMetadata | null>(null);
  const [reviewNotes, setReviewNotes] = useState('');
  
  // Web Alert state
  const [webAlert, setWebAlert] = useState({
    visible: false,
    title: '',
    message: '',
  });

  useEffect(() => {
    loadVideos();
    
    // Set up real-time subscription for live updates
    const unsubscribe = videoService.subscribeToVideoUpdates((updatedVideos) => {
      console.log('🔄 LibraryScreen: Real-time update received:', updatedVideos.length);
      setVideos(updatedVideos);
    });
    
    // Cleanup subscription on unmount
    return () => {
      if (unsubscribe) {
        unsubscribe();
      }
    };
  }, []);

  const loadVideos = async () => {
    try {
      setLoading(true);
      console.log('🔍 LibraryScreen: Starting to load videos...');
      const videosData = await videoService.getVideos();
      console.log('🔍 LibraryScreen: VideoService returned:', videosData);
      console.log('🔍 LibraryScreen: Videos array length:', videosData?.length);
      console.log('🔍 LibraryScreen: Videos array type:', typeof videosData);
      console.log('🔍 LibraryScreen: Is array?', Array.isArray(videosData));
      
      if (videosData && Array.isArray(videosData)) {
        setVideos(videosData);
        console.log('✅ LibraryScreen: Videos state updated successfully');
        console.log('✅ LibraryScreen: Current videos state:', videosData);
      } else {
        console.log('⚠️ LibraryScreen: No videos data or invalid format');
        setVideos([]);
      }
      
      console.log('🔍 LibraryScreen: Final videos state length:', videos.length);
    } catch (error) {
      console.error('❌ LibraryScreen: Failed to load videos:', error);
      setVideos([]);
    } finally {
      setLoading(false);
    }
  };

  const onRefresh = async () => {
    setRefreshing(true);
    await loadVideos();
    setRefreshing(false);
  };

  const handleVideoPress = (video: VideoMetadata) => {
    console.log('🎬 Video pressed:', video.id);
    console.log('📊 Full video data:', JSON.stringify(video, null, 2));
    
    // Debug: Check each field individually
    console.log('🔍 Video fields:');
    console.log('  - title:', video.title);
    console.log('  - analysis_result:', video.analysis_result);
    console.log('  - analysis_result.metadata:', video.analysis_result?.metadata);
    console.log('  - total_objects:', video.analysis_result?.metadata?.total_objects);
    console.log('  - ai_labels:', video.ai_labels);
    console.log('  - frame_count:', video.frame_count);
    
    // Handle both old and new data structures
    const totalLabels = video.analysis_result?.metadata?.total_objects || video.ai_labels?.total_labels || 0;
    const confidence = video.analysis_result?.metadata?.total_objects ? 
      (video.analysis_result.metadata.total_objects > 0 ? 0.85 : 0) : // Default confidence for new structure
      (video.ai_labels?.average_confidence || 0);
    const frameCount = video.analysis_result?.metadata?.total_frames || video.frame_count || 0;
    
    console.log('🔍 Extracted data:', { totalLabels, confidence, frameCount });
    
    const alertTitle = 'Video Details';
    const alertMessage = `Title: ${video.title || 'Untitled'}\nObjects Detected: ${totalLabels}\nConfidence: ${(confidence * 100).toFixed(1)}%\nFrames: ${frameCount}`;
    
    // Use WebAlert for web, native Alert for mobile
    if (Platform.OS === 'web') {
      setWebAlert({
        visible: true,
        title: alertTitle,
        message: alertMessage,
      });
    } else {
      Alert.alert(alertTitle, alertMessage);
    }
  };

  const handleFrameView = (video: VideoMetadata) => {
    setSelectedVideo(video);
    setCurrentFrameIndex(0);
    setFrameModalVisible(true);
  };

  const handleDatasetExport = async (video: VideoMetadata) => {
    try {
      console.log('🚀 Starting dataset export for video:', video.id);
      
      // Get video data for export
      const frames = video.analysis_result?.frames || [];
      const totalObjects = video.analysis_result?.metadata?.total_objects || video.ai_labels?.total_labels || 0;
      const frameCount = video.analysis_result?.metadata?.total_frames || video.frame_count || 0;
      
      if (frames.length === 0) {
        throw new Error('No frames available for export');
      }
      
      // Create export data structure
      const exportData = {
        video_id: video.id,
        title: video.title || 'Untitled Video',
        created_at: video.created_at,
        total_frames: frameCount,
        total_objects: totalObjects,
        frames: frames.map(frame => ({
          frame_number: frame.frame_number,
          objects: frame.objects || [],
          labels: frame.labels || []
        }))
      };
      
      // Export as JSON (default format)
      const jsonData = JSON.stringify(exportData, null, 2);
      const blob = new Blob([jsonData], { type: 'application/json' });
      
      // Create download link
      const url = URL.createObjectURL(blob);
      const link = document.createElement('a');
      link.href = url;
      link.download = `${video.title || 'video'}_dataset_${Date.now()}.json`;
      
      // Trigger download
      document.body.appendChild(link);
      link.click();
      document.body.removeChild(link);
      
      // Cleanup
      URL.revokeObjectURL(url);
      
      console.log('✅ Dataset exported successfully');
      
      const alertTitle = 'Export Successful';
      const alertMessage = `Dataset exported successfully!\n\n• Format: JSON\n• Frames: ${frameCount}\n• Objects: ${totalObjects}\n• Filename: ${link.download}`;
      
      if (Platform.OS === 'web') {
        setWebAlert({
          visible: true,
          title: alertTitle,
          message: alertMessage,
        });
      } else {
        Alert.alert(alertTitle, alertMessage);
      }
      
    } catch (error) {
      console.error('❌ Dataset export failed:', error);
      
      const alertTitle = 'Export Failed';
      const alertMessage = `Failed to export dataset: ${error.message}\n\nPlease try again or contact support.`;
      
      if (Platform.OS === 'web') {
        setWebAlert({
          visible: true,
          title: alertTitle,
          message: alertMessage,
        });
      } else {
        Alert.alert(alertTitle, alertMessage);
      }
    }
  };

  const handleVideoReview = (video: VideoMetadata) => {
    setReviewingVideo(video);
    setReviewNotes('');
    setReviewModalVisible(true);
  };

  const approveVideo = async () => {
    if (!reviewingVideo) return;
    
    try {
      console.log('🔍 Debug - reviewingVideo object:', reviewingVideo);
      console.log('🔍 Debug - reviewingVideo.id:', reviewingVideo.id);
      console.log('🔍 Debug - reviewingVideo.id type:', typeof reviewingVideo.id);
      console.log('🔍 Debug - reviewNotes:', reviewNotes);
      
      if (!reviewingVideo.id) {
        throw new Error('Video ID is undefined or null');
      }
      
      console.log('✅ Approving video:', reviewingVideo.id);
      
      // Update video status to approved using video service
      const success = await videoService.updateVideoStatus(
        reviewingVideo.id, 
        'approved', 
        reviewNotes
      );
      
      if (success) {
        console.log('✅ Video approved successfully');
        
        // Close modal and show success message
        setReviewModalVisible(false);
        setReviewingVideo(null);
        
        const alertTitle = 'Video Approved';
        const alertMessage = `Video "${reviewingVideo.title}" has been approved and is now ready for export.`;
        
        if (Platform.OS === 'web') {
          setWebAlert({
            visible: true,
            title: alertTitle,
            message: alertMessage,
          });
        } else {
          Alert.alert(alertTitle, alertMessage);
        }
        
        // Refresh videos list
        await loadVideos();
      } else {
        throw new Error('Failed to update video status');
      }
      
    } catch (error) {
      console.error('❌ Failed to approve video:', error);
      console.error('❌ Error details:', {
        message: error.message,
        stack: error.stack,
        reviewingVideo: reviewingVideo
      });
      
      const alertTitle = 'Approval Failed';
      const alertMessage = `Failed to approve video: ${error.message}\n\nPlease try again.`;
      
      if (Platform.OS === 'web') {
        setWebAlert({
          visible: true,
          title: alertTitle,
          message: alertMessage,
        });
      } else {
        Alert.alert(alertTitle, alertMessage);
      }
    }
  };

  const rejectVideo = async () => {
    if (!reviewingVideo) return;
    
    try {
      console.log('❌ Rejecting video:', reviewingVideo.id);
      
      // Update video status to rejected using video service
      const success = await videoService.updateVideoStatus(
        reviewingVideo.id!, 
        'rejected', 
        reviewNotes
      );
      
      if (success) {
        console.log('✅ Video rejected successfully');
        
        setReviewModalVisible(false);
        setReviewingVideo(null);
        
        const alertTitle = 'Video Rejected';
        const alertMessage = `Video "${reviewingVideo.title}" has been rejected. Please review the analysis and try again.`;
        
        if (Platform.OS === 'web') {
          setWebAlert({
            visible: true,
            title: alertTitle,
            message: alertMessage,
          });
        } else {
          Alert.alert(alertTitle, alertMessage);
        }
        
        // Refresh videos list
        await loadVideos();
      } else {
        throw new Error('Failed to update video status');
      }
      
    } catch (error) {
      console.error('❌ Failed to reject video:', error);
      
      const alertTitle = 'Rejection Failed';
      const alertMessage = `Failed to reject video: ${error.message}\n\nPlease try again.`;
      
      if (Platform.OS === 'web') {
        setWebAlert({
          visible: true,
          title: alertTitle,
          message: alertMessage,
        });
      } else {
        Alert.alert(alertTitle, alertMessage);
      }
    }
  };

  const handleDeleteVideo = async (videoId: string) => {
    try {
      console.log('🗑️ LibraryScreen: Deleting video:', videoId);
      
      const success = await videoService.deleteVideo(videoId);
      
      if (success) {
        console.log('✅ LibraryScreen: Video deleted successfully');
        
        // Remove from local state
        setVideos(prevVideos => prevVideos.filter(v => v.id !== videoId));
        
        const alertTitle = 'Video Deleted';
        const alertMessage = 'Video has been deleted successfully.';
        
        if (Platform.OS === 'web') {
          setWebAlert({
            visible: true,
            title: alertTitle,
            message: alertMessage,
          });
        } else {
          Alert.alert(alertTitle, alertMessage);
        }
      } else {
        throw new Error('Failed to delete video');
      }
      
    } catch (error) {
      console.error('❌ LibraryScreen: Failed to delete video:', error);
      
      const alertTitle = 'Delete Failed';
      const alertMessage = `Failed to delete video: ${error.message}`;
      
      if (Platform.OS === 'web') {
        setWebAlert({
          visible: true,
          title: alertTitle,
          message: alertMessage,
        });
      } else {
        Alert.alert(alertTitle, alertMessage);
      }
    }
  };

  const getVideoQualityScore = (video: VideoMetadata): number => {
    if (video.analysis_result?.metadata?.quality_score) {
      return video.analysis_result.metadata.quality_score;
    }
    
    // Calculate quality score from old data structure
    let score = 0;
    const frameCount = video.frame_count || 0;
    const totalObjects = video.ai_labels?.total_labels || 0;
    const confidence = video.ai_labels?.average_confidence || 0;
    
    score += Math.min(30, frameCount * 2);
    score += Math.min(40, totalObjects * 2);
    score += Math.floor(confidence * 30);
    
    return Math.min(100, score);
  };

  const getVideoStatus = (video: VideoMetadata) => {
    const qualityScore = getVideoQualityScore(video);
    
    // Check if video is approved first
    if (video.status === 'approved') {
      return { text: 'Ready for Export', color: COLORS.success, icon: 'checkmark-circle' };
    }
    
    // Check if video is rejected
    if (video.status === 'rejected') {
      return { text: 'Rejected', color: COLORS.error, icon: 'close-circle' };
    }
    
    // Check quality score for pending videos
    if (video.analysis_result?.metadata?.dataset_ready) {
      return { text: 'Ready for Export', color: COLORS.success, icon: 'checkmark-circle' };
    } else if (qualityScore >= 70) {
      return { text: 'High Quality', color: COLORS.warning, icon: 'star' };
    } else if (qualityScore >= 40) {
      return { text: 'Medium Quality', color: COLORS.primary, icon: 'time' };
    } else {
      return { text: 'Needs Review', color: COLORS.error, icon: 'alert-circle' };
    }
  };

  const renderVideoCard = (video: VideoMetadata, index: number) => {
    const status = getVideoStatus(video);
    const qualityScore = getVideoQualityScore(video);
    const totalObjects = video.analysis_result?.metadata?.total_objects || video.ai_labels?.total_labels || 0;
    const frameCount = video.analysis_result?.metadata?.total_frames || video.frame_count || 0;

    return (
      <View key={video.id || index} style={styles.videoCard}>
        <View style={styles.videoCardHeader}>
          <View style={styles.videoInfo}>
            <Text style={styles.videoTitle}>{video.title || `Video ${index + 1}`}</Text>
            <Text style={styles.videoDate}>
              {video.created_at ? new Date(video.created_at).toLocaleDateString() : 'Unknown date'}
            </Text>
          </View>
          <View style={styles.videoStatus}>
            <Ionicons name={status.icon as any} size={16} color={status.color} />
            <Text style={[styles.statusText, { color: status.color }]}>{status.text}</Text>
          </View>
        </View>

        <View style={styles.videoStats}>
          <View style={styles.statItem}>
            <Ionicons name="eye" size={16} color={COLORS.textSecondary} />
            <Text style={styles.statValue}>{totalObjects}</Text>
            <Text style={styles.statLabel}>Objects</Text>
          </View>
          <View style={styles.statItem}>
            <Ionicons name="images" size={16} color={COLORS.textSecondary} />
            <Text style={styles.statValue}>{frameCount}</Text>
            <Text style={styles.statLabel}>Frames</Text>
          </View>
          <View style={styles.statItem}>
            <Ionicons name="star" size={16} color={COLORS.textSecondary} />
            <Text style={styles.statValue}>{qualityScore}</Text>
            <Text style={styles.statLabel}>Quality</Text>
          </View>
        </View>

        <View style={styles.videoActions}>
          <Button
            title="View Frames"
            onPress={() => handleFrameView(video)}
            variant="outline"
            size="small"
            style={styles.actionButton}
          />
          {status.text === 'Needs Review' ? (
            <Button
              title="Review Video"
              onPress={() => handleVideoReview(video)}
              variant="warning"
              size="small"
              style={styles.actionButton}
            />
          ) : status.text === 'Rejected' ? (
            <Button
              title="Review Again"
              onPress={() => handleVideoReview(video)}
              variant="error"
              size="small"
              style={styles.actionButton}
            />
          ) : (
            <Button
              title="Export Dataset"
              onPress={() => handleDatasetExport(video)}
              variant="primary"
              size="small"
              style={styles.actionButton}
              disabled={frames.length === 0}
            />
          )}
          <Button
            title="Delete"
            onPress={() => handleDeleteVideo(video.id)}
            variant="error"
            size="small"
            style={styles.actionButton}
          />
        </View>
      </View>
    );
  };

  const renderFrameViewer = () => {
    if (!selectedVideo) return null;

    const frames = selectedVideo.analysis_result?.frames || [];
    const currentFrame = frames[currentFrameIndex];
    
    return (
      <Modal
        visible={frameModalVisible}
        animationType="slide"
        presentationStyle="pageSheet"
      >
        <SafeAreaView style={styles.frameModalContainer}>
          <View style={styles.frameModalHeader}>
            <Text style={styles.frameModalTitle}>
              Frame {currentFrameIndex + 1} of {frames.length}
            </Text>
            <TouchableOpacity
              onPress={() => setFrameModalVisible(false)}
              style={styles.closeButton}
            >
              <Ionicons name="close" size={24} color={COLORS.textPrimary} />
            </TouchableOpacity>
          </View>

          <ScrollView style={styles.frameModalContent}>
            {currentFrame && (
              <View style={styles.frameContainer}>
                <Text style={styles.frameInfo}>
                  Frame {currentFrame.frame_number + 1}
                </Text>
                
                {currentFrame.objects && currentFrame.objects.length > 0 ? (
                  <View style={styles.objectsList}>
                    <Text style={styles.objectsTitle}>Detected Objects:</Text>
                    {currentFrame.objects.map((obj, objIndex) => (
                      <View key={objIndex} style={styles.objectItem}>
                        <Text style={styles.objectLabel}>{obj.label}</Text>
                        <Text style={styles.objectConfidence}>
                          {(obj.confidence * 100).toFixed(1)}%
                        </Text>
                      </View>
                    ))}
                  </View>
                ) : (
                  <Text style={styles.noObjectsText}>No objects detected in this frame</Text>
                )}
              </View>
            )}
          </ScrollView>

          <View style={styles.frameModalFooter}>
            <Button
              title="Previous Frame"
              onPress={() => setCurrentFrameIndex(Math.max(0, currentFrameIndex - 1))}
              variant="outline"
              size="small"
              disabled={currentFrameIndex === 0}
            />
            <Button
              title="Next Frame"
              onPress={() => setCurrentFrameIndex(Math.min(frames.length - 1, currentFrameIndex + 1))}
              variant="outline"
              size="small"
              disabled={currentFrameIndex === frames.length - 1}
            />
          </View>
        </SafeAreaView>
      </Modal>
    );
  };

  const renderReviewModal = () => {
    if (!reviewingVideo) return null;

    const qualityScore = getVideoQualityScore(reviewingVideo);
    const totalObjects = reviewingVideo.analysis_result?.metadata?.total_objects || reviewingVideo.ai_labels?.total_labels || 0;
    const frameCount = reviewingVideo.analysis_result?.metadata?.total_frames || reviewingVideo.frame_count || 0;

    return (
      <Modal
        visible={reviewModalVisible}
        animationType="slide"
        presentationStyle="pageSheet"
      >
        <SafeAreaView style={styles.frameModalContainer}>
          <View style={styles.frameModalHeader}>
            <Text style={styles.frameModalTitle}>Review Video</Text>
            <TouchableOpacity
              onPress={() => setReviewModalVisible(false)}
              style={styles.closeButton}
            >
              <Ionicons name="close" size={24} color={COLORS.textPrimary} />
            </TouchableOpacity>
          </View>

          <ScrollView style={styles.frameModalContent}>
            <View style={styles.reviewContainer}>
              <Text style={styles.reviewVideoTitle}>{reviewingVideo.title || 'Untitled Video'}</Text>
              
              <View style={styles.reviewStats}>
                <View style={styles.reviewStatItem}>
                  <Text style={styles.reviewStatLabel}>Quality Score:</Text>
                  <Text style={[styles.reviewStatValue, { color: qualityScore < 30 ? COLORS.error : COLORS.success }]}>
                    {qualityScore}/100
                  </Text>
                </View>
                <View style={styles.reviewStatItem}>
                  <Text style={styles.reviewStatLabel}>Total Objects:</Text>
                  <Text style={styles.reviewStatValue}>{totalObjects}</Text>
                </View>
                <View style={styles.reviewStatItem}>
                  <Text style={styles.reviewStatLabel}>Total Frames:</Text>
                  <Text style={styles.reviewStatValue}>{frameCount}</Text>
                </View>
              </View>

              <View style={styles.reviewNotesContainer}>
                <Text style={styles.reviewNotesLabel}>Review Notes (Optional):</Text>
                <TextInput
                  style={styles.reviewNotesInput}
                  value={reviewNotes}
                  onChangeText={setReviewNotes}
                  placeholder="Add notes about this video..."
                  multiline
                  numberOfLines={4}
                  textAlignVertical="top"
                />
              </View>

              <View style={styles.reviewActions}>
                <Button
                  title="Approve Video"
                  onPress={approveVideo}
                  variant="success"
                  size="medium"
                  style={styles.reviewActionButton}
                />
                <Button
                  title="Reject Video"
                  onPress={rejectVideo}
                  variant="error"
                  size="medium"
                  style={styles.reviewActionButton}
                />
              </View>
            </View>
          </ScrollView>
        </SafeAreaView>
      </Modal>
    );
  };

  return (
    <SafeAreaView style={styles.container}>
      <ScrollView 
        style={styles.scrollView} 
        showsVerticalScrollIndicator={false}
        refreshControl={
          <RefreshControl refreshing={refreshing} onRefresh={onRefresh} />
        }
      >
        {/* Header */}
        <View style={styles.header}>
          <Text style={styles.headerTitle}>📊 Dataset Curation</Text>
          <Text style={styles.headerSubtitle}>Review, validate & export AI-analyzed videos</Text>
        </View>

        {/* Segmented Control */}
        <View style={styles.segmentedControl}>
          <TouchableOpacity
            style={[
              styles.segmentButton,
              selectedTab === 'myVideos' && styles.segmentButtonActive
            ]}
            onPress={() => setSelectedTab('myVideos')}
          >
            <Text style={[
              styles.segmentText,
              selectedTab === 'myVideos' && styles.segmentTextActive
            ]}>
              🎥 My Videos ({videos.length})
            </Text>
          </TouchableOpacity>
          
          <TouchableOpacity
            style={[
              styles.segmentButton,
              selectedTab === 'dataSets' && styles.segmentButtonActive
            ]}
            onPress={() => setSelectedTab('dataSets')}
          >
            <Text style={[
              styles.segmentText,
              selectedTab === 'dataSets' && styles.segmentTextActive
            ]}>
              📦 Datasets
            </Text>
          </TouchableOpacity>
        </View>

        {/* Content based on selected tab */}
        {selectedTab === 'myVideos' ? (
          <View style={styles.content}>
            {loading ? (
              <View style={styles.loadingContainer}>
                <Ionicons name="refresh" size={24} color={COLORS.primary} />
                <Text style={styles.loadingText}>Loading videos...</Text>
              </View>
            ) : videos.length === 0 ? (
              <View style={styles.emptyContainer}>
                <Ionicons name="videocam-outline" size={64} color={COLORS.textSecondary} />
                <Text style={styles.emptyTitle}>No videos yet</Text>
                <Text style={styles.emptySubtitle}>
                  Upload videos in the Video tab to start creating datasets
                </Text>
              </View>
            ) : (
              <View style={styles.videosGrid}>
                {videos.map((video, index) => renderVideoCard(video, index))}
              </View>
            )}
          </View>
        ) : (
          <View style={styles.content}>
            <View style={styles.datasetsContainer}>
              <Text style={styles.datasetsTitle}>Dataset Management</Text>
              <Text style={styles.datasetsSubtitle}>
                Create, manage and export high-quality datasets for AI training
              </Text>
              
              <View style={styles.datasetStats}>
                <View style={styles.datasetStat}>
                  <Text style={styles.datasetStatValue}>
                    {videos.filter(v => getVideoQualityScore(v) >= 70).length}
                  </Text>
                  <Text style={styles.datasetStatLabel}>High Quality</Text>
                </View>
                <View style={styles.datasetStat}>
                  <Text style={styles.datasetStatValue}>
                    {videos.filter(v => getVideoQualityScore(v) >= 40).length}
                  </Text>
                  <Text style={styles.datasetStatLabel}>Ready for Review</Text>
                </View>
                <View style={styles.datasetStat}>
                  <Text style={styles.datasetStatValue}>
                    {videos.filter(v => getVideoQualityScore(v) < 40).length}
                  </Text>
                  <Text style={styles.datasetStatLabel}>Needs Work</Text>
                </View>
              </View>
            </View>
          </View>
        )}

        <View style={styles.bottomSpacing} />
      </ScrollView>
      
      {/* Web Alert Component */}
      <WebAlert
        visible={webAlert.visible}
        title={webAlert.title}
        message={webAlert.message}
        onClose={() => setWebAlert({ visible: false, title: '', message: '' })}
      />

      {/* Frame Viewer Modal */}
      {renderFrameViewer()}

      {/* Review Modal */}
      {renderReviewModal()}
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
  header: {
    alignItems: 'center',
    paddingHorizontal: SPACING.lg,
    paddingVertical: SPACING.lg,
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
  segmentedControl: {
    flexDirection: 'row',
    marginHorizontal: SPACING.lg,
    marginBottom: SPACING.lg,
    backgroundColor: COLORS.surface,
    borderRadius: BORDER_RADIUS.md,
    padding: SPACING.xs,
  },
  segmentButton: {
    flex: 1,
    paddingVertical: SPACING.sm,
    paddingHorizontal: SPACING.md,
    borderRadius: BORDER_RADIUS.sm,
    alignItems: 'center',
  },
  segmentButtonActive: {
    backgroundColor: COLORS.primary,
  },
  segmentText: {
    fontSize: FONTS.sm,
    color: COLORS.textSecondary,
    fontWeight: '500',
  },
  segmentTextActive: {
    color: COLORS.textPrimary,
    fontWeight: '600',
  },
  content: {
    paddingHorizontal: SPACING.lg,
  },
  loadingContainer: {
    alignItems: 'center',
    paddingVertical: SPACING.xl,
  },
  loadingText: {
    fontSize: FONTS.sm,
    color: COLORS.textSecondary,
    marginTop: SPACING.sm,
  },
  emptyContainer: {
    alignItems: 'center',
    paddingVertical: SPACING.xl,
  },
  emptyTitle: {
    fontSize: FONTS.lg,
    color: COLORS.textPrimary,
    fontWeight: '600',
    marginTop: SPACING.md,
    marginBottom: SPACING.sm,
  },
  emptySubtitle: {
    fontSize: FONTS.sm,
    color: COLORS.textSecondary,
    textAlign: 'center',
    paddingHorizontal: SPACING.lg,
  },
  videosGrid: {
    gap: SPACING.md,
  },
  videoCard: {
    backgroundColor: COLORS.surface,
    borderRadius: BORDER_RADIUS.lg,
    padding: SPACING.lg,
    marginBottom: SPACING.md,
    borderLeftWidth: 4,
    borderLeftColor: COLORS.primary,
  },
  videoCardHeader: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'flex-start',
    marginBottom: SPACING.md,
  },
  videoInfo: {
    flex: 1,
  },
  videoTitle: {
    fontSize: FONTS.lg,
    color: COLORS.textPrimary,
    fontWeight: '600',
    marginBottom: SPACING.xs,
  },
  videoDate: {
    fontSize: FONTS.xs,
    color: COLORS.textSecondary,
  },
  videoStatus: {
    flexDirection: 'row',
    alignItems: 'center',
  },
  statusText: {
    fontSize: FONTS.xs,
    fontWeight: '500',
    marginLeft: SPACING.xs,
  },
  videoStats: {
    flexDirection: 'row',
    justifyContent: 'space-around',
    marginBottom: SPACING.lg,
    paddingVertical: SPACING.md,
    backgroundColor: COLORS.background,
    borderRadius: BORDER_RADIUS.md,
  },
  statItem: {
    alignItems: 'center',
  },
  statValue: {
    fontSize: FONTS.lg,
    color: COLORS.textPrimary,
    fontWeight: '700',
    marginTop: SPACING.xs,
  },
  statLabel: {
    fontSize: FONTS.xs,
    color: COLORS.textSecondary,
    marginTop: SPACING.xs,
  },
  videoActions: {
    flexDirection: 'row',
    gap: SPACING.sm,
  },
  actionButton: {
    flex: 1,
  },
  datasetsContainer: {
    alignItems: 'center',
    paddingVertical: SPACING.xl,
  },
  datasetsTitle: {
    fontSize: FONTS.lg,
    color: COLORS.textPrimary,
    fontWeight: '600',
    marginBottom: SPACING.sm,
  },
  datasetsSubtitle: {
    fontSize: FONTS.sm,
    color: COLORS.textSecondary,
    textAlign: 'center',
    marginBottom: SPACING.lg,
    paddingHorizontal: SPACING.lg,
  },
  datasetStats: {
    flexDirection: 'row',
    justifyContent: 'space-around',
    width: '100%',
    paddingHorizontal: SPACING.lg,
  },
  datasetStat: {
    alignItems: 'center',
  },
  datasetStatValue: {
    fontSize: FONTS.xl,
    color: COLORS.primary,
    fontWeight: '700',
  },
  datasetStatLabel: {
    fontSize: FONTS.xs,
    color: COLORS.textSecondary,
    marginTop: SPACING.xs,
    textAlign: 'center',
  },
  bottomSpacing: {
    height: SPACING.lg,
  },
  // Frame Modal Styles
  frameModalContainer: {
    flex: 1,
    backgroundColor: COLORS.background,
  },
  frameModalHeader: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    paddingHorizontal: SPACING.lg,
    paddingVertical: SPACING.md,
    borderBottomWidth: 1,
    borderBottomColor: COLORS.border,
  },
  frameModalTitle: {
    fontSize: FONTS.lg,
    color: COLORS.textPrimary,
    fontWeight: '600',
  },
  closeButton: {
    padding: SPACING.xs,
  },
  frameModalContent: {
    flex: 1,
    padding: SPACING.lg,
  },
  frameContainer: {
    alignItems: 'center',
  },
  frameInfo: {
    fontSize: FONTS.lg,
    color: COLORS.textPrimary,
    fontWeight: '600',
    marginBottom: SPACING.lg,
  },
  objectsList: {
    width: '100%',
  },
  objectsTitle: {
    fontSize: FONTS.md,
    color: COLORS.textPrimary,
    fontWeight: '600',
    marginBottom: SPACING.md,
  },
  objectItem: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    paddingVertical: SPACING.sm,
    paddingHorizontal: SPACING.md,
    backgroundColor: COLORS.surface,
    borderRadius: BORDER_RADIUS.sm,
    marginBottom: SPACING.sm,
  },
  objectLabel: {
    fontSize: FONTS.sm,
    color: COLORS.textPrimary,
    fontWeight: '500',
  },
  objectConfidence: {
    fontSize: FONTS.sm,
    color: COLORS.primary,
    fontWeight: '600',
  },
  noObjectsText: {
    fontSize: FONTS.sm,
    color: COLORS.textSecondary,
    fontStyle: 'italic',
  },
  frameModalFooter: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    padding: SPACING.lg,
    borderTopWidth: 1,
    borderTopColor: COLORS.border,
  },
  // Review Modal Styles
  reviewContainer: {
    alignItems: 'center',
    paddingVertical: SPACING.lg,
  },
  reviewVideoTitle: {
    fontSize: FONTS.xl,
    color: COLORS.textPrimary,
    fontWeight: '700',
    marginBottom: SPACING.md,
  },
  reviewStats: {
    flexDirection: 'row',
    justifyContent: 'space-around',
    width: '100%',
    marginBottom: SPACING.md,
  },
  reviewStatItem: {
    alignItems: 'center',
  },
  reviewStatLabel: {
    fontSize: FONTS.sm,
    color: COLORS.textSecondary,
    marginBottom: SPACING.xs,
  },
  reviewStatValue: {
    fontSize: FONTS.xl,
    fontWeight: '700',
  },
  reviewNotesContainer: {
    width: '100%',
    marginBottom: SPACING.md,
  },
  reviewNotesLabel: {
    fontSize: FONTS.md,
    color: COLORS.textPrimary,
    fontWeight: '600',
    marginBottom: SPACING.sm,
  },
  reviewNotesInput: {
    borderWidth: 1,
    borderColor: COLORS.border,
    borderRadius: BORDER_RADIUS.md,
    padding: SPACING.md,
    fontSize: FONTS.sm,
    color: COLORS.textPrimary,
    backgroundColor: COLORS.surface,
    minHeight: 100,
    textAlignVertical: 'top',
  },
  reviewActions: {
    flexDirection: 'row',
    gap: SPACING.sm,
    width: '100%',
    paddingHorizontal: SPACING.md,
  },
  reviewActionButton: {
    flex: 1,
  },
});

export default LibraryScreen;
