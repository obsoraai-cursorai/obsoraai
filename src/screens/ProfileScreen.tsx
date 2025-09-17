import React, { useState } from 'react';
import {
  View,
  Text,
  StyleSheet,
  ScrollView,
  TouchableOpacity,
  Switch,
  Alert,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { Ionicons } from '@expo/vector-icons';
import { useNavigation } from '@react-navigation/native';
import { COLORS, FONTS, SPACING, BORDER_RADIUS } from '../constants/theme';
import Card from '../components/Card';
import Button from '../components/Button';
import { useAuth } from '../hooks/useAuth';

const ProfileScreen: React.FC = () => {
  const [aiAssistantEnabled, setAiAssistantEnabled] = useState(true);
  const { user, signOut } = useAuth();
  const navigation = useNavigation();

  const handleBack = () => {
    // TODO: Navigate back
    console.log('Back pressed');
  };

  const handleLanguageChange = () => {
    // TODO: Navigate to language selection
    console.log('Language pressed');
  };

  const handleAdminDashboard = () => {
    // Navigate to admin dashboard
    console.log('Admin Dashboard pressed');
    (navigation as any).navigate('AdminDashboard');
  };

  const toggleAiAssistant = (value: boolean) => {
    setAiAssistantEnabled(value);
  };

  const handleLogout = async () => {
    Alert.alert(
      'Logout',
      'Are you sure you want to logout?',
      [
        {
          text: 'Cancel',
          style: 'cancel',
        },
        {
          text: 'Logout',
          style: 'destructive',
          onPress: async () => {
            try {
              const { error } = await signOut();
              if (error) {
                Alert.alert('Error', error.message);
              }
            } catch (error) {
              Alert.alert('Error', 'Failed to logout');
            }
          },
        },
      ]
    );
  };

  return (
    <SafeAreaView style={styles.container}>
      <ScrollView style={styles.scrollView} showsVerticalScrollIndicator={false}>
        {/* Header */}
        <View style={styles.header}>
          <TouchableOpacity onPress={handleBack} style={styles.backButton}>
            <Ionicons name="chevron-back" size={24} color={COLORS.textPrimary} />
          </TouchableOpacity>
          <Text style={styles.headerTitle}>Profile</Text>
          <View style={styles.headerRight}>
            <Text style={styles.timeText}>9:41</Text>
            <View style={styles.statusIcons}>
              <Ionicons name="cellular" size={16} color={COLORS.textPrimary} />
              <Ionicons name="wifi" size={16} color={COLORS.textPrimary} />
              <Ionicons name="battery-full" size={16} color={COLORS.textPrimary} />
            </View>
          </View>
        </View>

        {/* Profile Information */}
        <View style={styles.profileSection}>
          <View style={styles.profilePicture}>
            <Ionicons name="person" size={60} color={COLORS.primary} />
          </View>
          <Text style={styles.userName}>{user?.user_metadata?.full_name || user?.email || 'User'}</Text>
          <Text style={styles.userEmail}>{user?.email}</Text>
        </View>

        {/* Statistics Section */}
        <View style={styles.statsSection}>
          <Card style={styles.statsCard}>
            <View style={styles.statRow}>
              <Text style={styles.statLabel}>Global Rank</Text>
              <Text style={styles.statValue}>2,047</Text>
            </View>
            <View style={styles.statRow}>
              <Text style={styles.statLabel}>Videos</Text>
              <Text style={styles.statValue}>498</Text>
            </View>
            <View style={styles.statRow}>
              <Text style={styles.statLabel}>Datasets</Text>
              <Text style={styles.statValue}>72</Text>
            </View>
          </Card>
        </View>

        {/* Settings Section */}
        <View style={styles.settingsSection}>
          <Text style={styles.sectionTitle}>SETTINGS</Text>
          
          <Card style={styles.settingCard}>
            <TouchableOpacity style={styles.settingRow} onPress={handleLanguageChange}>
              <Text style={styles.settingLabel}>Language</Text>
              <View style={styles.settingValue}>
                <Text style={styles.settingValueText}>English</Text>
                <Ionicons name="chevron-forward" size={20} color={COLORS.textSecondary} />
              </View>
            </TouchableOpacity>
          </Card>

          <Card style={styles.settingCard}>
            <View style={styles.settingRow}>
              <Text style={styles.settingLabel}>AI Assistant</Text>
              <Switch
                value={aiAssistantEnabled}
                onValueChange={toggleAiAssistant}
                trackColor={{ false: COLORS.border, true: COLORS.primary }}
                thumbColor={COLORS.textPrimary}
              />
            </View>
          </Card>

          {/* Admin Dashboard Button */}
          <Card style={styles.settingCard}>
            <TouchableOpacity style={styles.settingRow} onPress={handleAdminDashboard}>
              <Text style={styles.settingLabel}>Admin Dashboard</Text>
              <View style={styles.settingValue}>
                <Text style={styles.settingValueText}>Gelişmiş İzleme</Text>
                <Ionicons name="chevron-forward" size={20} color={COLORS.textSecondary} />
              </View>
            </TouchableOpacity>
          </Card>
        </View>

        {/* Logout Button */}
        <View style={styles.logoutSection}>
          <Button
            title="Logout"
            onPress={handleLogout}
            variant="outline"
            size="large"
            style={styles.logoutButton}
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
  backButton: {
    padding: SPACING.xs,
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
  profileSection: {
    alignItems: 'center',
    paddingVertical: SPACING.xl,
  },
  profilePicture: {
    width: 120,
    height: 120,
    borderRadius: 60,
    backgroundColor: COLORS.surface,
    alignItems: 'center',
    justifyContent: 'center',
    marginBottom: SPACING.lg,
  },
  userName: {
    fontSize: FONTS['2xl'],
    fontWeight: FONTS.bold,
    color: COLORS.textPrimary,
    marginBottom: SPACING.xs,
  },
  userEmail: {
    fontSize: FONTS.base,
    color: COLORS.textSecondary,
  },
  statsSection: {
    paddingHorizontal: SPACING.lg,
    marginBottom: SPACING.xl,
  },
  statsCard: {
    padding: SPACING.lg,
  },
  statRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    paddingVertical: SPACING.sm,
  },
  statLabel: {
    fontSize: FONTS.base,
    fontWeight: FONTS.medium,
    color: COLORS.textPrimary,
  },
  statValue: {
    fontSize: FONTS.lg,
    fontWeight: FONTS.bold,
    color: COLORS.primary,
  },
  settingsSection: {
    paddingHorizontal: SPACING.lg,
    marginBottom: SPACING.xl,
  },
  sectionTitle: {
    fontSize: FONTS.sm,
    fontWeight: FONTS.bold,
    color: COLORS.textSecondary,
    marginBottom: SPACING.md,
    letterSpacing: 1,
  },
  settingCard: {
    marginBottom: SPACING.md,
  },
  settingRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    paddingVertical: SPACING.sm,
  },
  settingLabel: {
    fontSize: FONTS.base,
    fontWeight: FONTS.medium,
    color: COLORS.textPrimary,
  },
  settingValue: {
    flexDirection: 'row',
    alignItems: 'center',
  },
  settingValueText: {
    fontSize: FONTS.base,
    color: COLORS.textSecondary,
    marginRight: SPACING.sm,
  },
  logoutSection: {
    paddingHorizontal: SPACING.lg,
    marginBottom: SPACING.xl,
  },
  logoutButton: {
    backgroundColor: COLORS.error,
    borderColor: COLORS.error,
  },
  bottomSpacing: {
    height: SPACING.xl,
  },
});

export default ProfileScreen;
