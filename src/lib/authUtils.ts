// Simple auth utility using localStorage
export interface UserProfile {
  id: string;
  email: string;
  full_name?: string;
  avatar_url?: string;
}

export interface AuthData {
  token: string;
  profile: UserProfile;
  expiry: number;
}

// Save auth data to localStorage
export const saveAuth = (token: string, profile: UserProfile, expiresIn: number = 3600) => {
  const expiry = Date.now() + (expiresIn * 1000);
  
  localStorage.setItem('auth_token', token);
  localStorage.setItem('user_profile', JSON.stringify(profile));
  localStorage.setItem('token_expiry', expiry.toString());
  
  console.log('💾 Auth saved to localStorage:', { userId: profile.id, expiry: new Date(expiry) });
};

// Get auth data from localStorage
export const getAuth = (): AuthData | null => {
  try {
    const token = localStorage.getItem('auth_token');
    const profile = localStorage.getItem('user_profile');
    const expiry = localStorage.getItem('token_expiry');
    
    if (!token || !profile || !expiry) {
      return null;
    }
    
    // Check if token is expired
    if (Date.now() > Number(expiry)) {
      console.log('⏰ Token expired, clearing auth');
      clearAuth();
      return null;
    }
    
    return {
      token,
      profile: JSON.parse(profile),
      expiry: Number(expiry)
    };
  } catch (error) {
    console.error('❌ Error reading auth from localStorage:', error);
    clearAuth();
    return null;
  }
};

// Clear auth data
export const clearAuth = () => {
  localStorage.removeItem('auth_token');
  localStorage.removeItem('user_profile');
  localStorage.removeItem('token_expiry');
  console.log('🧹 Auth cleared from localStorage');
};

// Check if user is authenticated
export const isAuthenticated = (): boolean => {
  const auth = getAuth();
  return auth !== null;
};

// Get current user profile
export const getCurrentUser = (): UserProfile | null => {
  const auth = getAuth();
  return auth?.profile || null;
};

// Get auth token
export const getAuthToken = (): string | null => {
  const auth = getAuth();
  return auth?.token || null;
};

// Check if token needs refresh (within 5 minutes of expiry)
export const needsTokenRefresh = (): boolean => {
  const auth = getAuth();
  if (!auth) return false;
  
  const fiveMinutes = 5 * 60 * 1000;
  return (auth.expiry - Date.now()) < fiveMinutes;
};
