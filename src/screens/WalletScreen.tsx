import React from 'react';
import {
  View,
  Text,
  StyleSheet,
  ScrollView,
  TouchableOpacity,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { Ionicons } from '@expo/vector-icons';
import { COLORS, FONTS, SPACING, BORDER_RADIUS } from '../constants/theme';
import Button from '../components/Button';
import Card from '../components/Card';

const WalletScreen: React.FC = () => {
  const handleViewMore = () => {
    // TODO: Navigate to full transaction history
    console.log('View More pressed');
  };

  const transactions = [
    {
      id: 1,
      amount: -57.00,
      type: 'debit',
      description: 'Video processing fee',
      time: 'Today, 8:41 AM',
    },
    {
      id: 2,
      amount: 1250.00,
      type: 'credit',
      description: 'Data labeling reward',
      time: 'Yesterday, 7:22 PM',
    },
    {
      id: 3,
      amount: -8.99,
      type: 'debit',
      description: 'Storage fee',
      time: 'Apr 20, 1:45 PM',
    },
  ];

  return (
    <SafeAreaView style={styles.container}>
      <ScrollView style={styles.scrollView} showsVerticalScrollIndicator={false}>
        {/* Header */}
        <View style={styles.header}>
          <Text style={styles.headerTitle}>Wallet</Text>
          <View style={styles.headerRight}>
            <Text style={styles.timeText}>9:41</Text>
            <View style={styles.statusIcons}>
              <Ionicons name="cellular" size={16} color={COLORS.textPrimary} />
              <Ionicons name="wifi" size={16} color={COLORS.textPrimary} />
              <Ionicons name="battery-full" size={16} color={COLORS.textPrimary} />
            </View>
          </View>
        </View>

        {/* Wallet Balance Card */}
        <Card style={styles.balanceCard} variant="elevated">
          <View style={styles.balanceHeader}>
            <View style={styles.connectionStatus}>
              <Ionicons name="checkmark-circle" size={20} color={COLORS.success} />
              <Text style={styles.connectionText}>Wallet Connected</Text>
            </View>
          </View>
          <View style={styles.balanceAmount}>
            <Text style={styles.amountText}>32,175.25</Text>
            <Text style={styles.currencyText}>REC</Text>
          </View>
        </Card>

        {/* Transaction History */}
        <View style={styles.transactionSection}>
          <Text style={styles.sectionTitle}>Transaction History</Text>
          
          {transactions.map((transaction) => (
            <Card key={transaction.id} style={styles.transactionCard}>
              <View style={styles.transactionContent}>
                <View style={styles.transactionInfo}>
                  <Text style={styles.transactionDescription}>
                    {transaction.description}
                  </Text>
                  <Text style={styles.transactionTime}>{transaction.time}</Text>
                </View>
                <Text
                  style={[
                    styles.transactionAmount,
                    transaction.type === 'credit'
                      ? styles.creditAmount
                      : styles.debitAmount,
                  ]}
                >
                  {transaction.type === 'credit' ? '+' : ''}
                  {transaction.amount.toFixed(2)}
                </Text>
              </View>
            </Card>
          ))}

          <Button
            title="View More"
            onPress={handleViewMore}
            variant="outline"
            size="medium"
            style={styles.viewMoreButton}
          />
        </View>

        {/* Bottom Spacing */}
        <View style={styles.bottomSpacing} />
      </ScrollView>
    </SafeAreaView>
  );
};

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: COLORS.background,
  },
  scrollView: {
    flex: 1,
  },
  header: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    paddingHorizontal: SPACING.lg,
    paddingTop: SPACING.md,
    paddingBottom: SPACING.lg,
  },
  headerTitle: {
    fontSize: FONTS.xl,
    fontWeight: FONTS.bold,
    color: COLORS.textPrimary,
  },
  headerRight: {
    alignItems: 'flex-end',
  },
  timeText: {
    fontSize: FONTS.sm,
    color: COLORS.textPrimary,
    marginBottom: SPACING.xs,
  },
  statusIcons: {
    flexDirection: 'row',
    gap: SPACING.xs,
  },
  balanceCard: {
    marginHorizontal: SPACING.lg,
    marginBottom: SPACING.xl,
    padding: SPACING.lg,
  },
  balanceHeader: {
    marginBottom: SPACING.md,
  },
  connectionStatus: {
    flexDirection: 'row',
    alignItems: 'center',
  },
  connectionText: {
    fontSize: FONTS.sm,
    fontWeight: FONTS.medium,
    color: COLORS.textPrimary,
    marginLeft: SPACING.sm,
  },
  balanceAmount: {
    flexDirection: 'row',
    alignItems: 'baseline',
  },
  amountText: {
    fontSize: FONTS['4xl'],
    fontWeight: FONTS.bold,
    color: COLORS.textPrimary,
    marginRight: SPACING.sm,
  },
  currencyText: {
    fontSize: FONTS.lg,
    fontWeight: FONTS.semibold,
    color: COLORS.textPrimary,
  },
  transactionSection: {
    paddingHorizontal: SPACING.lg,
  },
  sectionTitle: {
    fontSize: FONTS.lg,
    fontWeight: FONTS.semibold,
    color: COLORS.textPrimary,
    marginBottom: SPACING.md,
  },
  transactionCard: {
    marginBottom: SPACING.md,
  },
  transactionContent: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
  },
  transactionInfo: {
    flex: 1,
  },
  transactionDescription: {
    fontSize: FONTS.base,
    fontWeight: FONTS.medium,
    color: COLORS.textPrimary,
    marginBottom: SPACING.xs,
  },
  transactionTime: {
    fontSize: FONTS.sm,
    color: COLORS.textSecondary,
  },
  transactionAmount: {
    fontSize: FONTS.lg,
    fontWeight: FONTS.bold,
  },
  creditAmount: {
    color: COLORS.success,
  },
  debitAmount: {
    color: COLORS.error,
  },
  viewMoreButton: {
    marginTop: SPACING.md,
  },
  bottomSpacing: {
    height: SPACING.xl,
  },
});

export default WalletScreen;
