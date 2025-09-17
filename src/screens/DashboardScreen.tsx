import React, { useState, useEffect } from 'react';
import {
  View,
  Text,
  StyleSheet,
  ScrollView,
  TouchableOpacity,
  Dimensions,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { Ionicons } from '@expo/vector-icons';
import { COLORS, FONTS, SPACING, BORDER_RADIUS } from '../constants/theme';
import Button from '../components/Button';
import Card from '../components/Card';
import { useNavigation } from '@react-navigation/native';
import { videoService } from '../lib/videoService';
import { VideoMetadata } from '../types/video';

const { width } = Dimensions.get('window');

const DashboardScreen: React.FC = () => {
  const navigation = useNavigation();
  const [stats, setStats] = useState({
    totalVideos: 0,
    totalFrames: 0,
    totalObjects: 0,
    highQualityDatasets: 0,
    totalRevenue: 0,
  });

  useEffect(() => {
    loadDashboardStats();
    
    // Set up real-time subscription for live updates
    const unsubscribe = videoService.subscribeToVideoUpdates((updatedVideos) => {
      console.log('🔄 DashboardScreen: Real-time update received:', updatedVideos.length);
      updateStatsFromVideos(updatedVideos);
    });
    
    // Cleanup subscription on unmount
    return () => {
      if (unsubscribe) {
        unsubscribe();
      }
    };
  }, []);

  const updateStatsFromVideos = (videos: VideoMetadata[]) => {
    try {
      if (videos && Array.isArray(videos)) {
        const totalVideos = videos.length;
        const totalFrames = videos.reduce((sum, video) => 
          sum + (video.analysis_result?.metadata?.total_frames || video.frame_count || 0), 0
        );
        const totalObjects = videos.reduce((sum, video) => 
          sum + (video.analysis_result?.metadata?.total_objects || video.ai_labels?.total_labels || 0), 0
        );
        const highQualityDatasets = videos.filter(video => {
          const qualityScore = video.analysis_result?.metadata?.quality_score || 0;
          return qualityScore >= 70;
        }).length;
        
        setStats({
          totalVideos,
          totalFrames,
          totalObjects,
          highQualityDatasets,
          totalRevenue: 0, // TODO: Implement revenue tracking
        });
      }
    } catch (error) {
      console.error('Failed to update dashboard stats:', error);
    }
  };

  const loadDashboardStats = async () => {
    try {
      const videos = await videoService.getVideos();
      if (videos && Array.isArray(videos)) {
        const totalVideos = videos.length;
        const totalFrames = videos.reduce((sum, video) => 
          sum + (video.analysis_result?.metadata?.total_frames || video.frame_count || 0), 0
        );
        const totalObjects = videos.reduce((sum, video) => 
          sum + (video.analysis_result?.metadata?.total_objects || video.ai_labels?.total_labels || 0), 0
        );
        const highQualityDatasets = videos.filter(video => {
          const qualityScore = video.analysis_result?.metadata?.quality_score || 0;
          return qualityScore >= 70;
        }).length;
        
        setStats({
          totalVideos,
          totalFrames,
          totalObjects,
          highQualityDatasets,
          totalRevenue: 0, // TODO: Implement revenue tracking
        });
      }
    } catch (error) {
      console.error('Failed to load dashboard stats:', error);
    }
  };

  const handleDataCollection = () => {
    navigation.navigate('DataCollection' as never);
  };

  const handleDatasetCuration = () => {
    navigation.navigate('DatasetCuration' as never);
  };

  const handleViewAllDatasets = () => {
    navigation.navigate('DatasetCuration' as never);
  };

  return (
    <SafeAreaView style={styles.container}>
      <ScrollView style={styles.scrollView} showsVerticalScrollIndicator={false}>
        {/* Header */}
        <View style={styles.header}>
          <Text style={styles.headerTitle}>🚀 Obscuro</Text>
          <Text style={styles.headerSubtitle}>AI Data Collection & Dataset Curation</Text>
        </View>

        {/* Quick Actions */}
        <View style={styles.quickActionsSection}>
          <Text style={styles.sectionTitle}>⚡ Quick Actions</Text>
          <View style={styles.quickActionsGrid}>
            <TouchableOpacity style={styles.quickActionCard} onPress={handleDataCollection}>
              <View style={styles.quickActionIcon}>
                <Ionicons name="videocam" size={32} color={COLORS.primary} />
              </View>
              <Text style={styles.quickActionTitle}>Data Collection</Text>
              <Text style={styles.quickActionSubtitle}>Upload & analyze videos</Text>
            </TouchableOpacity>
            
            <TouchableOpacity style={styles.quickActionCard} onPress={handleDatasetCuration}>
              <View style={styles.quickActionIcon}>
                <Ionicons name="folder" size={32} color={COLORS.success} />
              </View>
              <Text style={styles.quickActionTitle}>Dataset Curation</Text>
              <Text style={styles.quickActionSubtitle}>Review & export data</Text>
            </TouchableOpacity>
          </View>
        </View>

        {/* Statistics Grid */}
        <View style={styles.statsSection}>
          <Text style={styles.sectionTitle}>📊 Platform Statistics</Text>
          <View style={styles.statsGrid}>
            <View style={styles.statCard}>
              <Ionicons name="videocam" size={24} color={COLORS.primary} />
              <Text style={styles.statNumber}>{stats.totalVideos}</Text>
              <Text style={styles.statLabel}>Total Videos</Text>
            </View>
            <View style={styles.statCard}>
              <Ionicons name="images" size={24} color={COLORS.success} />
              <Text style={styles.statNumber}>{stats.totalFrames}</Text>
              <Text style={styles.statLabel}>Total Frames</Text>
            </View>
            <View style={styles.statCard}>
              <Ionicons name="eye" size={24} color={COLORS.warning} />
              <Text style={styles.statNumber}>{stats.totalObjects}</Text>
              <Text style={styles.statLabel}>Objects Detected</Text>
            </View>
            <View style={styles.statCard}>
              <Ionicons name="star" size={24} color={COLORS.success} />
              <Text style={styles.statNumber}>{stats.highQualityDatasets}</Text>
              <Text style={styles.statLabel}>High Quality</Text>
            </View>
          </View>
        </View>

        {/* Revenue Section */}
        <View style={styles.revenueSection}>
          <Text style={styles.sectionTitle}>💰 Revenue Overview</Text>
          <Card style={styles.revenueCard}>
            <View style={styles.revenueHeader}>
              <View style={styles.revenueIcon}>
                <Ionicons name="cash" size={32} color={COLORS.success} />
              </View>
              <View style={styles.revenueInfo}>
                <Text style={styles.revenueAmount}>${stats.totalRevenue}</Text>
                <Text style={styles.revenueLabel}>Total Revenue</Text>
              </View>
            </View>
            <View style={styles.revenueStats}>
              <View style={styles.revenueStat}>
                <Text style={styles.revenueStatValue}>0</Text>
                <Text style={styles.revenueStatLabel}>Datasets Sold</Text>
              </View>
              <View style={styles.revenueStat}>
                <Text style={styles.revenueStatValue}>0</Text>
                <Text style={styles.revenueStatLabel}>Active Customers</Text>
              </View>
            </View>
          </Card>
        </View>

        {/* Recent Activity */}
        <View style={styles.activitySection}>
          <View style={styles.activityHeader}>
            <Text style={styles.sectionTitle}>📋 Recent Activity</Text>
            <TouchableOpacity onPress={handleViewAllDatasets}>
              <Text style={styles.viewAllText}>View All</Text>
            </TouchableOpacity>
          </View>
          
          <Card style={styles.activityCard}>
            <View style={styles.activityItem}>
              <View style={styles.activityIcon}>
                <Ionicons name="videocam" size={20} color={COLORS.primary} />
              </View>
              <View style={styles.activityContent}>
                <Text style={styles.activityTitle}>Video Analysis Complete</Text>
                <Text style={styles.activityDescription}>
                  DETR model processed 15 frames, detected 23 objects
                </Text>
                <Text style={styles.activityTime}>2 minutes ago</Text>
              </View>
            </View>
            
            <View style={styles.activityItem}>
              <View style={styles.activityIcon}>
                <Ionicons name="folder" size={20} color={COLORS.success} />
              </View>
              <View style={styles.activityContent}>
                <Text style={styles.activityTitle}>Dataset Ready for Export</Text>
                <Text style={styles.activityDescription}>
                  High-quality dataset with 85% confidence score
                </Text>
                <Text style={styles.activityTime}>1 hour ago</Text>
              </View>
            </View>
            
            <View style={styles.activityItem}>
              <View style={styles.activityIcon}>
                <Ionicons name="download" size={20} color={COLORS.warning} />
              </View>
              <View style={styles.activityContent}>
                <Text style={styles.activityTitle}>Dataset Exported</Text>
                <Text style={styles.activityDescription}>
                  COCO format exported successfully
                </Text>
                <Text style={styles.activityTime}>3 hours ago</Text>
              </View>
            </View>
          </Card>
        </View>

        {/* Bottom Spacing */}
        <View style={styles.bottomSpacing} />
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
  header: {
    alignItems: 'center',
    paddingHorizontal: SPACING.lg,
    paddingVertical: SPACING.xl,
  },
  headerTitle: {
    fontSize: FONTS['2xl'],
    color: COLORS.textPrimary,
    fontWeight: '700',
    marginBottom: SPACING.sm,
  },
  headerSubtitle: {
    fontSize: FONTS.sm,
    color: COLORS.textSecondary,
    textAlign: 'center',
  },
  quickActionsSection: {
    paddingHorizontal: SPACING.lg,
    marginBottom: SPACING.xl,
  },
  sectionTitle: {
    fontSize: FONTS.lg,
    color: COLORS.textPrimary,
    fontWeight: '600',
    marginBottom: SPACING.md,
  },
  quickActionsGrid: {
    flexDirection: 'row',
    gap: SPACING.md,
  },
  quickActionCard: {
    flex: 1,
    backgroundColor: COLORS.surface,
    borderRadius: BORDER_RADIUS.lg,
    padding: SPACING.lg,
    alignItems: 'center',
    borderWidth: 1,
    borderColor: COLORS.border,
  },
  quickActionIcon: {
    marginBottom: SPACING.sm,
  },
  quickActionTitle: {
    fontSize: FONTS.md,
    color: COLORS.textPrimary,
    fontWeight: '600',
    marginBottom: SPACING.xs,
    textAlign: 'center',
  },
  quickActionSubtitle: {
    fontSize: FONTS.xs,
    color: COLORS.textSecondary,
    textAlign: 'center',
  },
  statsSection: {
    paddingHorizontal: SPACING.lg,
    marginBottom: SPACING.xl,
  },
  statsGrid: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: SPACING.md,
  },
  statCard: {
    width: (width - SPACING.lg * 2 - SPACING.md) / 2,
    backgroundColor: COLORS.surface,
    borderRadius: BORDER_RADIUS.lg,
    padding: SPACING.lg,
    alignItems: 'center',
    borderWidth: 1,
    borderColor: COLORS.border,
  },
  statNumber: {
    fontSize: FONTS.xl,
    color: COLORS.textPrimary,
    fontWeight: '700',
    marginTop: SPACING.sm,
    marginBottom: SPACING.xs,
  },
  statLabel: {
    fontSize: FONTS.xs,
    color: COLORS.textSecondary,
    textAlign: 'center',
    fontWeight: '500',
  },
  revenueSection: {
    paddingHorizontal: SPACING.lg,
    marginBottom: SPACING.xl,
  },
  revenueCard: {
    padding: SPACING.lg,
  },
  revenueHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    marginBottom: SPACING.lg,
  },
  revenueIcon: {
    marginRight: SPACING.md,
  },
  revenueInfo: {
    flex: 1,
  },
  revenueAmount: {
    fontSize: FONTS['2xl'],
    color: COLORS.success,
    fontWeight: '700',
    marginBottom: SPACING.xs,
  },
  revenueLabel: {
    fontSize: FONTS.sm,
    color: COLORS.textSecondary,
  },
  revenueStats: {
    flexDirection: 'row',
    justifyContent: 'space-around',
    paddingTop: SPACING.lg,
    borderTopWidth: 1,
    borderTopColor: COLORS.border,
  },
  revenueStat: {
    alignItems: 'center',
  },
  revenueStatValue: {
    fontSize: FONTS.lg,
    color: COLORS.textPrimary,
    fontWeight: '600',
    marginBottom: SPACING.xs,
  },
  revenueStatLabel: {
    fontSize: FONTS.xs,
    color: COLORS.textSecondary,
  },
  activitySection: {
    paddingHorizontal: SPACING.lg,
    marginBottom: SPACING.xl,
  },
  activityHeader: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    marginBottom: SPACING.md,
  },
  viewAllText: {
    fontSize: FONTS.sm,
    color: COLORS.primary,
    fontWeight: '500',
  },
  activityCard: {
    padding: SPACING.lg,
  },
  activityItem: {
    flexDirection: 'row',
    marginBottom: SPACING.lg,
  },
  activityIcon: {
    marginRight: SPACING.md,
    marginTop: 2,
  },
  activityContent: {
    flex: 1,
  },
  activityTitle: {
    fontSize: FONTS.md,
    color: COLORS.textPrimary,
    fontWeight: '600',
    marginBottom: SPACING.xs,
  },
  activityDescription: {
    fontSize: FONTS.sm,
    color: COLORS.textSecondary,
    marginBottom: SPACING.xs,
  },
  activityTime: {
    fontSize: FONTS.xs,
    color: COLORS.textSecondary,
    fontStyle: 'italic',
  },
  bottomSpacing: {
    height: SPACING.xl,
  },
});

export default DashboardScreen;
