import React, { createContext, useContext, useEffect, useState } from 'react';
import { auth, User, AuthState } from '../lib/supabase';

interface AuthContextType extends AuthState {
  signIn: (email: string, password: string) => Promise<{ error: any }>;
  signUp: (email: string, password: string, metadata?: any) => Promise<{ error: any }>;
  signInWithGoogle: () => Promise<{ error: any }>;
  signInWithApple: () => Promise<{ error: any }>;
  signOut: () => Promise<{ error: any }>;
  retryAuth: () => Promise<void>;
  authError: string | null;
}

const AuthContext = createContext<AuthContextType | undefined>(undefined);

export const useAuth = () => {
  const context = useContext(AuthContext);
  if (context === undefined) {
    throw new Error('useAuth must be used within an AuthProvider');
  }
  return context;
};

interface AuthProviderProps {
  children: React.ReactNode;
}

export const AuthProvider: React.FC<AuthProviderProps> = ({ children }) => {
  // BYPASS AUTH - Mock user for development
  const bypassAuth = true;
  const mockUser = {
    id: 'mock-user-id',
    email: 'dev@obscuro.app',
    user_metadata: {
      full_name: 'Development User'
    }
  };

  const [state, setState] = useState<AuthState>({
    user: bypassAuth ? mockUser : null,
    session: bypassAuth ? { user: mockUser } : null,
    loading: false,
  });

  const [authError, setAuthError] = useState<string | null>(null);

  // Retry function for auth
  const retryAuth = async () => {
    console.log('🔄 AuthContext: Retrying authentication...');
    setState(prev => ({ ...prev, loading: true }));
    setAuthError(null);
    
    try {
      const session = await auth.getCurrentSession();
      const user = await auth.getCurrentUser();
      
      setState({
        user,
        session,
        loading: false,
      });
      console.log('✅ AuthContext: Retry successful');
    } catch (error) {
      console.error('❌ AuthContext: Retry failed:', error);
      setAuthError('Authentication failed. Please try again.');
      setState(prev => ({ ...prev, loading: false }));
    }
  };

  useEffect(() => {
    console.log('🚀 AuthContext: useEffect started');
    
    // BYPASS AUTH - Skip all Supabase authentication
    if (bypassAuth) {
      console.log('🚀 AuthContext: Bypassing authentication - using mock user');
      setState({
        user: mockUser,
        session: { user: mockUser },
        loading: false,
      });
      return;
    }
    
    // Get initial session
    const getInitialSession = async () => {
      try {
        console.log('🔍 AuthContext: Getting initial session...');
        const session = await auth.getCurrentSession();
        console.log('🔍 AuthContext: Session result:', session);
        
        const user = await auth.getCurrentUser();
        console.log('🔍 AuthContext: User result:', user);
        
        console.log('✅ AuthContext: Setting state with user:', user ? 'YES' : 'NO');
        setState({
          user,
          session,
          loading: false,
        });
        console.log('✅ AuthContext: State updated, loading set to false');
      } catch (error) {
        console.error('❌ AuthContext: Error getting initial session:', error);
        setState(prev => ({ ...prev, loading: false }));
        console.log('✅ AuthContext: Error state set, loading false');
      }
    };

    // Add timeout to prevent infinite loading - INCREASED TO 15 SECONDS
    const timeoutId = setTimeout(() => {
      console.log('⏰ AuthContext: Timeout reached (15s) - forcing loading to false');
      setState(prev => ({ ...prev, loading: false }));
    }, 15000); // 15 seconds timeout - increased from 5 seconds

    getInitialSession();

    // Listen to auth changes
    const { data: { subscription } } = auth.onAuthStateChange(
      async (event, session) => {
        console.log('🔄 AuthContext: Auth state changed:', event, session);
        
        if (session) {
          console.log('🔍 AuthContext: Session found, getting user...');
          try {
            const user = await auth.getCurrentUser();
            console.log('🔍 AuthContext: User from session:', user);
            setState({
              user,
              session,
              loading: false,
            });
            console.log('✅ AuthContext: State updated with session');
          } catch (error) {
            console.error('❌ AuthContext: Error getting user from session:', error);
            setState({
              user: null,
              session: null,
              loading: false,
            });
            console.log('✅ AuthContext: Error state set');
          }
        } else {
          console.log('🔍 AuthContext: No session, setting null state');
          setState({
            user: null,
            session: null,
            loading: false,
          });
          console.log('✅ AuthContext: State updated with null');
        }
      }
    );

    return () => {
      clearTimeout(timeoutId);
      subscription.unsubscribe();
    };
  }, [bypassAuth, mockUser]);

  const signIn = async (email: string, password: string) => {
    console.log('🔐 SignIn attempt:', { email, password: '***' });
    setState(prev => ({ ...prev, loading: true }));
    
    try {
      console.log('📡 Calling Supabase auth...');
      const { data, error } = await auth.signInWithEmail(email, password);
      console.log('📡 Supabase response:', { data, error });
      
      if (error) {
        console.error('❌ Auth error:', error);
        return { error };
      }
      
      if (data?.user) {
        console.log('✅ Auth successful:', data.user);
        setState({
          user: data.user,
          session: data.session,
          loading: false,
        });
        console.log('✅ AuthContext: State updated after signIn');
      } else {
        console.log('⚠️ AuthContext: No user in response data');
      }
      
      return { error };
    } catch (error) {
      console.error('💥 Auth exception:', error);
      return { error };
    } finally {
      console.log('🔄 AuthContext: Finally block - setting loading to false');
      setState(prev => ({ ...prev, loading: false }));
      console.log('✅ AuthContext: Loading set to false');
    }
  };

  const signUp = async (email: string, password: string, metadata?: any) => {
    setState(prev => ({ ...prev, loading: true }));
    
    try {
      const { error } = await auth.signUpWithEmail(email, password, metadata);
      return { error };
    } catch (error) {
      return { error };
    } finally {
      setState(prev => ({ ...prev, loading: false }));
    }
  };

  const signInWithGoogle = async () => {
    setState(prev => ({ ...prev, loading: true }));
    
    try {
      const { error } = await auth.signInWithGoogle();
      return { error };
    } catch (error) {
      return { error };
    } finally {
      setState(prev => ({ ...prev, loading: false }));
    }
  };

  const signInWithApple = async () => {
    setState(prev => ({ ...prev, loading: true }));
    
    try {
      const { error } = await auth.signInWithApple();
      return { error };
    } catch (error) {
      return { error };
    } finally {
      setState(prev => ({ ...prev, loading: false }));
    }
  };

  const signOut = async () => {
    setState(prev => ({ ...prev, loading: true }));
    
    try {
      const { error } = await auth.signOut();
      return { error };
    } catch (error) {
      return { error };
    } finally {
      setState(prev => ({ ...prev, loading: false }));
    }
  };

  const value: AuthContextType = {
    ...state,
    signIn,
    signUp,
    signInWithGoogle,
    signInWithApple,
    signOut,
    retryAuth,
    authError,
  };

  return (
    <AuthContext.Provider value={value}>
      {children}
    </AuthContext.Provider>
  );
};
