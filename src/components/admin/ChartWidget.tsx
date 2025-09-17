import React from 'react';
import { View, Text, StyleSheet, Dimensions, TouchableOpacity } from 'react-native';
import { MaterialIcons } from '@expo/vector-icons';
import Svg, { Line, Rect, Text as SvgText, G, Circle } from 'react-native-svg';

interface ChartWidgetProps {
  title: string;
  data: any;
  chartType: 'line' | 'bar' | 'pie' | 'area';
  height: number;
}

const { width } = Dimensions.get('window');

const ChartWidget: React.FC<ChartWidgetProps> = ({ title, data, chartType, height }) => {
  if (!data) {
    return (
      <View style={[styles.container, { height }]}>
        <Text style={styles.errorText}>Veri yüklenemedi</Text>
      </View>
    );
  }

  const renderChart = () => {
    switch (chartType) {
      case 'line':
        return renderLineChart();
      case 'bar':
        return renderBarChart();
      case 'pie':
        return renderPieChart();
      case 'area':
        return renderAreaChart();
      default:
        return renderLineChart();
    }
  };

  const renderLineChart = () => {
      if (!data || !data.daily_growth || !Array.isArray(data.daily_growth) || data.daily_growth.length === 0) {
    return <Text style={styles.noDataText}>Grafik verisi bulunamadı</Text>;
  }

    const chartData = data.daily_growth.slice(-10); // Son 10 gün
    const chartWidth = width * 0.7;
    const chartHeight = height * 0.6;
    const padding = 40;
    const graphWidth = chartWidth - padding * 2;
    const graphHeight = chartHeight - padding * 2;

    // Veri aralıklarını hesapla
    const values = chartData.map((item: any) => item.total_users || 0);
    const maxValue = Math.max(...values);
    const minValue = Math.min(...values);

    // Nokta koordinatlarını hesapla
    const points = chartData.map((item: any, index: number) => {
      const x = padding + (index / (chartData.length - 1)) * graphWidth;
      const y = padding + graphHeight - ((item.total_users - minValue) / (maxValue - minValue)) * graphHeight;
      return { x, y, value: item.total_users };
    });

    return (
      <Svg width={chartWidth} height={chartHeight}>
        {/* Grid lines */}
        {Array.from({ length: 5 }).map((_, i) => {
          const y = padding + (i / 4) * graphHeight;
          return (
            <Line
              key={i}
              x1={padding}
              y1={y}
              x2={padding + graphWidth}
              y2={y}
              stroke="#374151"
              strokeWidth={0.5}
              opacity={0.3}
            />
          );
        })}

        {/* Line chart */}
        {points.map((point, index) => {
          if (index === 0) return null;
          const prevPoint = points[index - 1];
          return (
            <Line
              key={index}
              x1={prevPoint.x}
              y1={prevPoint.y}
              x2={point.x}
              y2={point.y}
              stroke="#3B82F6"
              strokeWidth={2}
            />
          );
        })}

        {/* Data points */}
        {points.map((point, index) => (
          <G key={index}>
            <Circle
              cx={point.x}
              cy={point.y}
              r={4}
              fill="#3B82F6"
            />
            <SvgText
              x={point.x}
              y={point.y - 10}
              fontSize="10"
              fill="#9CA3AF"
              textAnchor="middle"
            >
              {point.value}
            </SvgText>
          </G>
        ))}

        {/* X-axis labels */}
        {chartData.map((item: any, index: number) => {
          const x = padding + (index / (chartData.length - 1)) * graphWidth;
          const date = new Date(item.date);
          const day = date.getDate();
          return (
            <SvgText
              key={index}
              x={x}
              y={chartHeight - 10}
              fontSize="10"
              fill="#9CA3AF"
              textAnchor="middle"
            >
              {day}
            </SvgText>
          );
        })}
      </Svg>
    );
  };

  const renderBarChart = () => {
      if (!data || !data.distribution || !Array.isArray(data.distribution) || data.distribution.length === 0) {
    return <Text style={styles.noDataText}>Grafik verisi bulunamadı</Text>;
  }

    const chartData = data.distribution.slice(0, 6); // İlk 6 seviye
    const chartWidth = width * 0.7;
    const chartHeight = height * 0.6;
    const padding = 40;
    const graphWidth = chartWidth - padding * 2;
    const graphHeight = chartHeight - padding * 2;
    const barWidth = graphWidth / chartData.length * 0.8;
    const barSpacing = graphWidth / chartData.length * 0.2;

    // Veri aralıklarını hesapla
    const values = chartData.map((item: any) => item.user_count || 0);
    const maxValue = Math.max(...values);

    return (
      <Svg width={chartWidth} height={chartHeight}>
        {/* Grid lines */}
        {Array.from({ length: 5 }).map((_, i) => {
          const y = padding + (i / 4) * graphHeight;
          return (
            <Line
              key={i}
              x1={padding}
              y1={y}
              x2={padding + graphWidth}
              y2={y}
              stroke="#374151"
              strokeWidth={0.5}
              opacity={0.3}
            />
          );
        })}

        {/* Bars */}
        {chartData.map((item: any, index: number) => {
          const x = padding + index * (graphWidth / chartData.length) + barSpacing / 2;
          const barHeight = ((item.user_count || 0) / maxValue) * graphHeight;
          const y = padding + graphHeight - barHeight;
          
          return (
            <G key={index}>
              <Rect
                x={x}
                y={y}
                width={barWidth}
                height={barHeight}
                fill="#3B82F6"
                rx={2}
              />
              <SvgText
                x={x + barWidth / 2}
                y={y - 5}
                fontSize="10"
                fill="#9CA3AF"
                textAnchor="middle"
              >
                {item.user_count || 0}
              </SvgText>
              <SvgText
                x={x + barWidth / 2}
                y={chartHeight - 10}
                fontSize="10"
                fill="#9CA3AF"
                textAnchor="middle"
              >
                {item.level || `Seviye ${index + 1}`}
              </SvgText>
            </G>
          );
        })}
      </Svg>
    );
  };

  const renderPieChart = () => {
    return (
      <View style={styles.pieChartPlaceholder}>
        <MaterialIcons name="pie-chart" size={48} color="#6B7280" />
        <Text style={styles.pieChartText}>Pie Chart</Text>
      </View>
    );
  };

  const renderAreaChart = () => {
    return (
      <View style={styles.areaChartPlaceholder}>
        <MaterialIcons name="show-chart" size={48} color="#6B7280" />
        <Text style={styles.areaChartText}>Area Chart</Text>
      </View>
    );
  };

  const getSummaryText = () => {
    if (chartType === 'line' && data.daily_growth) {
      const recent = data.daily_growth.slice(-2);
      if (recent.length >= 2) {
        const growth = recent[1].total_users - recent[0].total_users;
        return `${growth > 0 ? '+' : ''}${growth} kullanıcı`;
      }
    }
    
    if (chartType === 'bar' && data.distribution) {
      const totalUsers = data.distribution.reduce((sum: number, item: any) => sum + (item.user_count || 0), 0);
      return `Toplam ${totalUsers} kullanıcı`;
    }
    
    return '';
  };

  return (
    <View style={[styles.container, { height }]}>
      <View style={styles.header}>
        <View style={styles.titleContainer}>
          <MaterialIcons name="show-chart" size={18} color="#3B82F6" />
          <Text style={styles.title}>{title}</Text>
        </View>
        <TouchableOpacity style={styles.menuButton} activeOpacity={0.7}>
          <MaterialIcons name="more-vert" size={18} color="#6B7280" />
        </TouchableOpacity>
      </View>
      
      <View style={styles.chartContainer}>
        {renderChart()}
      </View>
      
      {getSummaryText() && (
        <View style={styles.summary}>
          <Text style={styles.summaryText}>{getSummaryText()}</Text>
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
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
  },
  summary: {
    alignItems: 'center',
    marginTop: 16,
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
  noDataText: {
    color: '#6B7280',
    fontSize: 14,
    textAlign: 'center',
  },
  pieChartPlaceholder: {
    alignItems: 'center',
    justifyContent: 'center',
    padding: 20,
  },
  pieChartText: {
    color: '#6B7280',
    fontSize: 14,
    marginTop: 8,
  },
  areaChartPlaceholder: {
    alignItems: 'center',
    justifyContent: 'center',
    padding: 20,
  },
  areaChartText: {
    color: '#6B7280',
    fontSize: 14,
    marginTop: 8,
  },
});

export default ChartWidget;
