import { createClient } from '@supabase/supabase-js';

// Web-compatible storage
const getStorage = () => {
  if (typeof window !== 'undefined') {
    // Web environment - use localStorage
    return {
      getItem: (key: string) => {
        try {
          return Promise.resolve(localStorage.getItem(key));
        } catch {
          return Promise.resolve(null);
        }
      },
      setItem: (key: string, value: string) => {
        try {
          localStorage.setItem(key, value);
          return Promise.resolve();
        } catch {
          return Promise.resolve();
        }
      },
      removeItem: (key: string) => {
        try {
          localStorage.removeItem(key);
          return Promise.resolve();
        } catch {
          return Promise.resolve();
        }
      },
    };
  } else {
    // Mobile environment - use AsyncStorage
    const AsyncStorage = require('@react-native-async-storage/async-storage').default;
    return AsyncStorage;
  }
};

// Supabase configuration - PRODUCTION KEYS
const supabaseUrl = process.env.EXPO_PUBLIC_SUPABASE_URL || 'https://dsmaospsbxyzdzzblvngt.supabase.co';
const supabaseAnonKey = process.env.EXPO_PUBLIC_SUPABASE_ANON_KEY || '';

// Hugging Face API - PRODUCTION TOKEN
const huggingFaceToken = process.env.EXPO_PUBLIC_HUGGINGFACE_API_TOKEN || '';
const huggingFaceModelUrl = process.env.EXPO_PUBLIC_HUGGINGFACE_MODEL_URL || 'https://api-inference.huggingface.co/models/facebook/detr-resnet-50';

// Production URLs
const backendUrl = process.env.EXPO_PUBLIC_BACKEND_URL || 'https://api.app.obsora.ai';
const cdnUrl = process.env.EXPO_PUBLIC_CDN_URL || 'https://cdn.app.obsora.ai';

// Create Supabase client
export const supabase = createClient(supabaseUrl, supabaseAnonKey, {
  auth: {
    storage: getStorage(),
    autoRefreshToken: true,
    persistSession: true,
    detectSessionInUrl: false,
    flowType: 'pkce',
    debug: true,
  },
  global: {
    headers: {
      'X-Client-Info': 'obscuro-web-app',
    },
  },
});

// Export API configurations
export { huggingFaceToken, huggingFaceModelUrl, backendUrl, cdnUrl };

// Authentication types
export interface User {
  id: string;
  email: string;
  user_metadata?: {
    full_name?: string;
    avatar_url?: string;
  };
}

export interface AuthState {
  user: User | null;
  session: any | null;
  loading: boolean;
}

// Authentication functions
export const auth = {
  // Sign in with email and password
  signInWithEmail: async (email: string, password: string) => {
    console.log('🔐 Supabase: signInWithPassword called with email:', email);
    
    // Retry logic for auth
    let retries = 3;
    while (retries > 0) {
      try {
        const { data, error } = await supabase.auth.signInWithPassword({
          email,
          password,
        });
        console.log('🔐 Supabase: signInWithPassword response:', { data: data?.user?.id, error });
        
        if (error && error.message?.includes('rate limit')) {
          console.log(`🔄 Rate limit hit, retrying... (${retries} attempts left)`);
          retries--;
          await new Promise(resolve => setTimeout(resolve, 1000)); // Wait 1 second
          continue;
        }
        
        return { data, error };
      } catch (error) {
        console.error('💥 Supabase: signInWithPassword exception:', error);
        retries--;
        if (retries === 0) return { data: null, error };
        await new Promise(resolve => setTimeout(resolve, 1000)); // Wait 1 second
      }
    }
    
    return { data: null, error: { message: 'Max retries exceeded' } };
  },

  // Sign up with email and password
  signUpWithEmail: async (email: string, password: string, metadata?: any) => {
    const { data, error } = await supabase.auth.signUp({
      email,
      password,
      options: {
        data: metadata,
      },
    });
    return { data, error };
  },

  // Sign in with Google (temporarily disabled)
  signInWithGoogle: async () => {
    return { data: null, error: { message: 'Google OAuth temporarily disabled' } };
  },

  // Sign in with Apple (temporarily disabled)
  signInWithApple: async () => {
    return { data: null, error: { message: 'Apple OAuth temporarily disabled' } };
  },

  // Sign out
  signOut: async () => {
    const { error } = await supabase.auth.signOut();
    return { error };
  },

  // Get current user with retry
  getCurrentUser: async () => {
    console.log('🔍 Supabase: getCurrentUser called');
    
    let retries = 3;
    while (retries > 0) {
      try {
        const { data: { user }, error } = await supabase.auth.getUser();
        console.log('🔍 Supabase: getCurrentUser response:', { user: user?.id, error });
        
        if (error && error.message?.includes('rate limit')) {
          console.log(`🔄 Rate limit hit, retrying... (${retries} attempts left)`);
          retries--;
          await new Promise(resolve => setTimeout(resolve, 1000));
          continue;
        }
        
        return user;
      } catch (error) {
        console.error('💥 Supabase: getCurrentUser exception:', error);
        retries--;
        if (retries === 0) return null;
        await new Promise(resolve => setTimeout(resolve, 1000));
      }
    }
    
    return null;
  },

  // Get current session
  getCurrentSession: async () => {
    const { data: { session } } = await supabase.auth.getSession();
    return session;
  },

  // Listen to auth changes
  onAuthStateChange: (callback: (event: string, session: any) => void) => {
    return supabase.auth.onAuthStateChange(callback);
  },
};
