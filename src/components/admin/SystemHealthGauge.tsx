import React from 'react';
import { View, Text, StyleSheet, Dimensions } from 'react-native';
import { MaterialIcons } from '@expo/vector-icons';
import Svg, { Circle, G } from 'react-native-svg';

interface SystemHealthData {
  health_score: number;
  status: string;
  color: string;
  metrics: {
    user_activity: boolean;
    task_completion: boolean;
    webhook_success: boolean;
    low_error_rate: boolean;
  };
  last_updated: string;
}

interface SystemHealthGaugeProps {
  data: SystemHealthData;
  height: number;
}

const { width } = Dimensions.get('window');

const SystemHealthGauge: React.FC<SystemHealthGaugeProps> = ({ data, height }) => {
  if (!data) {
    return (
      <View style={[styles.container, { height }]}>
        <Text style={styles.errorText}>Veri yüklenemedi</Text>
      </View>
    );
  }

  const { health_score, status, color, metrics } = data;
  
  // Metrics null check
  if (!metrics || typeof metrics !== 'object') {
    return (
      <View style={[styles.container, { height }]}>
        <Text style={styles.errorText}>Metrics verisi yüklenemedi</Text>
      </View>
    );
  }
  
  // Gauge hesaplamaları
  const radius = Math.min(width * 0.15, height * 0.3);
  const strokeWidth = 8;
  const circumference = 2 * Math.PI * radius;
  const progress = (health_score / 100) * circumference;
  const remaining = circumference - progress;

  const getStatusText = () => {
    switch (status) {
      case 'excellent':
        return 'Mükemmel';
      case 'good':
        return 'İyi';
      case 'fair':
        return 'Orta';
      case 'poor':
        return 'Kötü';
      case 'critical':
        return 'Kritik';
      default:
        return 'Bilinmiyor';
    }
  };

  const getStatusIcon = () => {
    switch (status) {
      case 'excellent':
        return 'check-circle';
      case 'good':
        return 'check';
      case 'fair':
        return 'info';
      case 'poor':
        return 'warning';
      case 'critical':
        return 'error';
      default:
        return 'help';
    }
  };

  return (
    <View style={[styles.container, { height }]}>
      <View style={styles.titleContainer}>
        <MaterialIcons name="security" size={20} color="#3B82F6" />
        <Text style={styles.title}>Sistem Sağlığı</Text>
      </View>
      
      {/* Gauge Chart */}
      <View style={styles.gaugeContainer}>
        <Svg width={radius * 2 + strokeWidth} height={radius * 2 + strokeWidth}>
          <G rotation="-90" origin={`${radius + strokeWidth / 2}, ${radius + strokeWidth / 2}`}>
            {/* Background Circle */}
            <Circle
              cx={radius + strokeWidth / 2}
              cy={radius + strokeWidth / 2}
              r={radius}
              stroke="#374151"
              strokeWidth={strokeWidth}
              fill="transparent"
            />
            {/* Progress Circle */}
            <Circle
              cx={radius + strokeWidth / 2}
              cy={radius + strokeWidth / 2}
              r={radius}
              stroke={color}
              strokeWidth={strokeWidth}
              fill="transparent"
              strokeDasharray={`${progress} ${remaining}`}
              strokeLinecap="round"
            />
          </G>
        </Svg>
        
        {/* Center Content */}
        <View style={styles.gaugeCenter}>
          <Text style={[styles.healthScore, { color }]}>{health_score}</Text>
          <Text style={styles.healthScoreUnit}>/100</Text>
        </View>
      </View>

      {/* Status Info */}
      <View style={styles.statusContainer}>
        <View style={styles.statusRow}>
          <MaterialIcons name={getStatusIcon() as any} size={20} color={color} />
          <Text style={[styles.statusText, { color }]}>{getStatusText()}</Text>
        </View>
        <Text style={styles.statusDescription}>
          Sistem sağlık skoru: {health_score}/100
        </Text>
      </View>

      {/* Metrics Grid */}
      <View style={styles.metricsGrid}>
        <View style={styles.metricItem}>
          <View style={[
            styles.metricIndicator,
            { backgroundColor: metrics?.user_activity ? '#10B981' : '#EF4444' }
          ]} />
          <Text style={styles.metricLabel}>Kullanıcı Aktivitesi</Text>
        </View>
        
        <View style={styles.metricItem}>
          <View style={[
            styles.metricIndicator,
            { backgroundColor: metrics?.task_completion ? '#10B981' : '#EF4444' }
          ]} />
          <Text style={styles.metricLabel}>Görev Tamamlama</Text>
        </View>
        
        <View style={styles.metricItem}>
          <View style={[
            styles.metricIndicator,
            { backgroundColor: metrics?.webhook_success ? '#10B981' : '#EF4444' }
          ]} />
          <Text style={styles.metricLabel}>Webhook Başarısı</Text>
        </View>
        
        <View style={styles.metricItem}>
          <View style={[
            styles.metricIndicator,
            { backgroundColor: metrics?.low_error_rate ? '#10B981' : '#EF4444' }
          ]} />
          <Text style={styles.metricLabel}>Düşük Hata Oranı</Text>
        </View>
      </View>
    </View>
  );
};

const styles = StyleSheet.create({
  container: {
    backgroundColor: '#1E293B',
    borderRadius: 12,
    padding: 16,
    borderWidth: 1,
    borderColor: '#374151',
  },
  titleContainer: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
    marginBottom: 20,
    justifyContent: 'center',
  },
  title: {
    fontSize: 18,
    fontWeight: 'bold',
    color: '#F8FAFC',
  },
  gaugeContainer: {
    alignItems: 'center',
    justifyContent: 'center',
    marginBottom: 20,
    position: 'relative',
  },
  gaugeCenter: {
    position: 'absolute',
    alignItems: 'center',
    justifyContent: 'center',
  },
  healthScore: {
    fontSize: 32,
    fontWeight: 'bold',
    lineHeight: 32,
  },
  healthScoreUnit: {
    fontSize: 14,
    color: '#6B7280',
    fontWeight: '500',
  },
  statusContainer: {
    alignItems: 'center',
    marginBottom: 20,
  },
  statusRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
    marginBottom: 8,
  },
  statusText: {
    fontSize: 18,
    fontWeight: 'bold',
  },
  statusDescription: {
    fontSize: 14,
    color: '#9CA3AF',
    textAlign: 'center',
  },
  metricsGrid: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 12,
  },
  metricItem: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
    minWidth: '45%',
  },
  metricIndicator: {
    width: 12,
    height: 12,
    borderRadius: 6,
  },
  metricLabel: {
    fontSize: 12,
    color: '#9CA3AF',
    flex: 1,
  },
  errorText: {
    color: '#EF4444',
    fontSize: 16,
    textAlign: 'center',
  },
});

export default SystemHealthGauge;
