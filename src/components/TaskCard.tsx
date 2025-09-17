import React from 'react';
import { View, Text, StyleSheet, TouchableOpacity } from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { COLORS } from '../constants/colors';
import { Task } from '../lib/taskService';

interface TaskCardProps {
  task: Task;
  isCompleted: boolean;
  onPress: () => void;
  progress?: number;
  maxProgress?: number;
}

const getTaskTypeIcon = (type: Task['type']) => {
  switch (type) {
    case 'daily':
      return 'calendar';
    case 'weekly':
      return 'calendar-outline';
    case 'monthly':
      return 'calendar-number';
    case 'once':
      return 'checkmark-circle';
    case 'repeatable':
      return 'refresh';
    default:
      return 'star';
  }
};

const getTaskTypeColor = (type: Task['type']) => {
  switch (type) {
    case 'daily':
      return COLORS.success;
    case 'weekly':
      return COLORS.warning;
    case 'monthly':
      return COLORS.error;
    case 'once':
      return COLORS.primary;
    case 'repeatable':
      return COLORS.info;
    default:
      return COLORS.textSecondary;
  }
};

const getTaskTypeLabel = (type: Task['type']) => {
  switch (type) {
    case 'daily':
      return 'Günlük';
    case 'weekly':
      return 'Haftalık';
    case 'monthly':
      return 'Aylık';
    case 'once':
      return 'Tek Sefer';
    case 'repeatable':
      return 'Tekrarlanabilir';
    default:
      return 'Görev';
  }
};

export const TaskCard: React.FC<TaskCardProps> = ({
  task,
  isCompleted,
  onPress,
  progress = 0,
  maxProgress = 1
}) => {
  const progressPercentage = Math.min(100, (progress / maxProgress) * 100);
  const showProgress = progress > 0 && maxProgress > 1;

  return (
    <TouchableOpacity
      style={[
        styles.container,
        isCompleted && styles.completedContainer
      ]}
      onPress={onPress}
      disabled={isCompleted}
    >
      {/* Header */}
      <View style={styles.header}>
        <View style={styles.typeContainer}>
          <Ionicons 
            name={getTaskTypeIcon(task.type)} 
            size={16} 
            color={getTaskTypeColor(task.type)} 
          />
          <Text style={[styles.typeLabel, { color: getTaskTypeColor(task.type) }]}>
            {getTaskTypeLabel(task.type)}
          </Text>
        </View>
        <View style={styles.xpContainer}>
          <Ionicons name="star" size={16} color={COLORS.warning} />
          <Text style={styles.xpText}>{task.xp_reward || 0}</Text>
        </View>
      </View>

      {/* Content */}
      <View style={styles.content}>
        <Text style={[
          styles.title,
          isCompleted && styles.completedTitle
        ]}>
          {task.title}
        </Text>
        {task.description && typeof task.description === 'string' && task.description.trim() !== '' && (
          <Text style={[
            styles.description,
            isCompleted && styles.completedDescription
          ]}>
            {task.description}
          </Text>
        )}
      </View>

      {/* Progress Bar */}
      {showProgress && (
        <View style={styles.progressContainer}>
          <View style={styles.progressBar}>
            <View 
              style={[
                styles.progressFill, 
                { width: `${progressPercentage}%` }
              ]} 
            />
          </View>
          <Text style={styles.progressText}>
            {progress} / {maxProgress}
          </Text>
        </View>
      )}

      {/* Status */}
      <View style={styles.statusContainer}>
        {isCompleted ? (
          <View style={styles.completedStatus}>
            <Ionicons name="checkmark-circle" size={20} color={COLORS.success} />
            <Text style={styles.completedText}>Tamamlandı</Text>
          </View>
        ) : (
          <View style={styles.pendingStatus}>
            <Ionicons name="time" size={16} color={COLORS.textSecondary} />
            <Text style={styles.pendingText}>Bekliyor</Text>
          </View>
        )}
      </View>
    </TouchableOpacity>
  );
};

const styles = StyleSheet.create({
  container: {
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
  completedContainer: {
    backgroundColor: COLORS.surfaceVariant,
    opacity: 0.8,
  },
  header: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    marginBottom: 12,
  },
  typeContainer: {
    flexDirection: 'row',
    alignItems: 'center',
  },
  typeLabel: {
    fontSize: 12,
    fontWeight: '600',
    marginLeft: 4,
  },
  xpContainer: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: COLORS.surfaceVariant,
    paddingHorizontal: 8,
    paddingVertical: 4,
    borderRadius: 12,
  },
  xpText: {
    fontSize: 12,
    fontWeight: '600',
    color: COLORS.textPrimary,
    marginLeft: 4,
  },
  content: {
    marginBottom: 12,
  },
  title: {
    fontSize: 16,
    fontWeight: '600',
    color: COLORS.textPrimary,
    marginBottom: 4,
  },
  completedTitle: {
    color: COLORS.textSecondary,
  },
  description: {
    fontSize: 14,
    color: COLORS.textSecondary,
    lineHeight: 20,
  },
  completedDescription: {
    color: COLORS.textTertiary,
  },
  progressContainer: {
    marginBottom: 12,
  },
  progressBar: {
    height: 6,
    backgroundColor: COLORS.surfaceVariant,
    borderRadius: 3,
    overflow: 'hidden',
    marginBottom: 6,
  },
  progressFill: {
    height: '100%',
    backgroundColor: COLORS.primary,
    borderRadius: 3,
  },
  progressText: {
    fontSize: 12,
    color: COLORS.textSecondary,
    textAlign: 'center',
  },
  statusContainer: {
    alignItems: 'flex-end',
  },
  completedStatus: {
    flexDirection: 'row',
    alignItems: 'center',
  },
  completedText: {
    fontSize: 12,
    color: COLORS.success,
    fontWeight: '500',
    marginLeft: 4,
  },
  pendingStatus: {
    flexDirection: 'row',
    alignItems: 'center',
  },
  pendingText: {
    fontSize: 12,
    color: COLORS.textSecondary,
    marginLeft: 4,
  },
});
