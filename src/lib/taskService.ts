import { supabase } from './supabase';

export interface Task {
  id: string;
  title: string;
  description?: string;
  type: 'once' | 'daily' | 'repeatable' | 'weekly' | 'monthly';
  xp_reward: number;
  category: string;
  requirements: any;
  active: boolean;
  created_at: string;
  updated_at: string;
}

export interface UserTask {
  id: string;
  user_id: string;
  task_id: string;
  completed_at: string;
  progress: number;
  max_progress: number;
}

export interface Badge {
  id: string;
  name: string;
  description: string;
  icon_url?: string;
  category: string;
  rarity: 'common' | 'rare' | 'epic' | 'legendary';
  requirements: any;
  xp_bonus: number;
  active: boolean;
  created_at: string;
}

export interface UserBadge {
  id: string;
  user_id: string;
  badge_id: string;
  awarded_at: string;
}

export interface TaskCategory {
  id: string;
  name: string;
  description?: string;
  color: string;
  icon: string;
  sort_order: number;
  active: boolean;
}

export interface TaskCompletionResult {
  success: boolean;
  task_id: string;
  task_title: string;
  xp_awarded: number;
  badge_triggered: boolean;
  message: string;
}

export interface TaskProgressResult {
  action: string;
  count: number;
  tasks_completed: number;
  message: string;
}

export interface UserTaskStatus {
  completed_tasks: UserTask[];
  available_tasks: Task[];
  badges: Badge[];
}

export class TaskService {
  private static instance: TaskService;

  public static getInstance(): TaskService {
    if (!TaskService.instance) {
      TaskService.instance = new TaskService();
    }
    return TaskService.instance;
  }

  /**
   * Tüm aktif görevleri al
   */
  async getAllTasks(): Promise<Task[]> {
    try {
      console.log('Getting all active tasks...');
      
      const { data, error } = await supabase
        .from('tasks')
        .select('*')
        .eq('is_active', true)
        .order('category_id', { ascending: true })
        .order('xp_reward', { ascending: false });

      if (error) {
        console.error('Error getting tasks:', error);
        throw new Error(`Failed to get tasks: ${error.message}`);
      }

      console.log('Tasks retrieved:', data?.length);
      return data || [];
    } catch (error) {
      console.error('Failed to get tasks:', error);
      throw error;
    }
  }

  /**
   * Görev kategorilerini al
   */
  async getTaskCategories(): Promise<TaskCategory[]> {
    try {
      console.log('Getting task categories...');
      
      const { data, error } = await supabase
        .from('task_categories')
        .select('*')
        .order('id', { ascending: true });

      if (error) {
        console.error('Error getting task categories:', error);
        throw new Error(`Failed to get task categories: ${error.message}`);
      }

      console.log('Task categories retrieved:', data?.length);
      return data || [];
    } catch (error) {
      console.error('Failed to get task categories:', error);
      throw error;
    }
  }

  /**
   * Kullanıcının görev durumunu al
   */
  async getUserTaskStatus(userId: string): Promise<UserTaskStatus> {
    try {
      console.log('Getting user task status for:', userId);
      
      const { data, error } = await supabase
        .rpc('get_user_task_status', { p_user_id: userId });

      if (error) {
        console.error('Error getting user task status:', error);
        throw new Error(`Failed to get user task status: ${error.message}`);
      }

      console.log('User task status retrieved');
      return data;
    } catch (error) {
      console.error('Failed to get user task status:', error);
      throw error;
    }
  }

  /**
   * Görevi manuel olarak tamamla
   */
  async completeTask(userId: string, taskId: string, progress: number = 1): Promise<TaskCompletionResult> {
    try {
      console.log('Completing task:', { userId, taskId, progress });
      
      const { data, error } = await supabase
        .rpc('complete_task', {
          p_user_id: userId,
          p_task_id: taskId,
          p_progress: progress
        });

      if (error) {
        console.error('Error completing task:', error);
        throw new Error(`Failed to complete task: ${error.message}`);
      }

      console.log('Task completed successfully:', data);
      return data;
    } catch (error) {
      console.error('Failed to complete task:', error);
      throw error;
    }
  }

