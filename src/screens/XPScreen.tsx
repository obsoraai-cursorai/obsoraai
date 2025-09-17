import React, { useEffect } from 'react';
import { View, Text, StyleSheet, ScrollView, RefreshControl, Alert } from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { COLORS } from '../constants/colors';
import { useXP } from '../contexts/XPContext';
import { XPLevelBar } from '../components/XPLevelBar';
import { DailyStreakCard } from '../components/DailyStreakCard';
import { XPHistoryList } from '../components/XPHistoryList';

export const XPScreen: React.FC = () => {
  const {
    userLevelData,
    dailyStreak,
    hasLoggedInToday,
    isLoading,
    error,
    refreshUserData,
    awardDailyLoginXP,
    currentLevel,
    totalXP,
    nextLevelXP,
    levelProgress,
    currentLevelTitle,
    nextLevelTitle,
  } = useXP();

  // Screen focus'ta verileri yenile
  useEffect(() => {
    refreshUserData();
  }, []);

  const handleDailyLogin = async () => {
    try {
      await awardDailyLoginXP();
      Alert.alert(
        'Daily Login XP Awarded!',
        'You earned XP for logging in today. Keep up the streak!',
        [{ text: 'OK' }]
      );
    } catch (err) {
      Alert.alert(
        'Error',
        'Failed to award daily login XP. Please try again.',
        [{ text: 'OK' }]
      );
    }
  };

  const handleRefresh = () => {
    refreshUserData();
  };

  if (error) {
    return (
      <View style={styles.errorContainer}>
        <Ionicons name="alert-circle" size={64} color={COLORS.error} />
        <Text style={styles.errorTitle}>Something went wrong</Text>
        <Text style={styles.errorMessage}>{error}</Text>
        <Text style={styles.retryText} onPress={handleRefresh}>
          Tap to retry
        </Text>
      </View>
    );
  }

  return (
    <ScrollView
      style={styles.container}
      refreshControl={
        <RefreshControl
          refreshing={isLoading}
          onRefresh={handleRefresh}
          colors={[COLORS.primary]}
          tintColor={COLORS.primary}
        />
      }
      showsVerticalScrollIndicator={false}
    >
      {/* Header */}
      <View style={styles.header}>
        <View style={styles.headerContent}>
          <Ionicons name="trophy" size={32} color={COLORS.primary} />
          <Text style={styles.headerTitle}>XP & Progress</Text>
        </View>
        <Text style={styles.headerSubtitle}>
          Level up and earn rewards
        </Text>
      </View>

      {/* Level Bar */}
      <XPLevelBar
        currentLevel={currentLevel}
        totalXP={totalXP}
        nextLevelXP={nextLevelXP}
        levelProgress={levelProgress}
        currentLevelTitle={currentLevelTitle}
        nextLevelTitle={nextLevelTitle}
      />

      {/* Daily Streak Card */}
      <DailyStreakCard
        streak={dailyStreak}
        hasLoggedInToday={hasLoggedInToday}
        onLoginPress={handleDailyLogin}
        isLoading={isLoading}
      />

      {/* Stats Grid */}
      <View style={styles.statsGrid}>
        <View style={styles.statCard}>
          <Ionicons name="trending-up" size={24} color={COLORS.success} />
          <Text style={styles.statValue}>{totalXP.toLocaleString()}</Text>
          <Text style={styles.statLabel}>Total XP</Text>
        </View>
        <View style={styles.statCard}>
          <Ionicons name="star" size={24} color={COLORS.warning} />
          <Text style={styles.statValue}>{currentLevel}</Text>
          <Text style={styles.statLabel}>Current Level</Text>
        </View>
        <View style={styles.statCard}>
          <Ionicons name="flame" size={24} color={COLORS.error} />
          <Text style={styles.statValue}>{dailyStreak?.current_streak || 0}</Text>
          <Text style={styles.statLabel}>Day Streak</Text>
        </View>
        <View style={styles.statCard}>
          <Ionicons name="calendar" size={24} color={COLORS.info} />
          <Text style={styles.statValue}>
            {dailyStreak?.longest_streak || 0}
          </Text>
          <Text style={styles.statLabel}>Best Streak</Text>
        </View>
      </View>

      {/* XP History Section */}
      <View style={styles.historySection}>
        <View style={styles.sectionHeader}>
          <Ionicons name="time" size={20} color={COLORS.textPrimary} />
          <Text style={styles.sectionTitle}>Recent XP Activity</Text>
        </View>
        <XPHistoryList
          events={userLevelData?.recent_xp_events || []}
          isLoading={isLoading}
          onRefresh={handleRefresh}
        />
      </View>

      {/* Bottom Spacing */}
      <View style={styles.bottomSpacing} />
    </ScrollView>
  );
};

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: COLORS.background,
  },
  header: {
    backgroundColor: COLORS.surface,
    paddingHorizontal: 20,
    paddingTop: 20,
    paddingBottom: 24,
    marginBottom: 8,
  },
  headerContent: {
    flexDirection: 'row',
    alignItems: 'center',
    marginBottom: 8,
  },
  headerTitle: {
    fontSize: 24,
    fontWeight: 'bold',
    color: COLORS.textPrimary,
    marginLeft: 12,
  },
  headerSubtitle: {
    fontSize: 16,
    color: COLORS.textSecondary,
    marginLeft: 44,
  },
  statsGrid: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    paddingHorizontal: 16,
    marginBottom: 16,
  },
  statCard: {
    width: '48%',
    backgroundColor: COLORS.surface,
    borderRadius: 12,
    padding: 16,
    marginHorizontal: '1%',
    marginBottom: 8,
    alignItems: 'center',
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 1 },
    shadowOpacity: 0.05,
    shadowRadius: 2,
    elevation: 1,
  },
  statValue: {
    fontSize: 24,
    fontWeight: 'bold',
    color: COLORS.textPrimary,
    marginTop: 8,
    marginBottom: 4,
  },
  statLabel: {
    fontSize: 12,
    color: COLORS.textSecondary,
    textAlign: 'center',
  },
  historySection: {
    marginBottom: 16,
  },
  sectionHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: 20,
    marginBottom: 16,
  },
  sectionTitle: {
    fontSize: 18,
    fontWeight: '600',
    color: COLORS.textPrimary,
    marginLeft: 8,
  },
  bottomSpacing: {
    height: 100,
  },
  errorContainer: {
    flex: 1,
    justifyContent: 'center',
    alignItems: 'center',
    paddingHorizontal: 32,
  },
  errorTitle: {
    fontSize: 20,
    fontWeight: '600',
    color: COLORS.textPrimary,
    marginTop: 16,
    marginBottom: 8,
  },
  errorMessage: {
    fontSize: 16,
    color: COLORS.textSecondary,
    textAlign: 'center',
    marginBottom: 16,
    lineHeight: 24,
  },
  retryText: {
    fontSize: 16,
    color: COLORS.primary,
    fontWeight: '600',
    textDecorationLine: 'underline',
  },
});
