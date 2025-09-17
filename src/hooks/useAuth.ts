import { useState, useEffect } from 'react';
import { supabase } from '../lib/supabase';
import { getAuth, saveAuth, clearAuth, isAuthenticated, getCurrentUser } from '../lib/authUtils';

export interface User {
  id: string;
  email: string;
  user_metadata?: {
    full_name?: string;
    avatar_url?: string;
  };
}

export const useAuth = () => {
  const [user, setUser] = useState<User | null>(null);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  // Check auth status on mount - SYNC from localStorage
  useEffect(() => {
    console.log('🔍 useAuth: Checking auth status from localStorage...');
    
    // Check if we have valid auth in localStorage
    if (isAuthenticated()) {
      const currentUser = getCurrentUser();
      if (currentUser) {
        console.log('✅ useAuth: User found in localStorage:', currentUser.id);
        setUser(currentUser);
      }
    } else {
      console.log('ℹ️ useAuth: No valid auth in localStorage');
    }

    // Listen to Supabase auth changes for real-time updates
    const { data: { subscription } } = supabase.auth.onAuthStateChange(
      async (event, session) => {
        console.log('🔄 useAuth: Supabase auth state changed:', event);
        
        if (event === 'SIGNED_IN' && session?.user) {
          console.log('✅ useAuth: User signed in via Supabase:', session.user.id);
          
          // Save to localStorage
          const profile = {
            id: session.user.id,
            email: session.user.email || '',
            full_name: session.user.user_metadata?.full_name,
            avatar_url: session.user.user_metadata?.avatar_url,
          };
          
          saveAuth(session.access_token, profile, session.expires_in);
          setUser(profile);
          setError(null);
          
        } else if (event === 'SIGNED_OUT') {
          console.log('ℹ️ useAuth: User signed out via Supabase');
          clearAuth();
          setUser(null);
          setError(null);
          
        } else if (event === 'TOKEN_REFRESHED') {
          console.log('🔄 useAuth: Token refreshed via Supabase');
          if (session?.user) {
            const profile = {
              id: session.user.id,
              email: session.user.email || '',
              full_name: session.user.user_metadata?.full_name,
              avatar_url: session.user.user_metadata?.avatar_url,
            };
            
            saveAuth(session.access_token, profile, session.expires_in);
            setUser(profile);
          }
        }
      }
    );

    return () => subscription.unsubscribe();
  }, []);

  const signIn = async (email: string, password: string) => {
    console.log('🔐 useAuth: Signing in...');
    setLoading(true);
    setError(null);
    
    try {
      const { data, error } = await supabase.auth.signInWithPassword({
        email,
        password,
      });
      
      if (error) {
        console.error('❌ useAuth: Sign in error:', error);
        setError(error.message);
        return { error };
      }
      
      if (data?.user && data?.session) {
        console.log('✅ useAuth: Sign in successful:', data.user.id);
        
        // Save to localStorage
        const profile = {
          id: data.user.id,
          email: data.user.email || '',
          full_name: data.user.user_metadata?.full_name,
          avatar_url: data.user.user_metadata?.avatar_url,
        };
        
        saveAuth(data.session.access_token, profile, data.session.expires_in);
        setUser(profile);
      }
      
      return { error: null };
    } catch (error) {
      console.error('💥 useAuth: Sign in exception:', error);
      setError('Sign in failed');
      return { error };
    } finally {
      setLoading(false);
    }
  };

  const signOut = async () => {
    console.log('🚪 useAuth: Signing out...');
    setLoading(true);
    
    try {
      const { error } = await supabase.auth.signOut();
      
      if (error) {
        console.error('❌ useAuth: Sign out error:', error);
        setError(error.message);
        return { error };
      }
      
      console.log('✅ useAuth: Sign out successful');
      clearAuth();
      setUser(null);
      setError(null);
      
      return { error: null };
    } catch (error) {
      console.error('💥 useAuth: Sign out exception:', error);
      setError('Sign out failed');
      return { error };
    } finally {
      setLoading(false);
    }
  };

  const refreshAuth = async () => {
    console.log('🔄 useAuth: Refreshing auth...');
    setLoading(true);
    setError(null);
    
    try {
      const { data: { session } } = await supabase.auth.getSession();
      
      if (session?.user) {
        console.log('✅ useAuth: Auth refreshed:', session.user.id);
        
        const profile = {
          id: session.user.id,
          email: session.user.email || '',
          full_name: session.user.user_metadata?.full_name,
          avatar_url: session.user.user_metadata?.avatar_url,
        };
        
        saveAuth(session.access_token, profile, session.expires_in);
        setUser(profile);
      } else {
        console.log('ℹ️ useAuth: No active session after refresh');
        clearAuth();
        setUser(null);
      }
    } catch (error) {
      console.error('❌ useAuth: Auth refresh error:', error);
      setError('Failed to refresh authentication');
      clearAuth();
      setUser(null);
    } finally {
      setLoading(false);
    }
  };

  return {
    user,
    loading,
    error,
    signIn,
    signOut,
    refreshAuth,
    isAuthenticated: !!user,
  };
};
