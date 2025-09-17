import React, { useState, useEffect, useCallback } from 'react';
import {
  View,
  Text,
  ScrollView,
  StyleSheet,
  RefreshControl,
  Alert,
  Dimensions,
  TouchableOpacity,
  ActivityIndicator,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useNavigation } from '@react-navigation/native';
import { useAuth } from '../hooks/useAuth';
import { supabase } from '../lib/supabase';
import { MaterialIcons, MaterialCommunityIcons, Ionicons } from '@expo/vector-icons';

// Widget Components
import DashboardWidget from '../components/admin/DashboardWidget';
import MetricCard from '../components/admin/MetricCard';
import ChartWidget from '../components/admin/ChartWidget';
import SystemHealthGauge from '../components/admin/SystemHealthGauge';
import EventListWidget from '../components/admin/EventListWidget';
import WebhookStatusTable from '../components/admin/WebhookStatusTable';
import ActivityHeatmap from '../components/admin/ActivityHeatmap';

// Types
interface DashboardData {
  dataCollection: any;
  datasetQuality: any;
  salesMetrics: any;
  userActivity: any;
  systemHealth: any;
  recentEvents: any;
  webhookStatus: any;
  activityHeatmap: any;
  performanceMetrics: any;
}

interface FilterOptions {
  timeRange: string;
  refreshInterval: number;
  showCharts: boolean;
  showMetrics: boolean;
  showTables: boolean;
}

