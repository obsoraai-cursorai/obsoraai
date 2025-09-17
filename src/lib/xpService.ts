import { supabase } from './supabase';
import { User } from '@supabase/supabase-js';

export interface XPEvent {
  id: string;
  user_id: string;
  amount: number;
  source: 'login' | 'task' | 'admin' | 'video_analysis' | 'daily_streak';
  description?: string;
  created_at: string;
}

export interface LevelInfo {
  level: number;
  required_xp: number;
  title: string;
  description: string;
}

export interface NextLevelInfo {
  next_level: number;
  required_xp: number;
  xp_needed: number;
  title: string;
  description: string;
}

export interface UserLevelInfo {
  id: string;
  username: string;
  total_xp: number;
  level: number;
  created_at: string;
}

export interface DailyStreakInfo {
  current_streak: number;
  longest_streak: number;
  last_login_date: string;
}

export interface XPResult {
  user_id: string;
  amount_awarded: number;
  new_total_xp: number;
  old_level: number;
  new_level: number;
  level_up: boolean;
  xp_awarded: number;
}

export interface UserLevelData {
  user: UserLevelInfo;
  next_level: NextLevelInfo;
  recent_xp_events: XPEvent[];
}

export class XPService {
  private static instance: XPService;

  public static getInstance(): XPService {
    if (!XPService.instance) {
      XPService.instance = new XPService();
    }
    return XPService.instance;
  }

  /**
   * Kullanıcı kaydı oluştur (ilk kez giriş yapan kullanıcılar için)
   */
  async createUserProfile(userId: string, username: string): Promise<void> {
    try {
      console.log('Creating user profile for:', userId, username);
      
      const { error } = await supabase
        .from('users')
        .insert([
          {
            id: userId,
            username: username,
            total_xp: 0,
            level: 1
          }
        ]);

      if (error) {
        console.error('Error creating user profile:', error);
        throw new Error(`Failed to create user profile: ${error.message}`);
      }

      console.log('User profile created successfully');
    } catch (error) {
      console.error('Failed to create user profile:', error);
      throw error;
    }
  }

  /**
   * Günlük login XP kazandır
   */
  async dailyLoginXP(userId: string): Promise<XPResult> {
    try {
      console.log('Attempting daily login XP for user:', userId);
      
      const { data, error } = await supabase
        .rpc('daily_login_xp', { p_user_id: userId });

      if (error) {
        console.error('Error in daily login XP:', error);
        throw new Error(`Daily login XP failed: ${error.message}`);
      }

      console.log('Daily login XP result:', data);
      return data;
    } catch (error) {
      console.error('Failed to award daily login XP:', error);
      throw error;
    }
  }

  /**
   * Manuel XP kazandır (admin, task, video analysis vb.)
   */
  async awardXP(
    userId: string, 
    amount: number, 
    source: XPEvent['source'], 
    description?: string
  ): Promise<XPResult> {
    try {
      console.log('Awarding XP:', { userId, amount, source, description });
      
      const { data, error } = await supabase
        .rpc('award_xp', {
          p_user_id: userId,
          p_amount: amount,
          p_source: source,
          p_description: description
        });

      if (error) {
        console.error('Error awarding XP:', error);
        throw new Error(`Failed to award XP: ${error.message}`);
      }

      console.log('XP awarded successfully:', data);
      return data;
    } catch (error) {
      console.error('Failed to award XP:', error);
      throw error;
    }
  }

  /**
   * Kullanıcının seviye bilgilerini al
   */
  async getUserLevelInfo(userId: string): Promise<UserLevelData> {
    try {
      console.log('Getting level info for user:', userId);
      
      const { data, error } = await supabase
        .rpc('get_user_level_info', { p_user_id: userId });

      if (error) {
        console.error('Error getting user level info:', error);
        throw new Error(`Failed to get user level info: ${error.message}`);
      }

      console.log('User level info retrieved:', data);
      return data;
    } catch (error) {
      console.error('Failed to get user level info:', error);
      throw error;
    }
  }

  /**
   * Kullanıcının XP geçmişini al
   */
  async getXPHistory(userId: string, limit: number = 20): Promise<XPEvent[]> {
    try {
      console.log('Getting XP history for user:', userId, 'limit:', limit);
      
      const { data, error } = await supabase
        .from('xp_events')
        .select('*')
        .eq('user_id', userId)
        .order('created_at', { ascending: false })
        .limit(limit);

      if (error) {
        console.error('Error getting XP history:', error);
        throw new Error(`Failed to get XP history: ${error.message}`);
      }

      console.log('XP history retrieved:', data?.length, 'events');
      return data || [];
    } catch (error) {
      console.error('Failed to get XP history:', error);
      throw error;
    }
  }

  /**
   * Kullanıcının günlük streak bilgisini al
   */
  async getDailyStreak(userId: string): Promise<DailyStreakInfo | null> {
    try {
      console.log('Getting daily streak for user:', userId);
      
      const { data, error } = await supabase
        .from('daily_streaks')
        .select('current_streak, longest_streak, last_login_date')
        .eq('user_id', userId)
        .single();

      if (error) {
        if (error.code === 'PGRST116') {
          // Kullanıcının streak kaydı yok
          console.log('No streak record found for user');
          return null;
        }
        console.error('Error getting daily streak:', error);
        throw new Error(`Failed to get daily streak: ${error.message}`);
      }

      console.log('Daily streak retrieved:', data);
      return data;
    } catch (error) {
      console.error('Failed to get daily streak:', error);
      throw error;
    }
  }

