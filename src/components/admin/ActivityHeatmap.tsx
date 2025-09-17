import React from 'react';
import { View, Text, StyleSheet, Dimensions, TouchableOpacity } from 'react-native';
import { MaterialIcons } from '@expo/vector-icons';
import Svg, { Rect, Text as SvgText, G } from 'react-native-svg';

interface HeatmapData {
  data: Array<{
    hour: number;
    day: number;
    activity_level: string;
    user_count: number;
    event_count: number;
  }>;
  time_range: string;
  activity_levels: {
    high: string;
    medium: string;
    low: string;
    very_low: string;
  };
}

interface ActivityHeatmapProps {
  data: HeatmapData;
  height: number;
}

const { width } = Dimensions.get('window');

const ActivityHeatmap: React.FC<ActivityHeatmapProps> = ({ data, height }) => {
  if (!data || !data.data || !Array.isArray(data.data) || data.data.length === 0) {
    return (
      <View style={[styles.container, { height }]}>
        <Text style={styles.errorText}>Veri yüklenemedi</Text>
      </View>
    );
  }

  const getActivityColor = (level: string) => {
    switch (level) {
      case 'high':
        return '#10B981';
      case 'medium':
        return '#3B82F6';
      case 'low':
        return '#F59E0B';
      case 'very_low':
        return '#374151';
      default:
        return '#374151';
    }
  };

  const getDayLabel = (day: number) => {
    const days = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
    return days[day] || '';
  };

  const getHourLabel = (hour: number) => {
    return `${hour}:00`;
  };

  const getActivityDescription = (level: string) => {
    switch (level) {
      case 'high':
        return 'Yüksek aktivite';
      case 'medium':
        return 'Orta aktivite';
      case 'low':
        return 'Düşük aktivite';
      case 'very_low':
        return 'Çok düşük aktivite';
      default:
        return 'Bilinmiyor';
    }
  };

  // Heatmap boyutları
  const chartWidth = width * 0.8;
  const chartHeight = height * 0.7;
  const padding = 60;
  const cellSize = Math.min((chartWidth - padding * 2) / 24, (chartHeight - padding * 2) / 7);
  const graphWidth = cellSize * 24;
  const graphHeight = cellSize * 7;

  // Veri matrisini oluştur (7 gün x 24 saat)
  const createDataMatrix = () => {
    const matrix = Array(7).fill(null).map(() => Array(24).fill(null));
    
    data.data.forEach(item => {
      if (item.day >= 0 && item.day < 7 && item.hour >= 0 && item.hour < 24) {
        matrix[item.day][item.hour] = item;
      }
    });
    
    return matrix;
  };

  const dataMatrix = createDataMatrix();

  return (
    <View style={[styles.container, { height }]}>
      <View style={styles.header}>
        <View style={styles.titleContainer}>
          <MaterialIcons name="grid-on" size={18} color="#3B82F6" />
          <Text style={styles.title}>Kullanıcı Aktivite Heatmap'i</Text>
        </View>
        <TouchableOpacity style={styles.menuButton} activeOpacity={0.7}>
          <MaterialIcons name="more-vert" size={18} color="#6B7280" />
        </TouchableOpacity>
      </View>

      <View style={styles.chartContainer}>
        <Svg width={chartWidth} height={chartHeight}>
          {/* Y-axis labels (days) */}
          {Array.from({ length: 7 }).map((_, dayIndex) => (
            <SvgText
              key={`day-${dayIndex}`}
              x={10}
              y={padding + dayIndex * cellSize + cellSize / 2}
              fontSize="12"
              fill="#9CA3AF"
              textAnchor="end"
              dominantBaseline="middle"
            >
              {getDayLabel(dayIndex)}
            </SvgText>
          ))}

          {/* X-axis labels (hours) */}
          {Array.from({ length: 24 }).map((_, hourIndex) => {
            if (hourIndex % 6 === 0) { // Her 6 saatte bir label göster
              return (
                <SvgText
                  key={`hour-${hourIndex}`}
                  x={padding + hourIndex * cellSize + cellSize / 2}
                  y={chartHeight - 10}
                  fontSize="10"
                  fill="#9CA3AF"
                  textAnchor="middle"
                >
                  {getHourLabel(hourIndex)}
                </SvgText>
              );
            }
            return null;
          })}

          {/* Heatmap cells */}
          {dataMatrix.map((day, dayIndex) =>
            day.map((hourData, hourIndex) => {
              if (!hourData) return null;
              
              const x = padding + hourIndex * cellSize;
              const y = padding + dayIndex * cellSize;
              
              return (
                <G key={`${dayIndex}-${hourIndex}`}>
                  <Rect
                    x={x}
                    y={y}
                    width={cellSize - 1}
                    height={cellSize - 1}
                    fill={getActivityColor(hourData.activity_level)}
                    rx={2}
                  />
                  
                  {/* Tooltip data */}
                  <SvgText
                    x={x + cellSize / 2}
                    y={y + cellSize / 2}
                    fontSize="8"
                    fill="#FFFFFF"
                    textAnchor="middle"
                    dominantBaseline="middle"
                    opacity={0.8}
                  >
                    {hourData.user_count}
                  </SvgText>
                </G>
              );
            })
          )}
        </Svg>
      </View>

      {/* Legend */}
      <View style={styles.legend}>
        <Text style={styles.legendTitle}>Aktivite Seviyeleri:</Text>
                <View style={styles.legendItems}>
          {data.activity_levels && typeof data.activity_levels === 'object' && 
           Object.entries(data.activity_levels).map(([level, description]) => (
            <View key={level} style={styles.legendItem}>
              <View 
                style={[
                  styles.legendColor,
                  { backgroundColor: getActivityColor(level) }
                ]} 
              />
              <Text style={styles.legendText}>{description || 'N/A'}</Text>
            </View>
          ))}
        </View>
      </View>

      {/* Summary */}
      {data.data && Array.isArray(data.data) && data.data.length > 0 && (
        <View style={styles.summary}>
          <Text style={styles.summaryText}>
            Son 7 günde toplam {data.data.reduce((sum, item) => sum + (item.event_count || 0), 0)} event
          </Text>
        </View>
      )}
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
  header: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    marginBottom: 16,
  },
  titleContainer: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
  },
  title: {
    fontSize: 16,
    fontWeight: 'bold',
    color: '#F8FAFC',
  },
  menuButton: {
    padding: 4,
    borderRadius: 4,
  },
  chartContainer: {
    alignItems: 'center',
    justifyContent: 'center',
    marginBottom: 20,
  },
  legend: {
    marginBottom: 16,
  },
  legendTitle: {
    fontSize: 14,
    fontWeight: '600',
    color: '#9CA3AF',
    marginBottom: 12,
  },
  legendItems: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 16,
  },
  legendItem: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
  },
  legendColor: {
    width: 16,
    height: 16,
    borderRadius: 4,
  },
  legendText: {
    fontSize: 12,
    color: '#9CA3AF',
  },
  summary: {
    alignItems: 'center',
    paddingTop: 16,
    borderTopWidth: 1,
    borderTopColor: '#374151',
  },
  summaryText: {
    fontSize: 14,
    color: '#9CA3AF',
    fontWeight: '500',
  },
  errorText: {
    color: '#EF4444',
    fontSize: 14,
    textAlign: 'center',
  },
});

export default ActivityHeatmap;
