import React from 'react';
import { View, Text, StyleSheet, FlatList, RefreshControl } from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { COLORS } from '../constants/colors';
import { XPEvent } from '../lib/xpService';

interface XPHistoryListProps {
  events: XPEvent[];
  isLoading?: boolean;
  onRefresh?: () => void;
}

const getSourceIcon = (source: XPEvent['source']) => {
  switch (source) {
    case 'login':
      return 'log-in';
    case 'task':
      return 'checkmark-circle';
    case 'admin':
      return 'shield-checkmark';
    case 'video_analysis':
      return 'videocam';
    case 'daily_streak':
      return 'flame';
    default:
      return 'star';
  }
};

const getSourceColor = (source: XPEvent['source']) => {
  switch (source) {
    case 'login':
      return COLORS.primary;
    case 'task':
      return COLORS.success;
    case 'admin':
      return COLORS.warning;
    case 'video_analysis':
      return COLORS.info;
    case 'daily_streak':
      return COLORS.error;
    default:
      return COLORS.textSecondary;
  }
};

const getSourceLabel = (source: XPEvent['source']) => {
  switch (source) {
    case 'login':
      return 'Daily Login';
    case 'task':
      return 'Task Completed';
    case 'admin':
      return 'Admin Bonus';
    case 'video_analysis':
      return 'Video Analysis';
    case 'daily_streak':
      return 'Streak Bonus';
    default:
      return 'Unknown';
  }
};

const formatDate = (dateString: string) => {
  const date = new Date(dateString);
  const now = new Date();
  const diffInHours = Math.floor((now.getTime() - date.getTime()) / (1000 * 60 * 60));
  
  if (diffInHours < 1) {
    return 'Just now';
  } else if (diffInHours < 24) {
    return `${diffInHours}h ago`;
  } else if (diffInHours < 48) {
    return 'Yesterday';
  } else {
    return date.toLocaleDateString();
  }
};

const XPHistoryItem: React.FC<{ event: XPEvent }> = ({ event }) => {
  return (
    <View style={styles.historyItem}>
      {/* Icon */}
      <View style={[styles.iconContainer, { backgroundColor: getSourceColor(event.source) + '20' }]}>
        <Ionicons 
          name={getSourceIcon(event.source)} 
          size={20} 
          color={getSourceColor(event.source)} 
        />
      </View>

      {/* Content */}
      <View style={styles.content}>
        <View style={styles.headerRow}>
          <Text style={styles.sourceLabel}>{getSourceLabel(event.source) || 'Unknown'}</Text>
          <Text style={styles.xpAmount}>+{event.amount || 0} XP</Text>
        </View>
        {event.description && typeof event.description === 'string' && event.description.trim() !== '' && (
          <Text style={styles.description} numberOfLines={2}>
            {event.description}
          </Text>
        )}
        <Text style={styles.timestamp}>{formatDate(event.created_at)}</Text>
      </View>
    </View>
  );
};

export const XPHistoryList: React.FC<XPHistoryListProps> = ({
  events,
  isLoading = false,
  onRefresh
}) => {
  if (events.length === 0) {
    return (
      <View style={styles.emptyContainer}>
        <Ionicons name="star-outline" size={48} color={COLORS.textSecondary} />
        <Text style={styles.emptyTitle}>No XP History Yet</Text>
        <Text style={styles.emptySubtitle}>
          Start earning XP by logging in daily and completing tasks!
        </Text>
      </View>
    );
  }

  return (
    <FlatList
      data={events}
      keyExtractor={(item) => item.id}
      renderItem={({ item }) => <XPHistoryItem event={item} />}
      refreshControl={
        <RefreshControl
          refreshing={isLoading}
          onRefresh={onRefresh}
          colors={[COLORS.primary]}
          tintColor={COLORS.primary}
        />
      }
      showsVerticalScrollIndicator={false}
      contentContainerStyle={styles.listContainer}
    />
  );
};

const styles = StyleSheet.create({
  listContainer: {
    paddingHorizontal: 16,
  },
  historyItem: {
    flexDirection: 'row',
    alignItems: 'flex-start',
    backgroundColor: COLORS.surface,
    borderRadius: 12,
    padding: 16,
    marginVertical: 6,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 1 },
    shadowOpacity: 0.05,
    shadowRadius: 2,
    elevation: 1,
  },
  iconContainer: {
    width: 40,
    height: 40,
    borderRadius: 20,
    justifyContent: 'center',
    alignItems: 'center',
    marginRight: 12,
  },
  content: {
    flex: 1,
  },
  headerRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    marginBottom: 4,
  },
  sourceLabel: {
    fontSize: 16,
    fontWeight: '600',
    color: COLORS.textPrimary,
  },
  xpAmount: {
    fontSize: 16,
    fontWeight: 'bold',
    color: COLORS.success,
  },
  description: {
    fontSize: 14,
    color: COLORS.textSecondary,
    marginBottom: 8,
    lineHeight: 20,
  },
  timestamp: {
    fontSize: 12,
    color: COLORS.textTertiary,
  },
  emptyContainer: {
    alignItems: 'center',
    justifyContent: 'center',
    paddingVertical: 48,
    paddingHorizontal: 32,
  },
  emptyTitle: {
    fontSize: 18,
    fontWeight: '600',
    color: COLORS.textPrimary,
    marginTop: 16,
    marginBottom: 8,
  },
  emptySubtitle: {
    fontSize: 14,
    color: COLORS.textSecondary,
    textAlign: 'center',
    lineHeight: 20,
  },
});
