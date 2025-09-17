import React from 'react';
import { View, Text, StyleSheet, ScrollView, TouchableOpacity } from 'react-native';
import { MaterialIcons } from '@expo/vector-icons';

interface EventData {
  events: Array<{
    id: string;
    event_type: string;
    event_category: string;
    user_id: string;
    username: string;
    metadata: any;
    severity: string;
    source: string;
    created_at: string;
    time_ago: number;
  }>;
  total_count: number;
  limit: number;
}

interface EventListWidgetProps {
  data: EventData;
  height: number;
}

const EventListWidget: React.FC<EventListWidgetProps> = ({ data, height }) => {
  if (!data || !data.events) {
    return (
      <View style={[styles.container, { height }]}>
        <Text style={styles.errorText}>Veri yüklenemedi</Text>
      </View>
    );
  }

  const getEventIcon = (eventType: string) => {
    switch (eventType) {
      case 'user_action':
        return 'person';
      case 'achievement':
        return 'emoji-events';
      case 'error':
        return 'error';
      case 'login':
        return 'login';
      case 'logout':
        return 'logout';
      case 'task_completed':
        return 'check-circle';
      case 'badge_earned':
        return 'military-tech';
      default:
        return 'info';
    }
  };

  const getEventColor = (severity: string) => {
    switch (severity) {
      case 'error':
        return '#EF4444';
      case 'warning':
        return '#F59E0B';
      case 'info':
        return '#3B82F6';
      case 'success':
        return '#10B981';
      default:
        return '#6B7280';
    }
  };

  const getEventTypeText = (eventType: string) => {
    switch (eventType) {
      case 'user_action':
        return 'Kullanıcı Eylemi';
      case 'achievement':
        return 'Başarım';
      case 'error':
        return 'Hata';
      case 'login':
        return 'Giriş';
      case 'logout':
        return 'Çıkış';
      case 'task_completed':
        return 'Görev Tamamlandı';
      case 'badge_earned':
        return 'Rozet Kazanıldı';
      default:
        return eventType;
    }
  };

  const formatTimeAgo = (timeAgo: number) => {
    if (timeAgo < 1) return 'Az önce';
    if (timeAgo < 60) return `${Math.floor(timeAgo)} dk önce`;
    if (timeAgo < 1440) return `${Math.floor(timeAgo / 60)} saat önce`;
    return `${Math.floor(timeAgo / 1440)} gün önce`;
  };

  const getEventDescription = (event: any) => {
    switch (event.event_type) {
      case 'user_action':
        return event.metadata?.action || 'Kullanıcı eylemi gerçekleşti';
      case 'achievement':
        return event.metadata?.achievement_name || 'Başarım kazanıldı';
      case 'error':
        return event.metadata?.error_message || 'Bir hata oluştu';
      case 'login':
        return `${event.username || 'Kullanıcı'} giriş yaptı`;
      case 'logout':
        return `${event.username || 'Kullanıcı'} çıkış yaptı`;
      case 'task_completed':
        return event.metadata?.task_name || 'Görev tamamlandı';
      case 'badge_earned':
        return event.metadata?.badge_name || 'Rozet kazanıldı';
      default:
        return 'Event gerçekleşti';
    }
  };

  return (
    <View style={[styles.container, { height }]}>
      <View style={styles.header}>
        <View style={styles.titleContainer}>
          <MaterialIcons name="event" size={18} color="#3B82F6" />
          <Text style={styles.title}>Son Event'ler</Text>
        </View>
        <View style={styles.headerRight}>
          <Text style={styles.eventCount}>{data.total_count}</Text>
          <TouchableOpacity style={styles.menuButton} activeOpacity={0.7}>
            <MaterialIcons name="more-vert" size={18} color="#6B7280" />
          </TouchableOpacity>
        </View>
      </View>

      <ScrollView 
        style={styles.eventList}
        showsVerticalScrollIndicator={false}
        nestedScrollEnabled={true}
      >
        {data.events.map((event, index) => (
          <TouchableOpacity key={event.id || index} style={styles.eventItem}>
            <View style={styles.eventIcon}>
              <MaterialIcons 
                name={getEventIcon(event.event_type) as any} 
                size={20} 
                color={getEventColor(event.severity)} 
              />
            </View>
            
            <View style={styles.eventContent}>
              <View style={styles.eventHeader}>
                <Text style={styles.eventType}>
                  {getEventTypeText(event.event_type)}
                </Text>
                <Text style={styles.eventTime}>
                  {formatTimeAgo(event.time_ago)}
                </Text>
              </View>
              
              <Text style={styles.eventDescription}>
                {getEventDescription(event)}
              </Text>
              
              <View style={styles.eventMeta}>
                {event.username && (
                  <View style={styles.metaItem}>
                    <MaterialIcons name="person" size={14} color="#6B7280" />
                    <Text style={styles.metaText}>{event.username}</Text>
                  </View>
                )}
                
                {event.source && (
                  <View style={styles.metaItem}>
                    <MaterialIcons name="source" size={14} color="#6B7280" />
                    <Text style={styles.metaText}>{event.source}</Text>
                  </View>
                )}
              </View>
            </View>
          </TouchableOpacity>
        ))}
        
        {data.events.length === 0 && (
          <View style={styles.emptyState}>
            <MaterialIcons name="event-busy" size={48} color="#6B7280" />
            <Text style={styles.emptyStateText}>Henüz event bulunmuyor</Text>
          </View>
        )}
      </ScrollView>

      {data.events.length > 0 && (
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
  eventCount: {
    fontSize: 12,
    color: '#6B7280',
    backgroundColor: '#374151',
    paddingHorizontal: 8,
    paddingVertical: 4,
    borderRadius: 12,
  },
  eventList: {
    flex: 1,
  },
  eventItem: {
    flexDirection: 'row',
    paddingVertical: 12,
    borderBottomWidth: 1,
    borderBottomColor: '#374151',
  },
  eventIcon: {
    width: 32,
    height: 32,
    borderRadius: 16,
    backgroundColor: '#374151',
    justifyContent: 'center',
    alignItems: 'center',
    marginRight: 12,
  },
  eventContent: {
    flex: 1,
  },
  eventHeader: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    marginBottom: 4,
  },
  eventType: {
    fontSize: 14,
    fontWeight: '600',
    color: '#F8FAFC',
  },
  eventTime: {
    fontSize: 12,
    color: '#6B7280',
  },
  eventDescription: {
    fontSize: 13,
    color: '#9CA3AF',
    marginBottom: 8,
    lineHeight: 18,
  },
  eventMeta: {
    flexDirection: 'row',
    gap: 16,
  },
  metaItem: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 4,
  },
  metaText: {
    fontSize: 12,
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

export default EventListWidget;
