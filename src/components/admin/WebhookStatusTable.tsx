import React from 'react';
import { View, Text, StyleSheet, ScrollView, TouchableOpacity } from 'react-native';
import { MaterialIcons } from '@expo/vector-icons';

interface WebhookData {
  webhooks: Array<{
    id: string;
    name: string;
    service_type: string;
    status: string;
    last_success: string;
    success_rate: number;
    total_requests: number;
    last_request: string;
    avg_response_time: number;
  }>;
  columns: string[];
  total_webhooks: number;
}

interface WebhookStatusTableProps {
  data: WebhookData;
  height: number;
}

const WebhookStatusTable: React.FC<WebhookStatusTableProps> = ({ data, height }) => {
  if (!data || !data.webhooks || !Array.isArray(data.webhooks)) {
    return (
      <View style={[styles.container, { height }]}>
        <Text style={styles.errorText}>Veri yüklenemedi</Text>
      </View>
    );
  }

  const getStatusColor = (status: string) => {
    switch (status) {
      case 'active':
        return '#10B981';
      case 'inactive':
        return '#EF4444';
      case 'error':
        return '#F59E0B';
      default:
        return '#6B7280';
    }
  };

  const getStatusIcon = (status: string) => {
    switch (status) {
      case 'active':
        return 'check-circle';
      case 'inactive':
        return 'cancel';
      case 'error':
        return 'warning';
      default:
        return 'help';
    }
  };

  const getSuccessRateColor = (rate: number) => {
    if (rate >= 95) return '#10B981';
    if (rate >= 80) return '#F59E0B';
    return '#EF4444';
  };

  const formatDateTime = (dateString: string) => {
    if (!dateString) return 'Hiç';
    
    const date = new Date(dateString);
    const now = new Date();
    const diffInHours = (now.getTime() - date.getTime()) / (1000 * 60 * 60);
    
    if (diffInHours < 1) return 'Az önce';
    if (diffInHours < 24) return `${Math.floor(diffInHours)} saat önce`;
    return `${Math.floor(diffInHours / 24)} gün önce`;
  };

  const getServiceIcon = (serviceType: string) => {
    switch (serviceType) {
      case 'discord':
        return 'chat';
      case 'telegram':
        return 'send';
      case 'email':
        return 'email';
      case 'slack':
        return 'forum';
      case 'webhook':
        return 'http';
      default:
        return 'web';
    }
  };

  return (
    <View style={[styles.container, { height }]}>
      <View style={styles.header}>
        <View style={styles.titleContainer}>
          <MaterialIcons name="http" size={18} color="#3B82F6" />
          <Text style={styles.title}>Webhook Durumu</Text>
        </View>
        <View style={styles.headerRight}>
          <Text style={styles.webhookCount}>{data.total_webhooks}</Text>
          <TouchableOpacity style={styles.menuButton} activeOpacity={0.7}>
            <MaterialIcons name="more-vert" size={18} color="#6B7280" />
          </TouchableOpacity>
        </View>
      </View>

      <ScrollView 
        style={styles.tableContainer}
        showsVerticalScrollIndicator={false}
        nestedScrollEnabled={true}
      >
        {/* Table Header */}
        <View style={styles.tableHeader}>
          <View style={[styles.headerCell, { flex: 2 }]}>
            <Text style={styles.headerText}>Webhook</Text>
          </View>
          <View style={[styles.headerCell, { flex: 1 }]}>
            <Text style={styles.headerText}>Durum</Text>
          </View>
          <View style={[styles.headerCell, { flex: 1 }]}>
            <Text style={styles.headerText}>Başarı Oranı</Text>
          </View>
          <View style={[styles.headerCell, { flex: 1 }]}>
            <Text style={styles.headerText}>Son Başarı</Text>
          </View>
        </View>

        {/* Table Rows */}
        {data.webhooks.map((webhook, index) => (
          <TouchableOpacity key={webhook.id || index} style={styles.tableRow}>
            <View style={[styles.cell, { flex: 2 }]}>
              <View style={styles.webhookInfo}>
                <View style={styles.serviceIcon}>
                  <MaterialIcons 
                    name={getServiceIcon(webhook.service_type) as any} 
                    size={16} 
                    color="#6B7280" 
                  />
                </View>
                <View style={styles.webhookDetails}>
                  <Text style={styles.webhookName}>{webhook.name}</Text>
                  <Text style={styles.serviceType}>{webhook.service_type}</Text>
                </View>
              </View>
            </View>
            
            <View style={[styles.cell, { flex: 1 }]}>
              <View style={styles.statusContainer}>
                <MaterialIcons 
                  name={getStatusIcon(webhook.status) as any} 
                  size={16} 
                  color={getStatusColor(webhook.status)} 
                />
                <Text style={[styles.statusText, { color: getStatusColor(webhook.status) }]}>
                  {webhook.status === 'active' ? 'Aktif' : 'Pasif'}
                </Text>
              </View>
            </View>
            
            <View style={[styles.cell, { flex: 1 }]}>
              <Text style={[styles.successRate, { color: getSuccessRateColor(webhook.success_rate) }]}>
                {webhook.success_rate}%
              </Text>
              <Text style={styles.requestCount}>
                {webhook.total_requests} istek
              </Text>
            </View>
            
            <View style={[styles.cell, { flex: 1 }]}>
              <Text style={styles.lastSuccess}>
                {formatDateTime(webhook.last_success)}
              </Text>
              {webhook.avg_response_time && (
                <Text style={styles.responseTime}>
                  {webhook.avg_response_time}ms
                </Text>
              )}
            </View>
          </TouchableOpacity>
        ))}
        
        {data.webhooks.length === 0 && (
          <View style={styles.emptyState}>
            <MaterialIcons name="http" size={48} color="#6B7280" />
            <Text style={styles.emptyStateText}>Henüz webhook bulunmuyor</Text>
          </View>
        )}
      </ScrollView>

      {data.webhooks.length > 0 && (
        <View style={styles.footer}>
          <TouchableOpacity style={styles.viewAllButton}>
            <Text style={styles.viewAllText}>Tümünü Gör</Text>
            <MaterialIcons name="arrow-forward" size={16} color="#3B82F6" />
          </TouchableOpacity>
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
  headerRight: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
  },
  webhookCount: {
    fontSize: 12,
    color: '#6B7280',
    backgroundColor: '#374151',
    paddingHorizontal: 8,
    paddingVertical: 4,
    borderRadius: 12,
  },
  tableContainer: {
    flex: 1,
  },
  tableHeader: {
    flexDirection: 'row',
    paddingVertical: 12,
    borderBottomWidth: 1,
    borderBottomColor: '#374151',
    marginBottom: 8,
  },
  headerCell: {
    paddingHorizontal: 8,
  },
  headerText: {
    fontSize: 12,
    fontWeight: '600',
    color: '#9CA3AF',
    textTransform: 'uppercase',
    letterSpacing: 0.5,
  },
  tableRow: {
    flexDirection: 'row',
    paddingVertical: 12,
    borderBottomWidth: 1,
    borderBottomColor: '#374151',
  },
  cell: {
    paddingHorizontal: 8,
    justifyContent: 'center',
  },
  webhookInfo: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
  },
  serviceIcon: {
    width: 24,
    height: 24,
    borderRadius: 12,
    backgroundColor: '#374151',
    justifyContent: 'center',
    alignItems: 'center',
  },
  webhookDetails: {
    flex: 1,
  },
  webhookName: {
    fontSize: 14,
    fontWeight: '600',
    color: '#F8FAFC',
    marginBottom: 2,
  },
  serviceType: {
    fontSize: 12,
    color: '#6B7280',
    textTransform: 'capitalize',
  },
  statusContainer: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
  },
  statusText: {
    fontSize: 12,
    fontWeight: '500',
    textTransform: 'capitalize',
  },
  successRate: {
    fontSize: 14,
    fontWeight: 'bold',
    marginBottom: 2,
  },
  requestCount: {
    fontSize: 11,
    color: '#6B7280',
  },
  lastSuccess: {
    fontSize: 12,
    color: '#F8FAFC',
    marginBottom: 2,
  },
  responseTime: {
    fontSize: 11,
    color: '#6B7280',
  },
  emptyState: {
    alignItems: 'center',
    justifyContent: 'center',
    paddingVertical: 40,
  },
  emptyStateText: {
    color: '#6B7280',
    fontSize: 14,
    marginTop: 8,
  },
  footer: {
    marginTop: 16,
    paddingTop: 16,
    borderTopWidth: 1,
    borderTopColor: '#374151',
  },
  viewAllButton: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    gap: 8,
    paddingVertical: 8,
  },
  viewAllText: {
    color: '#3B82F6',
    fontSize: 14,
    fontWeight: '500',
  },
  errorText: {
    color: '#EF4444',
    fontSize: 14,
    textAlign: 'center',
  },
});

export default WebhookStatusTable;
