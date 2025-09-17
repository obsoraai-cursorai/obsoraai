export const COLORS = {
  // Primary Colors
  primary: '#3B82F6',        // Light blue accent
  primaryDark: '#1E40AF',    // Darker blue
  
  // Background Colors
  background: '#0A0F1C',     // Main dark blue background
  surface: '#1E293B',        // Card/surface background
  surfaceLight: '#334155',   // Lighter surface
  
  // Text Colors
  textPrimary: '#FFFFFF',    // White text
  textSecondary: '#94A3B8',  // Light gray text
  textMuted: '#64748B',      // Muted text
  
  // Status Colors
  success: '#10B981',        // Green for success
  error: '#EF4444',          // Red for errors
  warning: '#F59E0B',        // Yellow for warnings
  
  // Border Colors
  border: '#334155',         // Border color
  borderLight: '#475569',    // Light border
  
  // Overlay Colors
  overlay: 'rgba(10, 15, 28, 0.8)',
};

export const FONTS = {
  // Font Sizes
  xs: 12,
  sm: 14,
  base: 16,
  lg: 18,
  xl: 20,
  '2xl': 24,
  '3xl': 30,
  '4xl': 36,
  
  // Font Weights
  normal: '400',
  medium: '500',
  semibold: '600',
  bold: '700',
  
  // Line Heights
  tight: 1.2,
  normal: 1.5,
  relaxed: 1.75,
};

export const SPACING = {
  xs: 4,
  sm: 8,
  md: 16,
  lg: 24,
  xl: 32,
  '2xl': 48,
  '3xl': 64,
};

export const BORDER_RADIUS = {
  sm: 4,
  md: 8,
  lg: 12,
  xl: 16,
  '2xl': 20,
  full: 9999,
};

export const SHADOWS = {
  sm: {
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 1 },
    shadowOpacity: 0.05,
    shadowRadius: 2,
    elevation: 1,
  },
  md: {
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 4 },
    shadowOpacity: 0.1,
    shadowRadius: 8,
    elevation: 4,
  },
  lg: {
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 10 },
    shadowOpacity: 0.15,
    shadowRadius: 16,
    elevation: 8,
  },
};

export const LAYOUT = {
  // Screen dimensions
  screenWidth: 375,  // iPhone standard width
  screenHeight: 812, // iPhone standard height
  
  // Component dimensions
  headerHeight: 60,
  tabBarHeight: 90,
  buttonHeight: 56,
  inputHeight: 48,
  
  // Margins and paddings
  screenPadding: 20,
  cardPadding: 16,
  buttonPadding: 16,
};