  /**
   * Görev ilerlemesini güncelle (otomatik)
   */
  async updateTaskProgress(userId: string, action: string, count: number = 1): Promise<TaskProgressResult> {
    try {
      console.log('Updating task progress:', { userId, action, count });
      
      const { data, error } = await supabase
        .rpc('update_task_progress', {
          p_user_id: userId,
          p_action: action,
          p_count: count
        });

      if (error) {
        console.error('Error updating task progress:', error);
        throw new Error(`Failed to update task progress: ${error.message}`);
      }

      console.log('Task progress updated:', data);
      return data;
    } catch (error) {
      console.error('Failed to update task progress:', error);
      throw error;
    }
  }

  /**
   * Tüm rozetleri al
   */
  async getAllBadges(): Promise<Badge[]> {
    try {
      console.log('Getting all badges...');
      
      const { data, error } = await supabase
        .from('badges')
        .select('*')
        .eq('is_active', true)
        .order('id', { ascending: true });

      if (error) {
        console.error('Error getting badges:', error);
        throw new Error(`Failed to get badges: ${error.message}`);
      }

      console.log('Badges retrieved:', data?.length);
      return data || [];
    } catch (error) {
      console.error('Failed to get badges:', error);
      throw error;
    }
  }

  /**
   * Kullanıcının rozetlerini al
   */
  async getUserBadges(userId: string): Promise<Badge[]> {
    try {
      console.log('Getting user badges for:', userId);
      
      const { data, error } = await supabase
        .from('user_badges')
        .select(`
          *,
          badges (*)
        `)
        .eq('user_id', userId)
        .order('awarded_at', { ascending: false });

      if (error) {
        console.error('Error getting user badges:', error);
        throw new Error(`Failed to get user badges: ${error.message}`);
      }

      // Badge verilerini çıkar
      const badges = data?.map(ub => ub.badges).filter(Boolean) || [];
      console.log('User badges retrieved:', badges.length);
      return badges;
    } catch (error) {
      console.error('Failed to get user badges:', error);
      throw error;
    }
  }

  /**
   * Video analizi sonrası görev ilerlemesini güncelle
   */
  async updateVideoAnalysisProgress(userId: string, videoCount: number = 1): Promise<TaskProgressResult> {
    try {
      console.log('Updating video analysis progress:', { userId, videoCount });
      
      // Video analizi görevlerini güncelle
      const result = await this.updateTaskProgress(userId, 'video_analysis', videoCount);
      
      // İlk video analizi görevini kontrol et
      if (videoCount === 1) {
        await this.updateTaskProgress(userId, 'first_video_analysis', 1);
      }
      
      return result;
    } catch (error) {
      console.error('Failed to update video analysis progress:', error);
      throw error;
    }
  }

  /**
   * Giriş sonrası görev ilerlemesini güncelle
   */
  async updateLoginProgress(userId: string): Promise<TaskProgressResult> {
    try {
      console.log('Updating login progress for:', userId);
      
      return await this.updateTaskProgress(userId, 'login', 1);
    } catch (error) {
      console.error('Failed to update login progress:', error);
      throw error;
    }
  }

  /**
   * Streak sonrası görev ilerlemesini güncelle
   */
  async updateStreakProgress(userId: string, streakDays: number): Promise<TaskProgressResult> {
    try {
      console.log('Updating streak progress:', { userId, streakDays });
      
      return await this.updateTaskProgress(userId, 'streak', streakDays);
    } catch (error) {
      console.error('Failed to update streak progress:', error);
      throw error;
    }
  }

  /**
   * Seviye sonrası görev ilerlemesini güncelle
   */
  async updateLevelProgress(userId: string, level: number): Promise<TaskProgressResult> {
    try {
      console.log('Updating level progress:', { userId, level });
      
      return await this.updateTaskProgress(userId, 'reach_level', level);
    } catch (error) {
      console.error('Failed to update level progress:', error);
      throw error;
    }
  }

  /**
   * XP toplama sonrası görev ilerlemesini güncelle
   */
  async updateXPProgress(userId: string, totalXP: number): Promise<TaskProgressResult> {
    try {
      console.log('Updating XP progress:', { userId, totalXP });
      
      return await this.updateTaskProgress(userId, 'collect_xp', totalXP);
    } catch (error) {
      console.error('Failed to update XP progress:', error);
      throw error;
    }
  }

