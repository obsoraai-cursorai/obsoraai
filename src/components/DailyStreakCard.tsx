import React from 'react';
import { View, Text, StyleSheet, TouchableOpacity } from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { COLORS } from '../constants/colors';
import { DailyStreakInfo } from '../lib/xpService';

interface DailyStreakCardProps {
  streak: DailyStreakInfo | null;
  hasLoggedInToday: boolean;
  onLoginPress: () => void;
  isLoading?: boolean;
}

export const DailyStreakCard: React.FC<DailyStreakCardProps> = ({
  streak,
  hasLoggedInToday,
  onLoginPress,
  isLoading = false
}) => {
  const currentStreak = streak?.current_streak || 0;
  const longestStreak = streak?.longest_streak || 0;

  return (
    <View style={styles.container}>
      {/* Header */}
      <View style={styles.header}>
        <Ionicons name="flame" size={24} color={COLORS.primary} />
        <Text style={styles.title}>Daily Streak</Text>
      </View>

      {/* Streak Info */}
      <View style={styles.streakInfo}>
        <View style={styles.streakItem}>
          <Text style={styles.streakLabel}>Current</Text>
          <Text style={styles.streakValue}>{currentStreak || 0}</Text>
        </View>
        <View style={styles.streakDivider} />
        <View style={styles.streakItem}>
          <Text style={styles.streakLabel}>Longest</Text>
          <Text style={styles.streakValue}>{longestStreak || 0}</Text>
        </View>
      </View>

      {/* Login Button */}
      <TouchableOpacity
        style={[
          styles.loginButton,
          hasLoggedInToday && styles.loginButtonCompleted,
          isLoading && styles.loginButtonLoading
        ]}
        onPress={onLoginPress}
        disabled={hasLoggedInToday || isLoading}
      >
        {isLoading ? (
          <Text style={styles.loginButtonText}>Loading...</Text>
        ) : hasLoggedInToday ? (
          <>
            <Ionicons name="checkmark-circle" size={20} color={COLORS.success} />
            <Text style={[styles.loginButtonText, styles.loginButtonTextCompleted]}>
              Already Logged In
            </Text>
          </>
        ) : (
          <>
            <Ionicons name="log-in" size={20} color={COLORS.textPrimary} />
            <Text style={styles.loginButtonText}>Login for XP</Text>
          </>
        )}
      </TouchableOpacity>

      {/* Bonus Info */}
      {currentStreak >= 7 && (
        <View style={styles.bonusInfo}>
          <Ionicons name="star" size={16} color={COLORS.warning} />
          <Text style={styles.bonusText}>
            {currentStreak >= 7 ? `+${Math.floor(currentStreak / 7) * 5} XP bonus!` : ''}
          </Text>
        </View>
      )}
    </View>
  );
};

const styles = StyleSheet.create({
  container: {
    backgroundColor: COLORS.surface,
    borderRadius: 12,
    padding: 16,
    marginVertical: 8,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 2 },
    shadowOpacity: 0.1,
    shadowRadius: 4,
    elevation: 3,
  },
  header: {
    flexDirection: 'row',
    alignItems: 'center',
    marginBottom: 16,
  },
  title: {
    fontSize: 18,
    fontWeight: '600',
    color: COLORS.textPrimary,
    marginLeft: 8,
  },
  streakInfo: {
    flexDirection: 'row',
    alignItems: 'center',
    marginBottom: 16,
  },
  streakItem: {
    flex: 1,
    alignItems: 'center',
  },
  streakDivider: {
    width: 1,
    height: 40,
    backgroundColor: COLORS.surfaceVariant,
    marginHorizontal: 16,
  },
  streakLabel: {
    fontSize: 12,
    color: COLORS.textSecondary,
    marginBottom: 4,
  },
  streakValue: {
    fontSize: 24,
    fontWeight: 'bold',
    color: COLORS.primary,
  },
  loginButton: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: COLORS.primary,
    paddingVertical: 12,
    paddingHorizontal: 20,
    borderRadius: 8,
    marginBottom: 12,
  },
  loginButtonCompleted: {
    backgroundColor: COLORS.surfaceVariant,
  },
  loginButtonLoading: {
    backgroundColor: COLORS.surfaceVariant,
  },
  loginButtonText: {
    fontSize: 16,
    fontWeight: '600',
    color: COLORS.textPrimary,
    marginLeft: 8,
  },
  loginButtonTextCompleted: {
    color: COLORS.textSecondary,
  },
  bonusInfo: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    paddingTop: 8,
    borderTopWidth: 1,
    borderTopColor: COLORS.surfaceVariant,
  },
  bonusText: {
    fontSize: 12,
    color: COLORS.warning,
    marginLeft: 4,
    fontWeight: '500',
  },
});
