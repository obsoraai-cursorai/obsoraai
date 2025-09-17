import React, { createContext, useContext, useState, useEffect, ReactNode } from 'react';
import { xpService, UserLevelData, XPEvent, LevelInfo, DailyStreakInfo } from '../lib/xpService';
import { taskService, Task, Badge, UserTaskStatus, TaskCompletionResult } from '../lib/taskService';
import { useAuth } from '../hooks/useAuth';

interface XPContextType {
  // State
  userLevelData: UserLevelData | null;
  allLevels: LevelInfo[];
  dailyStreak: DailyStreakInfo | null;
  isLoading: boolean;
  error: string | null;
  
  // Task State
  allTasks: Task[];
  userTaskStatus: UserTaskStatus | null;
  allBadges: Badge[];
  
  // Actions
  refreshUserData: () => Promise<void>;
  awardDailyLoginXP: () => Promise<void>;
  awardVideoAnalysisXP: (videoId: string, objectCount: number, confidence: number) => Promise<void>;
  hasLoggedInToday: boolean;
  
  // Task Actions
  refreshTaskData: () => Promise<void>;
  completeTask: (taskId: string, progress?: number) => Promise<TaskCompletionResult>;
  updateTaskProgress: (action: string, count?: number) => Promise<void>;
  
  // Computed values
  currentLevel: number;
  totalXP: number;
  nextLevelXP: number;
  levelProgress: number;
  currentLevelTitle: string;
  nextLevelTitle: string;
}

const XPContext = createContext<XPContextType | undefined>(undefined);

interface XPProviderProps {
  children: ReactNode;
}