  /**
   * Kullanıcının bugün login yapıp yapmadığını kontrol et
   */
  async hasLoggedInToday(userId: string): Promise<boolean> {
    try {
      console.log('Checking if user logged in today:', userId);
      
      const today = new Date().toISOString().split('T')[0]; // YYYY-MM-DD formatı
      
      const { data, error } = await supabase
        .from('daily_logins')
        .select('id')
        .eq('user_id', userId)
        .eq('login_date', today)
        .single();

      if (error) {
        if (error.code === 'PGRST116') {
          // Bugün login yapılmamış
          console.log('User has not logged in today');
          return false;
        }
        console.error('Error checking daily login:', error);
        throw new Error(`Failed to check daily login: ${error.message}`);
      }

      console.log('User has logged in today');
      return true;
    } catch (error) {
      console.error('Failed to check daily login:', error);
      throw error;
    }
  }

  /**
   * Tüm seviye bilgilerini al
   */
  async getAllLevels(): Promise<LevelInfo[]> {
    try {
      console.log('Getting all levels');
      
      const { data, error } = await supabase
        .from('levels')
        .select('*')
        .order('level_number', { ascending: true });

      if (error) {
        console.error('Error getting levels:', error);
        throw new Error(`Failed to get levels: ${error.message}`);
      }

      console.log('Levels retrieved:', data?.length, 'levels');
      return data || [];
    } catch (error) {
      console.error('Failed to get levels:', error);
      throw error;
    }
  }

  /**
   * Kullanıcının mevcut seviyesini hesapla (client-side)
   */
  calculateLevel(totalXP: number, levels: LevelInfo[]): number {
    const userLevel = levels
      .filter(level => totalXP >= level.xp_required)
      .sort((a, b) => b.level_number - a.level_number)[0];
    
    return userLevel ? userLevel.level_number : 1;
  }

  /**
   * Kullanıcının bir sonraki seviyeye kaç XP kaldığını hesapla
   */
  calculateXPToNextLevel(totalXP: number, levels: LevelInfo[]): number {
    const currentLevel = this.calculateLevel(totalXP, levels);
    const nextLevel = levels.find(level => level.level_number === currentLevel + 1);
    
    if (!nextLevel) return 0; // Maksimum seviyede
    
    return nextLevel.required_xp - totalXP;
  }

  /**
   * Kullanıcının seviye ilerleme yüzdesini hesapla
   */
  calculateLevelProgress(totalXP: number, levels: LevelInfo[]): number {
    const currentLevel = this.calculateLevel(totalXP, levels);
    const currentLevelInfo = levels.find(level => level.level_number === currentLevel);
    const nextLevelInfo = levels.find(level => level.level_number === currentLevel + 1);
    
    if (!currentLevelInfo || !nextLevelInfo) return 100; // Maksimum seviyede
    
    const currentLevelXP = currentLevelInfo.xp_required;
    const nextLevelXP = nextLevelInfo.xp_required;
    const xpInCurrentLevel = totalXP - currentLevelXP;
    const xpNeededForNextLevel = nextLevelXP - currentLevelXP;
    
    return Math.min(100, Math.max(0, (xpInCurrentLevel / xpNeededForNextLevel) * 100));
  }

  /**
   * Video analizi sonrası XP kazandır
   */
  async awardVideoAnalysisXP(
    userId: string, 
    videoId: string, 
    objectCount: number, 
    confidence: number
  ): Promise<XPResult> {
    try {
      console.log('Awarding video analysis XP:', { userId, videoId, objectCount, confidence });
      
      // Video analizi XP hesaplama: Her obje için 2 XP + confidence bonus
      let baseXP = objectCount * 2;
      let confidenceBonus = Math.floor(confidence * 10); // 0.8 confidence = 8 bonus XP
      let totalXP = baseXP + confidenceBonus;
      
      // Minimum 5 XP garantisi
      totalXP = Math.max(5, totalXP);
      
      // Maksimum 50 XP sınırı
      totalXP = Math.min(50, totalXP);
      
      const description = `Video analizi: ${objectCount} obje tespit edildi, ${(confidence * 100).toFixed(1)}% güven`;
      
      return await this.awardXP(userId, totalXP, 'video_analysis', description);
    } catch (error) {
      console.error('Failed to award video analysis XP:', error);
      throw error;
    }
  }

  /**
   * Kullanıcı profilini güncelle
   */
  async updateUserProfile(userId: string, updates: Partial<UserLevelInfo>): Promise<void> {
    try {
      console.log('Updating user profile:', { userId, updates });
      
      const { error } = await supabase
        .from('users')
        .update(updates)
        .eq('id', userId);

      if (error) {
        console.error('Error updating user profile:', error);
        throw new Error(`Failed to update user profile: ${error.message}`);
      }

      console.log('User profile updated successfully');
    } catch (error) {
      console.error('Failed to update user profile:', error);
      throw error;
    }
  }
}

// Singleton instance export
export const xpService = XPService.getInstance();
