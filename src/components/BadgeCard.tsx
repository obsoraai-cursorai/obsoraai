import React from 'react';
import { View, Text, StyleSheet } from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { COLORS } from '../constants/colors';
import { Badge } from '../lib/taskService';

interface BadgeCardProps {
  badge: Badge;
  isEarned?: boolean;
  showDetails?: boolean;
}

const getRarityColor = (rarity: Badge['rarity']) => {
  switch (rarity) {
    case 'common':
      return '#6B7280';
    case 'rare':
      return '#3B82F6';
    case 'epic':
      return '#8B5CF6';
    case 'legendary':
      return '#F59E0B';
    default:
      return COLORS.textSecondary;
  }
};

const getRarityLabel = (rarity: Badge['rarity']) => {
  switch (rarity) {
    case 'common':
      return 'Yaygın';
    case 'rare':
      return 'Nadir';
    case 'epic':
      return 'Efsanevi';
    case 'legendary':
      return 'Efsanevi';
    default:
      return 'Bilinmeyen';
  }
};

const getRarityIcon = (rarity: Badge['rarity']) => {
  switch (rarity) {
    case 'common':
      return 'star';
    case 'rare':
      return 'star-half';
    case 'epic':
      return 'star';
    case 'legendary':
      return 'diamond';
    default:
      return 'star';
  }
};

export const BadgeCard: React.FC<BadgeCardProps> = ({
  badge,
  isEarned = false,
  showDetails = true
}) => {
  const rarityColor = getRarityColor(badge.rarity);
  const rarityLabel = getRarityLabel(badge.rarity);
  const rarityIcon = getRarityIcon(badge.rarity);

  return (
    <View style={[
      styles.container,
      isEarned && styles.earnedContainer
    ]}>
      {/* Badge Icon */}
      <View style={[
        styles.iconContainer,
        { backgroundColor: rarityColor + '20' }
      ]}>
        <Text style={styles.badgeIcon}>{badge.icon_url || '🏆'}</Text>
      </View>

      {/* Badge Info */}
      <View style={styles.content}>
        <View style={styles.header}>
          <Text style={[
            styles.name,
            isEarned && styles.earnedName
          ]}>
            {badge.name}
          </Text>
          <View style={styles.rarityContainer}>
            <Ionicons name={rarityIcon} size={12} color={rarityColor} />
            <Text style={[styles.rarityLabel, { color: rarityColor }]}>
              {rarityLabel}
            </Text>
          </View>
        </View>

        {showDetails && (
          <>
                    {badge.description && typeof badge.description === 'string' && badge.description.trim() !== '' && (
          <Text style={[
            styles.description,
            isEarned && styles.earnedDescription
          ]}>
            {badge.description}
          </Text>
        )}

            {/* XP Bonus */}
            {badge.xp_bonus > 0 && (
              <View style={styles.xpBonusContainer}>
                <Ionicons name="star" size={14} color={COLORS.warning} />
                <Text style={styles.xpBonusText}>
                  +{badge.xp_bonus} XP Bonus
                </Text>
              </View>
            )}
          </>
        )}
      </View>

      {/* Earned Status */}
      {isEarned && (
        <View style={styles.earnedStatus}>
          <Ionicons name="checkmark-circle" size={20} color={COLORS.success} />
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
    marginVertical: 6,
    flexDirection: 'row',
    alignItems: 'center',
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 1 },
    shadowOpacity: 0.05,
    shadowRadius: 2,
    elevation: 1,
  },
  earnedContainer: {
    backgroundColor: COLORS.surfaceVariant,
    borderWidth: 2,
    borderColor: COLORS.success,
  },
  iconContainer: {
    width: 48,
    height: 48,
    borderRadius: 24,
    justifyContent: 'center',
    alignItems: 'center',
    marginRight: 16,
  },
  badgeIcon: {
    fontSize: 24,
  },
  content: {
    flex: 1,
  },
  header: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    marginBottom: 8,
  },
  name: {
    fontSize: 16,
    fontWeight: '600',
    color: COLORS.textPrimary,
    flex: 1,
    marginRight: 8,
  },
  earnedName: {
    color: COLORS.success,
  },
  rarityContainer: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: COLORS.surfaceVariant,
    paddingHorizontal: 6,
    paddingVertical: 2,
    borderRadius: 8,
  },
  rarityLabel: {
    fontSize: 10,
    fontWeight: '600',
    marginLeft: 2,
  },
  description: {
    fontSize: 14,
    color: COLORS.textSecondary,
    lineHeight: 20,
    marginBottom: 8,
  },
  earnedDescription: {
    color: COLORS.textTertiary,
  },
  xpBonusContainer: {
    flexDirection: 'row',
    alignItems: 'center',
  },
  xpBonusText: {
    fontSize: 12,
    color: COLORS.warning,
    fontWeight: '500',
    marginLeft: 4,
  },
  earnedStatus: {
    marginLeft: 8,
  },
});