const AdminDashboardScreen: React.FC = () => {
  const { user } = useAuth();
  const navigation = useNavigation();
  const [dashboardData, setDashboardData] = useState<DashboardData | null>(null);
  const [loading, setLoading] = useState(true);
  const [refreshing, setRefreshing] = useState(false);
  const [filterOptions, setFilterOptions] = useState<FilterOptions>({
    timeRange: '30_days',
    refreshInterval: 300,
    showCharts: true,
    showMetrics: true,
    showTables: true,
  });
  const [autoRefresh, setAutoRefresh] = useState(true);
  const [lastUpdated, setLastUpdated] = useState<Date>(new Date());

  // Dashboard verilerini yükle
  const loadDashboardData = useCallback(async () => {
    try {
      setLoading(true);
      
      // Yeni sistem mimarisine göre RPC fonksiyonlarını çağır
      const [
        dataCollectionResponse,
        datasetQualityResponse,
        salesMetricsResponse,
        userActivityResponse,
        systemHealthResponse,
        recentEventsResponse,
        webhookStatusResponse,
        activityHeatmapResponse,
        performanceMetricsResponse
      ] = await Promise.all([
        supabase.rpc('get_data_collection_metrics', { time_range: filterOptions.timeRange }),
        supabase.rpc('get_dataset_quality_stats'),
        supabase.rpc('get_sales_metrics', { time_range: filterOptions.timeRange }),
        supabase.rpc('get_user_activity_stats', { time_range: filterOptions.timeRange }),
        supabase.rpc('get_system_health_status'),
        supabase.rpc('get_recent_events', { limit_count: 10 }),
        supabase.rpc('get_webhook_status_info'),
        supabase.rpc('get_activity_heatmap_data', { days_back: 7 }),
        supabase.rpc('get_performance_metrics', { time_range: '24_hours' })
      ]);

      // Response'ları kontrol et ve data'yı set et
      if (dataCollectionResponse.error) {
        console.error('Data Collection Error:', dataCollectionResponse.error);
      }
      if (datasetQualityResponse.error) {
        console.error('Dataset Quality Error:', datasetQualityResponse.error);
      }
      if (salesMetricsResponse.error) {
        console.error('Sales Metrics Error:', salesMetricsResponse.error);
      }
      if (userActivityResponse.error) {
        console.error('User Activity Error:', userActivityResponse.error);
      }
      if (systemHealthResponse.error) {
        console.error('System Health Error:', systemHealthResponse.error);
      }
      if (recentEventsResponse.error) {
        console.error('Recent Events Error:', recentEventsResponse.error);
      }
      if (webhookStatusResponse.error) {
        console.error('Webhook Status Error:', webhookStatusResponse.error);
      }
      if (activityHeatmapResponse.error) {
        console.error('Activity Heatmap Error:', activityHeatmapResponse.error);
      }
      if (performanceMetricsResponse.error) {
        console.error('Performance Metrics Error:', performanceMetricsResponse.error);
      }

      // Dashboard data'yı set et
      setDashboardData({
        dataCollection: dataCollectionResponse.data || {
          totalVideos: 0,
          totalFrames: 0,
          totalObjects: 0,
          averageQuality: 0,
          processingTime: 0
        },
        datasetQuality: datasetQualityResponse.data || {
          highQuality: 0,
          mediumQuality: 0,
          lowQuality: 0,
          readyForExport: 0,
          needsReview: 0
        },
        salesMetrics: salesMetricsResponse.data || {
          totalRevenue: 0,
          datasetsSold: 0,
          activeCustomers: 0,
          averagePrice: 0,
          monthlyGrowth: 0
        },
        userActivity: userActivityResponse.data || {
          activeUsers: 0,
          newUsers: 0,
          uploadsToday: 0,
          exportsToday: 0
        },
        systemHealth: systemHealthResponse.data || {
          status: 'healthy',
          uptime: 0,
          errorRate: 0,
          responseTime: 0
        },
        recentEvents: recentEventsResponse.data || [],
        webhookStatus: webhookStatusResponse.data || [],
        activityHeatmap: activityHeatmapResponse.data || [],
        performanceMetrics: performanceMetricsResponse.data || {
          cpuUsage: 0,
          memoryUsage: 0,
          diskUsage: 0,
          networkLatency: 0
        }
      });

      setLastUpdated(new Date());
    } catch (error) {
      console.error('Dashboard data loading failed:', error);
      Alert.alert('Error', 'Failed to load dashboard data');
    } finally {
      setLoading(false);
    }
  }, [filterOptions.timeRange]);

  // Auto-refresh effect
  useEffect(() => {
    if (!autoRefresh) return;

    const interval = setInterval(() => {
      loadDashboardData();
    }, filterOptions.refreshInterval * 1000);

    return () => clearInterval(interval);
  }, [autoRefresh, filterOptions.refreshInterval, loadDashboardData]);

  // Initial load
  useEffect(() => {
    loadDashboardData();
  }, [loadDashboardData]);

  const onRefresh = async () => {
    setRefreshing(true);
    await loadDashboardData();
    setRefreshing(false);
  };

  const toggleAutoRefresh = () => {
    setAutoRefresh(!autoRefresh);
  };

  if (loading) {
    return (
      <SafeAreaView style={styles.container}>
        <View style={styles.loadingContainer}>
          <ActivityIndicator size="large" color="#3B82F6" />
          <Text style={styles.loadingText}>Loading Admin Dashboard...</Text>
        </View>
      </SafeAreaView>
    );
  }

  return (
    <SafeAreaView style={styles.container}>
      <ScrollView
        style={styles.scrollView}
        refreshControl={
          <RefreshControl refreshing={refreshing} onRefresh={onRefresh} />
        }
      >
        {/* Header */}
        <View style={styles.header}>
          <View style={styles.headerLeft}>
            <Text style={styles.headerTitle}>🚀 Admin Dashboard</Text>
            <Text style={styles.headerSubtitle}>Data Collection & Sales Analytics</Text>
          </View>
          <View style={styles.headerRight}>
            <TouchableOpacity
              style={[styles.autoRefreshButton, autoRefresh && styles.autoRefreshActive]}
              onPress={toggleAutoRefresh}
            >
              <Ionicons 
                name={autoRefresh ? "refresh-circle" : "refresh-circle-outline"} 
                size={24} 
                color={autoRefresh ? "#10B981" : "#6B7280"} 
              />
            </TouchableOpacity>
            <Text style={styles.lastUpdated}>
              Last: {lastUpdated.toLocaleTimeString()}
            </Text>
          </View>
        </View>

        {/* Data Collection Metrics */}
        <View style={styles.section}>
          <Text style={styles.sectionTitle}>📊 Data Collection Overview</Text>
          <View style={styles.metricsGrid}>
            <MetricCard
              title="Total Videos"
              value={dashboardData?.dataCollection?.totalVideos || 0}
              icon="videocam"
              color="#3B82F6"
              trend="+12%"
            />
            <MetricCard
              title="Total Frames"
              value={dashboardData?.dataCollection?.totalFrames || 0}
              icon="images"
              color="#10B981"
              trend="+8%"
            />
            <MetricCard
              title="Objects Detected"
              value={dashboardData?.dataCollection?.totalObjects || 0}
              icon="eye"
              color="#F59E0B"
              trend="+15%"
            />
            <MetricCard
              title="Avg Quality"
              value={`${dashboardData?.dataCollection?.averageQuality || 0}%`}
              icon="star"
              color="#8B5CF6"
              trend="+5%"
            />
          </View>
        </View>

        {/* Dataset Quality & Export */}
        <View style={styles.section}>
          <Text style={styles.sectionTitle}>📦 Dataset Quality & Export</Text>
          <View style={styles.metricsGrid}>
            <MetricCard
              title="High Quality"
              value={dashboardData?.datasetQuality?.highQuality || 0}
              icon="checkmark-circle"
              color="#10B981"
              trend="+20%"
            />
            <MetricCard
              title="Ready for Export"
              value={dashboardData?.datasetQuality?.readyForExport || 0}
              icon="download"
              color="#3B82F6"
              trend="+18%"
            />
            <MetricCard
              title="Needs Review"
              value={dashboardData?.datasetQuality?.needsReview || 0}
              icon="alert-circle"
              color="#F59E0B"
              trend="-5%"
            />
            <MetricCard
              title="Processing Time"
              value={`${dashboardData?.dataCollection?.processingTime || 0}s`}
              icon="time"
              color="#8B5CF6"
              trend="-12%"
            />
          </View>
        </View>

        {/* Sales & Revenue */}
        <View style={styles.section}>
          <Text style={styles.sectionTitle}>💰 Sales & Revenue</Text>
          <View style={styles.metricsGrid}>
            <MetricCard
              title="Total Revenue"
              value={`$${dashboardData?.salesMetrics?.totalRevenue || 0}`}
              icon="cash"
              color="#10B981"
              trend="+25%"
            />
            <MetricCard
              title="Datasets Sold"
              value={dashboardData?.salesMetrics?.datasetsSold || 0}
              icon="package"
              color="#3B82F6"
              trend="+15%"
            />
            <MetricCard
              title="Active Customers"
              value={dashboardData?.salesMetrics?.activeCustomers || 0}
              icon="people"
              color="#F59E0B"
              trend="+8%"
            />
            <MetricCard
              title="Avg Price"
              value={`$${dashboardData?.salesMetrics?.averagePrice || 0}`}
              icon="pricetag"
              color="#8B5CF6"
              trend="+12%"
            />
          </View>
        </View>

        {/* User Activity */}
        <View style={styles.section}>
          <Text style={styles.sectionTitle}>👥 User Activity</Text>
          <View style={styles.metricsGrid}>
            <MetricCard
              title="Active Users"
              value={dashboardData?.userActivity?.activeUsers || 0}
              icon="people-circle"
              color="#3B82F6"
              trend="+10%"
            />
            <MetricCard
              title="New Users"
              value={dashboardData?.userActivity?.newUsers || 0}
              icon="person-add"
              color="#10B981"
              trend="+22%"
            />
            <MetricCard
              title="Uploads Today"
              value={dashboardData?.userActivity?.uploadsToday || 0}
              icon="cloud-upload"
              color="#F59E0B"
              trend="+18%"
            />
            <MetricCard
              title="Exports Today"
              value={dashboardData?.userActivity?.exportsToday || 0}
              icon="download"
              color="#8B5CF6"
              trend="+30%"
            />
          </View>
        </View>

        {/* System Health */}
        <View style={styles.section}>
          <Text style={styles.sectionTitle}>⚡ System Health</Text>
          <View style={styles.systemHealthContainer}>
            <SystemHealthGauge
              data={dashboardData?.systemHealth || {}}
              performanceMetrics={dashboardData?.performanceMetrics || {}}
            />
          </View>
        </View>

        {/* Charts Row */}
        {filterOptions.showCharts && (
          <View style={styles.section}>
            <Text style={styles.sectionTitle}>📈 Analytics & Trends</Text>
            <View style={styles.chartsRow}>
              <ChartWidget
                title="Data Collection Trend"
                data={dashboardData?.dataCollection || {}}
                type="line"
                style={styles.chartWidget}
              />
              <ChartWidget
                title="Quality Distribution"
                data={dashboardData?.datasetQuality || {}}
                type="pie"
                style={styles.chartWidget}
              />
            </View>
          </View>
        )}

        {/* Recent Events */}
        <View style={styles.section}>
          <Text style={styles.sectionTitle}>📋 Recent Events</Text>
          <EventListWidget events={dashboardData?.recentEvents || []} />
        </View>

        {/* Webhook Status */}
        <View style={styles.section}>
          <Text style={styles.sectionTitle}>🔗 Webhook Status</Text>
          <WebhookStatusTable webhooks={dashboardData?.webhookStatus || []} />
        </View>

        {/* Activity Heatmap */}
        <View style={styles.section}>
          <Text style={styles.sectionTitle}>🔥 Activity Heatmap</Text>
          <ActivityHeatmap data={dashboardData?.activityHeatmap || []} />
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
    backgroundColor: '#0A0F1C',
  },
  scrollView: {
    flex: 1,
  },
  loadingContainer: {
    flex: 1,
    justifyContent: 'center',
    alignItems: 'center',
  },
  loadingText: {
    color: '#E5E7EB',
    fontSize: 16,
    marginTop: 16,
  },
  header: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'flex-start',
    paddingHorizontal: 20,
    paddingVertical: 20,
    borderBottomWidth: 1,
    borderBottomColor: '#1E293B',
  },
  headerLeft: {
    flex: 1,
  },
  headerTitle: {
    fontSize: 24,
    fontWeight: '700',
    color: '#F9FAFB',
    marginBottom: 4,
  },
  headerSubtitle: {
    fontSize: 14,
    color: '#9CA3AF',
  },
  headerRight: {
    alignItems: 'flex-end',
  },
  autoRefreshButton: {
    padding: 8,
    marginBottom: 8,
  },
  autoRefreshActive: {
    backgroundColor: '#1E293B',
    borderRadius: 8,
  },
  lastUpdated: {
    fontSize: 12,
    color: '#6B7280',
  },
  section: {
    paddingHorizontal: 20,
    paddingVertical: 20,
    borderBottomWidth: 1,
    borderBottomColor: '#1E293B',
  },
  sectionTitle: {
    fontSize: 18,
    fontWeight: '600',
    color: '#F9FAFB',
    marginBottom: 16,
  },
  metricsGrid: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 12,
  },
  systemHealthContainer: {
    alignItems: 'center',
  },
  chartsRow: {
    flexDirection: 'row',
    gap: 16,
  },
  chartWidget: {
    flex: 1,
  },
  bottomSpacing: {
    height: 40,
  },
});

export default AdminDashboardScreen;
