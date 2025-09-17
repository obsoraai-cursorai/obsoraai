import React from 'react';
import { View, Text, StyleSheet, Dimensions } from 'react-native';
import { COLORS } from '../constants/colors';

interface XPLevelBarProps {
  currentLevel: number;
  totalXP: number;
  nextLevelXP: number;
  levelProgress: number;
  currentLevelTitle: string;
  nextLevelTitle: string;
  showDetails?: boolean;
}

const { width } = Dimensions.get('window');

export const XPLevelBar: React.FC<XPLevelBarProps> = ({
  currentLevel,
  totalXP,
  nextLevelXP,
  levelProgress,
  currentLevelTitle,
  nextLevelTitle,
  showDetails = true
}) => {
  return (
    <View style={styles.container}>
      {/* Level Info */}
      <View style={styles.levelInfo}>
        <View style={styles.levelBadge}>
          <Text style={styles.levelNumber}>{currentLevel}</Text>
        </View>
        <View style={styles.levelTexts}>
          <Text style={styles.currentLevelTitle}>{currentLevelTitle}</Text>
          {showDetails && (
                    <Text style={styles.xpInfo}>
          {(totalXP || 0).toLocaleString()} XP
        </Text>
          )}
        </View>
      </View>

      {/* Progress Bar */}
      <View style={styles.progressContainer}>
        <View style={styles.progressBar}>
          <View 
            style={[
              styles.progressFill, 
              { width: `${Math.min(100, Math.max(0, levelProgress))}%` }
            ]} 
          />
        </View>
        {showDetails && (
          <Text style={styles.progressText}>
            {nextLevelXP > 0 ? `${nextLevelXP.toLocaleString()} XP to next level` : 'Max level reached!'}
          </Text>
        )}
      </View>

      {/* Next Level Preview */}
      {showDetails && nextLevelTitle && (
        <View style={styles.nextLevelContainer}>
          <Text style={styles.nextLevelLabel}>Next:</Text>
          <Text style={styles.nextLevelTitle}>{nextLevelTitle}</Text>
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
  levelInfo: {
    flexDirection: 'row',
    alignItems: 'center',
    marginBottom: 16,
  },
  levelBadge: {
    width: 48,
    height: 48,
    borderRadius: 24,
    backgroundColor: COLORS.primary,
    justifyContent: 'center',
    alignItems: 'center',
    marginRight: 12,
  },
  levelNumber: {
    fontSize: 20,
    fontWeight: 'bold',
    color: COLORS.textPrimary,
  },
  levelTexts: {
    flex: 1,
  },
  currentLevelTitle: {
    fontSize: 18,
    fontWeight: '600',
    color: COLORS.textPrimary,
    marginBottom: 4,
  },
  xpInfo: {
    fontSize: 14,
    color: COLORS.textSecondary,
  },
  progressContainer: {
    marginBottom: 12,
  },
  progressBar: {
    height: 8,
    backgroundColor: COLORS.surfaceVariant,
    borderRadius: 4,
    overflow: 'hidden',
    marginBottom: 8,
  },
  progressFill: {
    height: '100%',
    backgroundColor: COLORS.primary,
    borderRadius: 4,
  },
  progressText: {
    fontSize: 12,
    color: COLORS.textSecondary,
    textAlign: 'center',
  },
  nextLevelContainer: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    paddingTop: 8,
    borderTopWidth: 1,
    borderTopColor: COLORS.surfaceVariant,
  },
  nextLevelLabel: {
    fontSize: 12,
    color: COLORS.textSecondary,
    marginRight: 4,
  },
  nextLevelTitle: {
    fontSize: 12,
    color: COLORS.primary,
    fontWeight: '500',
  },
});