export const XPProvider: React.FC<XPProviderProps> = ({ children }) => {
  const { user } = useAuth();
  
  // State
  const [userLevelData, setUserLevelData] = useState<UserLevelData | null>(null);
  const [allLevels, setAllLevels] = useState<LevelInfo[]>([]);
  const [dailyStreak, setDailyStreak] = useState<DailyStreakInfo | null>(null);
  const [isLoading, setIsLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [hasLoggedInToday, setHasLoggedInToday] = useState(false);
  
  // Task State
  const [allTasks, setAllTasks] = useState<Task[]>([]);
  const [userTaskStatus, setUserTaskStatus] = useState<UserTaskStatus | null>(null);
  const [allBadges, setAllBadges] = useState<Badge[]>([]);

  // Computed values
  const currentLevel = userLevelData?.current_level || 1;
  const totalXP = userLevelData?.total_xp_earned || 0;
  const nextLevelXP = userLevelData?.next_level?.xp_required || 0;
  const levelProgress = userLevelData?.next_level ? 
    ((totalXP - (allLevels.find(l => l.level_number === currentLevel)?.xp_required || 0)) / 
     (userLevelData.next_level.xp_required - (allLevels.find(l => l.level_number === currentLevel)?.xp_required || 0))) * 100 : 0;
  const currentLevelTitle = allLevels.find(l => l.level_number === currentLevel)?.level_name || 'Yeni Başlayan';
  const nextLevelTitle = userLevelData?.next_level?.level_name || '';

  /**
   * Kullanıcı verilerini yenile
   */
  const refreshUserData = async () => {
    if (!user?.id) return;
    
    try {
      setIsLoading(true);
      setError(null);
      
      console.log('Refreshing user XP data...');
      
      // Paralel olarak tüm verileri al
      const [levelData, levels, streak, todayLogin] = await Promise.all([
        xpService.getUserLevelInfo(user.id),
        xpService.getAllLevels(),
        xpService.getDailyStreak(user.id),
        xpService.hasLoggedInToday(user.id)
      ]);
      
      setUserLevelData(levelData);
      setAllLevels(levels);
      setDailyStreak(streak);
      setHasLoggedInToday(todayLogin);
      
      console.log('User XP data refreshed successfully');
    } catch (err) {
      console.error('Failed to refresh user XP data:', err);
      setError(err instanceof Error ? err.message : 'XP verileri yüklenemedi');
    } finally {
      setIsLoading(false);
    }
  };

  /**
   * Task verilerini yenile
   */
  const refreshTaskData = async () => {
    if (!user?.id) return;
    
    try {
      console.log('Refreshing task data...');
      
      // Paralel olarak tüm task verilerini al
      const [tasks, taskStatus, badges] = await Promise.all([
        taskService.getAllTasks(),
        taskService.getUserTaskStatus(user.id),
        taskService.getAllBadges()
      ]);
      
      setAllTasks(tasks);
      setUserTaskStatus(taskStatus);
      setAllBadges(badges);
      
      console.log('Task data refreshed successfully');
    } catch (err) {
      console.error('Failed to refresh task data:', err);
      // Task hatası XP verilerini engellemez
    }
  };

  /**
   * Günlük login XP kazandır
   */
  const awardDailyLoginXP = async () => {
    if (!user?.id) return;
    
    try {
      setIsLoading(true);
      setError(null);
      
      console.log('Awarding daily login XP...');
      
      const result = await xpService.dailyLoginXP(user.id);
      
      // Verileri yenile
      await refreshUserData();
      
      // Task ilerlemesini güncelle
      await updateTaskProgress('login', 1);
      
      console.log('Daily login XP awarded:', result);
      
      // Level up notification
      if (result.level_up) {
        // TODO: Show level up notification
        console.log(`🎉 Level up! You are now level ${result.new_level}`);
      }
      
    } catch (err) {
      console.error('Failed to award daily login XP:', err);
      setError(err instanceof Error ? err.message : 'Günlük login XP kazandırılamadı');
    } finally {
      setIsLoading(false);
    }
  };

  /**
   * Video analizi XP kazandır
   */
  const awardVideoAnalysisXP = async (videoId: string, objectCount: number, confidence: number) => {
    if (!user?.id) return;
    
    try {
      console.log('Awarding video analysis XP...');
      
      const result = await xpService.awardVideoAnalysisXP(user.id, videoId, objectCount, confidence);
      
      // Verileri yenile
      await refreshUserData();
      
      // Task ilerlemesini güncelle
      await updateTaskProgress('video_analysis', objectCount);
      
      console.log('Video analysis XP awarded:', result);
      
      // Level up notification
      if (result.level_up) {
        // TODO: Show level up notification
        console.log(`🎉 Level up! You are now level ${result.new_level}`);
      }
      
      return result;
    } catch (err) {
      console.error('Failed to award video analysis XP:', err);
      throw err;
    }
  };

  /**
   * Görevi tamamla
   */
  const completeTask = async (taskId: string, progress: number = 1): Promise<TaskCompletionResult> => {
    if (!user?.id) throw new Error('User not authenticated');
    
    try {
      console.log('Completing task:', { taskId, progress });
      
      const result = await taskService.completeTask(user.id, taskId, progress);
      
      // Verileri yenile
      await Promise.all([refreshUserData(), refreshTaskData()]);
      
      console.log('Task completed:', result);
      return result;
    } catch (err) {
      console.error('Failed to complete task:', err);
      throw err;
    }
  };

  /**
   * Görev ilerlemesini güncelle
   */
  const updateTaskProgress = async (action: string, count: number = 1): Promise<void> => {
    if (!user?.id) return;
    
    try {
      console.log('Updating task progress:', { action, count });
      
      await taskService.updateTaskProgress(user.id, action, count);
      
      // Task verilerini yenile
      await refreshTaskData();
      
      console.log('Task progress updated successfully');
    } catch (err) {
      console.error('Failed to award video analysis XP:', err);
      // Task hatası XP verilerini engellemez
    }
  };

  // User değiştiğinde verileri yükle
  useEffect(() => {
    if (user?.id) {
      console.log('User authenticated, loading XP data...');
      refreshUserData();
      refreshTaskData();
    } else {
      // User logout olduğunda state'i temizle
      setUserLevelData(null);
      setAllLevels([]);
      setDailyStreak(null);
      setHasLoggedInToday(false);
      setError(null);
      setAllTasks([]);
      setUserTaskStatus(null);
      setAllBadges([]);
    }
  }, [user?.id]);

  // Context value
  const contextValue: XPContextType = {
    // State
    userLevelData,
    allLevels,
    dailyStreak,
    isLoading,
    error,
    
    // Task State
    allTasks,
    userTaskStatus,
    allBadges,
    
    // Actions
    refreshUserData,
    awardDailyLoginXP,
    awardVideoAnalysisXP,
    hasLoggedInToday,
    
    // Task Actions
    refreshTaskData,
    completeTask,
    updateTaskProgress,
    
    // Computed values
    currentLevel,
    totalXP,
    nextLevelXP,
    levelProgress,
    currentLevelTitle,
    nextLevelTitle,
  };

  return (
    <XPContext.Provider value={contextValue}>
      {children}
    </XPContext.Provider>
  );
};

/**
 * XP Context hook'u
 */
export const useXP = (): XPContextType => {
  const context = useContext(XPContext);
  if (context === undefined) {
    throw new Error('useXP must be used within an XPProvider');
  }
  return context;
};

/**
 * XP Context'i kullanmadan önce provider'ın varlığını kontrol eden hook
 */
export const useXPSafe = (): XPContextType | null => {
  const context = useContext(XPContext);
  return context || null;
};
