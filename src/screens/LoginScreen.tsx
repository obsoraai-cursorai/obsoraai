import React, { useState } from 'react';
import {
  View,
  Text,
  StyleSheet,
  ScrollView,
  TouchableOpacity,
  Image,
  TextInput,
  Alert,
  Dimensions,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { Ionicons } from '@expo/vector-icons';
import { COLORS, FONTS, SPACING, BORDER_RADIUS } from '../constants/theme';
import Button from '../components/Button';
import { useAuth } from '../hooks/useAuth';
import { auth } from '../lib/supabase';

const { width } = Dimensions.get('window');

const LoginScreen: React.FC = () => {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [isSignUp, setIsSignUp] = useState(false);
  const { signIn, signUp, signInWithGoogle, signInWithApple, loading } = useAuth();

  const handleGoogleLogin = async () => {
    try {
      const { error } = await signInWithGoogle();
      if (error) {
        Alert.alert('Error', error.message);
      }
    } catch (error) {
      Alert.alert('Error', 'Failed to sign in with Google');
    }
  };

  const handleAppleLogin = async () => {
    try {
      const { error } = await signInWithApple();
      if (error) {
        Alert.alert('Error', error.message);
      }
    } catch (error) {
      Alert.alert('Error', 'Failed to sign in with Apple');
    }
  };



  const handleEmailAuth = async () => {
    if (!email || !password) {
      Alert.alert('Error', 'Please fill in all fields');
      return;
    }

    try {
      if (isSignUp) {
        const { error } = await signUp(email, password, {
          full_name: email.split('@')[0], // Simple name extraction
        });
        if (error) {
          Alert.alert('Error', error.message);
        } else {
          Alert.alert('Success', 'Account created! Please check your email for verification.');
        }
      } else {
        const { error } = await signIn(email, password);
        if (error) {
          Alert.alert('Error', error.message);
        }
      }
    } catch (error) {
      Alert.alert('Error', 'Authentication failed');
    }
  };

  const handleMetaMask = () => {
    Alert.alert('Coming Soon', 'MetaMask integration will be available soon!');
  };

  const handleWalletConnect = () => {
    Alert.alert('Coming Soon', 'WalletConnect integration will be available soon!');
  };

  return (
    <SafeAreaView style={styles.container}>
      <ScrollView contentContainerStyle={styles.scrollContent}>
        {/* Header */}
        <View style={styles.header}>
          <View style={styles.logoContainer}>
            <View style={styles.iconContainer}>
              <Ionicons name="lock-closed" size={32} color={COLORS.textPrimary} />
            </View>
            <Text style={styles.appName}>Recly</Text>
          </View>
          <Text style={styles.title}>{isSignUp ? 'Sign Up' : 'Log in'}</Text>
        </View>

        {/* Login Form */}
        <View style={styles.formContainer}>
          {/* Social Login Buttons */}
          <TouchableOpacity style={styles.socialButton} onPress={handleGoogleLogin}>
            <Image
              source={{ uri: 'https://developers.google.com/identity/images/g-logo.png' }}
              style={styles.socialIcon}
            />
            <Text style={styles.socialButtonText}>Continue with Google</Text>
          </TouchableOpacity>

          <TouchableOpacity style={styles.socialButton} onPress={handleAppleLogin}>
            <Ionicons name="logo-apple" size={24} color={COLORS.textPrimary} />
            <Text style={styles.socialButtonText}>Continue with Apple</Text>
          </TouchableOpacity>

          {/* Separator */}
          <View style={styles.separator}>
            <View style={styles.separatorLine} />
            <Text style={styles.separatorText}>or</Text>
            <View style={styles.separatorLine} />
          </View>

          {/* Email/Password Fields */}
          <View style={styles.inputContainer}>
            <Text style={styles.inputLabel}>Email Address</Text>
            <TextInput
              style={styles.inputField}
              placeholder="Enter your email"
              placeholderTextColor={COLORS.textSecondary}
              value={email}
              onChangeText={setEmail}
              keyboardType="email-address"
              autoCapitalize="none"
            />
          </View>

          <View style={styles.inputContainer}>
            <Text style={styles.inputLabel}>Password</Text>
            <TextInput
              style={styles.inputField}
              placeholder="Enter your password"
              placeholderTextColor={COLORS.textSecondary}
              value={password}
              onChangeText={setPassword}
              secureTextEntry
              autoCapitalize="none"
            />
          </View>

          {/* Login/Signup Button */}
          <Button
            title={isSignUp ? 'Sign Up' : 'Log in'}
            onPress={handleEmailAuth}
            variant="primary"
            size="large"
            style={styles.loginButton}
            loading={loading}
          />

          {/* Toggle Sign Up/Login */}
          <TouchableOpacity 
            style={styles.toggleAuth}
            onPress={() => setIsSignUp(!isSignUp)}
          >
            <Text style={styles.toggleAuthText}>
              {isSignUp ? 'Already have an account? Log in' : "Don't have an account? Sign up"}
            </Text>
          </TouchableOpacity>

          {/* Forgot Password */}
          {!isSignUp && (
            <TouchableOpacity style={styles.forgotPassword}>
              <Text style={styles.forgotPasswordText}>Forgot password?</Text>
            </TouchableOpacity>
          )}

          {/* Wallet Integration Options */}
          <View style={styles.walletSection}>
            <View style={styles.walletButtons}>
              <TouchableOpacity style={styles.walletButton} onPress={handleMetaMask}>
                {/* Metamask Icon - Using a different source */}
                <Image
                  source={{ uri: 'https://cdn.iconscout.com/icon/free/png-256/metamask-2728406-2261817.png' }}
                  style={styles.providerIcon}
                  resizeMode="contain"
                />
                <Text style={styles.walletButtonText}>MetaMask</Text>
              </TouchableOpacity>

              <TouchableOpacity style={styles.walletButton} onPress={handleWalletConnect}>
                <View style={styles.walletIcon}>
                  <Ionicons name="wallet" size={24} color={COLORS.textPrimary} />
                </View>
                <Text style={styles.walletButtonText}>WalletConnect</Text>
              </TouchableOpacity>
            </View>
          </View>

          
        </View>
      </ScrollView>
    </SafeAreaView>
  );
};

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: COLORS.background,
  },
  scrollContent: {
    flexGrow: 1,
    paddingHorizontal: SPACING.lg,
    paddingTop: SPACING.xl,
  },
  header: {
    alignItems: 'center',
    marginBottom: SPACING.xl,
  },
  logoContainer: {
    alignItems: 'center',
    marginBottom: SPACING.md,
  },
  iconContainer: {
    width: 80,
    height: 80,
    borderRadius: 40,
    borderWidth: 2,
    borderColor: COLORS.textPrimary,
    alignItems: 'center',
    justifyContent: 'center',
    marginBottom: SPACING.sm,
  },
  appName: {
    fontSize: FONTS['3xl'],
    fontWeight: FONTS.bold,
    color: COLORS.textPrimary,
    marginBottom: SPACING.sm,
  },
  title: {
    fontSize: FONTS['2xl'],
    fontWeight: FONTS.semibold,
    color: COLORS.textPrimary,
  },
  formContainer: {
    flex: 1,
  },
  socialButton: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: COLORS.surface,
    borderWidth: 1,
    borderColor: COLORS.border,
    borderRadius: BORDER_RADIUS.lg,
    paddingVertical: SPACING.md,
    paddingHorizontal: SPACING.lg,
    marginBottom: SPACING.md,
  },
  socialIcon: {
    width: 24,
    height: 24,
    marginRight: SPACING.md,
  },
  socialButtonText: {
    fontSize: FONTS.base,
    fontWeight: FONTS.medium,
    color: COLORS.textPrimary,
  },
  separator: {
    flexDirection: 'row',
    alignItems: 'center',
    marginVertical: SPACING.lg,
  },
  separatorLine: {
    flex: 1,
    height: 1,
    backgroundColor: COLORS.border,
  },
  separatorText: {
    marginHorizontal: SPACING.md,
    fontSize: FONTS.sm,
    color: COLORS.textSecondary,
  },
  inputContainer: {
    marginBottom: SPACING.lg,
  },
  inputLabel: {
    fontSize: FONTS.sm,
    fontWeight: FONTS.medium,
    color: COLORS.textPrimary,
    marginBottom: SPACING.sm,
  },
  inputField: {
    backgroundColor: COLORS.surface,
    borderWidth: 1,
    borderColor: COLORS.border,
    borderRadius: BORDER_RADIUS.lg,
    paddingHorizontal: SPACING.md,
    paddingVertical: SPACING.md,
    fontSize: FONTS.base,
    color: COLORS.textPrimary,
  },
  loginButton: {
    marginTop: SPACING.md,
    marginBottom: SPACING.lg,
  },
  toggleAuth: {
    alignItems: 'center',
    marginBottom: SPACING.md,
  },
  toggleAuthText: {
    fontSize: FONTS.sm,
    color: COLORS.primary,
    textDecorationLine: 'underline',
  },
  forgotPassword: {
    alignItems: 'center',
    marginBottom: SPACING.xl,
  },
  forgotPasswordText: {
    fontSize: FONTS.sm,
    color: COLORS.primary,
    textDecorationLine: 'underline',
  },
  walletSection: {
    marginTop: SPACING.lg,
  },
  walletButtons: {
    flexDirection: 'row',
    justifyContent: 'space-between',
  },
  walletButton: {
    flex: 1,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: COLORS.surface,
    borderWidth: 1,
    borderColor: COLORS.border,
    borderRadius: BORDER_RADIUS.lg,
    paddingVertical: SPACING.md,
    paddingHorizontal: SPACING.md,
    marginHorizontal: SPACING.xs,
  },
  walletIcon: {
    width: 24,
    height: 24,
    marginRight: SPACING.sm,
  },
  walletConnectIcon: {
    width: 24,
    height: 24,
    borderRadius: 12,
    backgroundColor: COLORS.primary,
    alignItems: 'center',
    justifyContent: 'center',
    marginRight: SPACING.sm,
  },
  walletConnectText: {
    fontSize: FONTS.xs,
    fontWeight: FONTS.bold,
    color: COLORS.textPrimary,
  },
  walletButtonText: {
    fontSize: FONTS.sm,
    fontWeight: FONTS.medium,
    color: COLORS.textPrimary,
  },
  providerIcon: {
    width: 24,
    height: 24,
    marginRight: SPACING.sm,
  },

});

export default LoginScreen;