  /**
   * Görev tamamlama sonrası görev ilerlemesini güncelle
   */
  async updateTaskCompletionProgress(userId: string, completedTaskCount: number): Promise<TaskProgressResult> {
    try {
      console.log('Updating task completion progress:', { userId, completedTaskCount });
      
      return await this.updateTaskProgress(userId, 'complete_tasks', completedTaskCount);
    } catch (error) {
      console.error('Failed to update task completion progress:', error);
      throw error;
    }
  }

  /**
   * Kategoriye göre görevleri filtrele
   */
  filterTasksByCategory(tasks: Task[], category: string): Task[] {
    return tasks.filter(task => task.category === category);
  }

  /**
   * Görev tipine göre filtrele
   */
  filterTasksByType(tasks: Task[], type: Task['type']): Task[] {
    return tasks.filter(task => task.type === type);
  }

  /**
   * Günlük görevleri al
   */
  getDailyTasks(tasks: Task[]): Task[] {
    return this.filterTasksByType(tasks, 'daily');
  }

  /**
   * Haftalık görevleri al
   */
  getWeeklyTasks(tasks: Task[]): Task[] {
    return this.filterTasksByType(tasks, 'weekly');
  }

  /**
   * Aylık görevleri al
   */
  getMonthlyTasks(tasks: Task[]): Task[] {
    return this.filterTasksByType(tasks, 'monthly');
  }

  /**
   * Tek seferlik görevleri al
   */
  getOnceTasks(tasks: Task[]): Task[] {
    return this.filterTasksByType(tasks, 'once');
  }

  /**
   * Rozetleri nadirliğe göre sırala
   */
  sortBadgesByRarity(badges: Badge[]): Badge[] {
    const rarityOrder = { 'common': 1, 'rare': 2, 'epic': 3, 'legendary': 4 };
    return badges.sort((a, b) => rarityOrder[a.rarity] - rarityOrder[b.rarity]);
  }

  /**
   * Rozetleri kategoriye göre grupla
   */
  groupBadgesByCategory(badges: Badge[]): Record<string, Badge[]> {
    return badges.reduce((groups, badge) => {
      const category = badge.category;
      if (!groups[category]) {
        groups[category] = [];
      }
      groups[category].push(badge);
      return groups;
    }, {} as Record<string, Badge[]>);
  }

  /**
   * Görev tamamlanabilir mi kontrol et
   */
  canCompleteTask(task: Task, userTaskStatus: UserTaskStatus): boolean {
    if (task.type === 'once') {
      // Tek seferlik görev: daha önce tamamlanmış mı?
      return !userTaskStatus.completed_tasks.some(ut => ut.task_id === task.id);
    } else if (task.type === 'daily') {
      // Günlük görev: bugün tamamlanmış mı?
      const today = new Date().toISOString().split('T')[0];
      return !userTaskStatus.completed_tasks.some(ut => 
        ut.task_id === task.id && 
        ut.completed_at.startsWith(today)
      );
    } else if (task.type === 'weekly') {
      // Haftalık görev: bu hafta tamamlanmış mı?
      const thisWeek = new Date();
      thisWeek.setDate(thisWeek.getDate() - thisWeek.getDay()); // Haftanın başlangıcı
      const weekStart = thisWeek.toISOString().split('T')[0];
      return !userTaskStatus.completed_tasks.some(ut => 
        ut.task_id === task.id && 
        ut.completed_at >= weekStart
      );
    } else if (task.type === 'monthly') {
      // Aylık görev: bu ay tamamlanmış mı?
      const thisMonth = new Date();
      const monthStart = new Date(thisMonth.getFullYear(), thisMonth.getMonth(), 1).toISOString().split('T')[0];
      return !userTaskStatus.completed_tasks.some(ut => 
        ut.task_id === task.id && 
        ut.completed_at >= monthStart
      );
    }
    return true;
  }

  /**
   * Görev ilerleme yüzdesini hesapla
   */
  calculateTaskProgress(task: Task, userTaskStatus: UserTaskStatus): number {
    const userTask = userTaskStatus.completed_tasks.find(ut => ut.task_id === task.id);
    if (!userTask) return 0;
    
    const required = task.requirements?.count || 1;
    return Math.min(100, (userTask.progress / required) * 100);
  }
}

// Singleton instance export
export const taskService = TaskService.getInstance();
