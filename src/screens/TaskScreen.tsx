import React, { useState, useEffect } from 'react';
import { View, Text, StyleSheet, ScrollView, RefreshControl, Alert, TouchableOpacity } from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { COLORS } from '../constants/colors';
import { useXP } from '../contexts/XPContext';
import { TaskCard } from '../components/TaskCard';
import { BadgeCard } from '../components/BadgeCard';
import { Task, Badge } from '../lib/taskService';

export const TaskScreen: React.FC = () => {
  const {
    allTasks,
    userTaskStatus,
    allBadges,
    refreshTaskData,
    completeTask,
    isLoading
  } = useXP();

  const [selectedCategory, setSelectedCategory] = useState<string>('all');
  const [selectedTab, setSelectedTab] = useState<'tasks' | 'badges'>('tasks');

  // Screen focus'ta verileri yenile
  useEffect(() => {
    refreshTaskData();
  }, []);

  const handleRefresh = () => {
    refreshTaskData();
  };

  const handleTaskPress = async (task: Task) => {
    try {
      const result = await completeTask(task.id);
      
      if (result.success) {
        Alert.alert(
          'Görev Tamamlandı! 🎉',
          `${result.message}\n\n+${result.xp_awarded} XP kazandın!`,
          [{ text: 'Harika!' }]
        );
      } else {
        Alert.alert('Görev Zaten Tamamlandı', result.message);
      }
    } catch (error) {
      Alert.alert('Hata', 'Görev tamamlanamadı. Lütfen tekrar deneyin.');
    }
  };

  const handleCategorySelect = (category: string) => {
    setSelectedCategory(category);
  };

  const getFilteredTasks = () => {
    if (!allTasks || !userTaskStatus) return [];
    
    let filteredTasks = allTasks;
    
    // Kategori filtresi
    if (selectedCategory !== 'all') {
      filteredTasks = filteredTasks.filter(task => task.category === selectedCategory);
    }
    
    return filteredTasks;
  };

  const getTaskCompletionStatus = (taskId: string) => {
    if (!userTaskStatus) return false;
    
    const today = new Date().toISOString().split('T')[0];
    const thisWeek = new Date();
    thisWeek.setDate(thisWeek.getDate() - thisWeek.getDay());
    const weekStart = thisWeek.toISOString().split('T')[0];
    const thisMonth = new Date();
    const monthStart = new Date(thisMonth.getFullYear(), thisMonth.getMonth(), 1).toISOString().split('T')[0];
    
    return userTaskStatus.completed_tasks.some(ut => {
      if (ut.task_id === taskId) {
        const task = allTasks.find(t => t.id === taskId);
        if (!task) return false;
        
        switch (task.type) {
          case 'daily':
            return ut.completed_at.startsWith(today);
          case 'weekly':
            return ut.completed_at >= weekStart;
          case 'monthly':
            return ut.completed_at >= monthStart;
          default:
            return true; // once, repeatable
        }
      }
      return false;
    });
  };

  const getTaskProgress = (taskId: string) => {
    if (!userTaskStatus) return { progress: 0, maxProgress: 1 };
    
    const userTask = userTaskStatus.completed_tasks.find(ut => ut.task_id === taskId);
    if (!userTask) return { progress: 0, maxProgress: 1 };
    
    return {
      progress: userTask.progress,
      maxProgress: userTask.max_progress
    };
  };

  const getEarnedBadges = () => {
    if (!userTaskStatus || !allBadges) return [];
    
    const earnedBadgeIds = userTaskStatus.badges.map(b => b.id);
    return allBadges.filter(badge => earnedBadgeIds.includes(badge.id));
  };

  const getUnearnedBadges = () => {
    if (!userTaskStatus || !allBadges) return [];
    
    const earnedBadgeIds = userTaskStatus.badges.map(b => b.id);
    return allBadges.filter(badge => !earnedBadgeIds.includes(badge.id));
  };

  const getCategoryStats = () => {
    if (!allTasks || !userTaskStatus) return {};
    
    const stats: Record<string, { total: number; completed: number }> = {};
    
    allTasks.forEach(task => {
      if (!stats[task.category]) {
        stats[task.category] = { total: 0, completed: 0 };
      }
      stats[task.category].total++;
      
      if (getTaskCompletionStatus(task.id)) {
        stats[task.category].completed++;
      }
    });
    
    return stats;
  };

  const categoryStats = getCategoryStats();
  const filteredTasks = getFilteredTasks();
  const earnedBadges = getEarnedBadges();
  const unearnedBadges = getUnearnedBadges();

  return (
    <ScrollView
      style={styles.container}
      refreshControl={
        <RefreshControl
          refreshing={isLoading}
          onRefresh={handleRefresh}
          colors={[COLORS.primary]}
          tintColor={COLORS.primary}
        />
      }
      showsVerticalScrollIndicator={false}
    >
      {/* Header */}
      <View style={styles.header}>
        <View style={styles.headerContent}>
          <Ionicons name="checkmark-circle" size={32} color={COLORS.primary} />
          <Text style={styles.headerTitle}>Görevler & Rozetler</Text>
        </View>
        <Text style={styles.headerSubtitle}>
          Görevleri tamamla, rozetler kazan
        </Text>
      </View>

      {/* Tab Selector */}
      <View style={styles.tabContainer}>
        <TouchableOpacity
          style={[
            styles.tab,
            selectedTab === 'tasks' && styles.activeTab
          ]}
          onPress={() => setSelectedTab('tasks')}
        >
          <Ionicons 
            name="checkmark-circle" 
            size={20} 
            color={selectedTab === 'tasks' ? COLORS.primary : COLORS.textSecondary} 
          />
          <Text style={[
            styles.tabText,
            selectedTab === 'tasks' && styles.activeTabText
          ]}>
            Görevler
          </Text>
        </TouchableOpacity>
        
        <TouchableOpacity
          style={[
            styles.tab,
            selectedTab === 'badges' && styles.activeTab
          ]}
          onPress={() => setSelectedTab('badges')}
        >
          <Ionicons 
            name="trophy" 
            size={20} 
            color={selectedTab === 'badges' ? COLORS.primary : COLORS.textSecondary} 
          />
          <Text style={[
            styles.tabText,
            selectedTab === 'badges' && styles.activeTabText
          ]}>
            Rozetler
          </Text>
        </TouchableOpacity>
      </View>

      {selectedTab === 'tasks' ? (
        /* Tasks Tab */
        <View>
          {/* Category Selector */}
          <ScrollView 
            horizontal 
            showsHorizontalScrollIndicator={false}
            style={styles.categoryContainer}
            contentContainerStyle={styles.categoryContent}
          >
            <TouchableOpacity
              style={[
                styles.categoryChip,
                selectedCategory === 'all' && styles.activeCategoryChip
              ]}
              onPress={() => handleCategorySelect('all')}
            >
              <Text style={[
                styles.categoryChipText,
                selectedCategory === 'all' && styles.activeCategoryChipText
              ]}>
                Tümü
              </Text>
            </TouchableOpacity>
            
            {Object.keys(categoryStats).map(category => (
              <TouchableOpacity
                key={category}
                style={[
                  styles.categoryChip,
                  selectedCategory === category && styles.activeCategoryChip
                ]}
                onPress={() => handleCategorySelect(category)}
              >
                <Text style={[
                  styles.categoryChipText,
                  selectedCategory === category && styles.activeCategoryChipText
                ]}>
                  {category}
                </Text>
                <Text style={[
                  styles.categoryChipCount,
                  selectedCategory === category && styles.activeCategoryChipCount
                ]}>
                  {categoryStats[category].completed}/{categoryStats[category].total}
                </Text>
              </TouchableOpacity>
            ))}
          </ScrollView>

          {/* Tasks List */}
          <View style={styles.tasksContainer}>
            {filteredTasks.length === 0 ? (
              <View style={styles.emptyContainer}>
                <Ionicons name="checkmark-circle-outline" size={48} color={COLORS.textSecondary} />
                <Text style={styles.emptyTitle}>Görev Bulunamadı</Text>
                <Text style={styles.emptySubtitle}>
                  Bu kategoride henüz görev yok
                </Text>
              </View>
            ) : (
              filteredTasks.map(task => {
                const isCompleted = getTaskCompletionStatus(task.id);
                const { progress, maxProgress } = getTaskProgress(task.id);
                
                return (
                  <TaskCard
                    key={task.id}
                    task={task}
                    isCompleted={isCompleted}
                    onPress={() => handleTaskPress(task)}
                    progress={progress}
                    maxProgress={maxProgress}
                  />
                );
              })
            )}
          </View>
        </View>
      ) : (
        /* Badges Tab */
        <View>
          {/* Earned Badges */}
          <View style={styles.badgesSection}>
            <View style={styles.sectionHeader}>
              <Ionicons name="checkmark-circle" size={20} color={COLORS.success} />
              <Text style={styles.sectionTitle}>
                Kazanılan Rozetler ({earnedBadges.length})
              </Text>
            </View>
            
            {earnedBadges.length === 0 ? (
              <View style={styles.emptyContainer}>
                <Ionicons name="trophy-outline" size={48} color={COLORS.textSecondary} />
                <Text style={styles.emptyTitle}>Henüz Rozet Yok</Text>
                <Text style={styles.emptySubtitle}>
                  Görevleri tamamlayarak rozetler kazan
                </Text>
              </View>
            ) : (
              earnedBadges.map(badge => (
                <BadgeCard
                  key={badge.id}
                  badge={badge}
                  isEarned={true}
                  showDetails={true}
                />
              ))
            )}
          </View>

          {/* Available Badges */}
          <View style={styles.badgesSection}>
            <View style={styles.sectionHeader}>
              <Ionicons name="trophy-outline" size={20} color={COLORS.textSecondary} />
              <Text style={styles.sectionTitle}>
                Kazanılabilir Rozetler ({unearnedBadges.length})
              </Text>
            </View>
            
            {unearnedBadges.map(badge => (
              <BadgeCard
                key={badge.id}
                badge={badge}
                isEarned={false}
                showDetails={true}
              />
            ))}
          </View>
        </View>
      )}

      {/* Bottom Spacing */}
      <View style={styles.bottomSpacing} />
    </ScrollView>
  );
};

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: COLORS.background,
  },
  header: {
    backgroundColor: COLORS.surface,
    paddingHorizontal: 20,
    paddingTop: 20,
    paddingBottom: 24,
    marginBottom: 8,
  },
  headerContent: {
    flexDirection: 'row',
    alignItems: 'center',
    marginBottom: 8,
  },
  headerTitle: {
    fontSize: 24,
    fontWeight: 'bold',
    color: COLORS.textPrimary,
    marginLeft: 12,
  },
  headerSubtitle: {
    fontSize: 16,
    color: COLORS.textSecondary,
    marginLeft: 44,
  },
  tabContainer: {
    flexDirection: 'row',
    backgroundColor: COLORS.surface,
    marginHorizontal: 16,
    marginBottom: 16,
    borderRadius: 12,
    padding: 4,
  },
  tab: {
    flex: 1,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    paddingVertical: 12,
    paddingHorizontal: 16,
    borderRadius: 8,
  },
  activeTab: {
    backgroundColor: COLORS.primary,
  },
  tabText: {
    fontSize: 16,
    fontWeight: '600',
    color: COLORS.textSecondary,
    marginLeft: 8,
  },
  activeTabText: {
    color: COLORS.textPrimary,
  },
  categoryContainer: {
    marginBottom: 16,
  },
  categoryContent: {
    paddingHorizontal: 16,
  },
  categoryChip: {
    backgroundColor: COLORS.surface,
    paddingHorizontal: 16,
    paddingVertical: 8,
    borderRadius: 20,
    marginRight: 8,
    borderWidth: 1,
    borderColor: COLORS.surfaceVariant,
  },
  activeCategoryChip: {
    backgroundColor: COLORS.primary,
    borderColor: COLORS.primary,
  },
  categoryChipText: {
    fontSize: 14,
    fontWeight: '500',
    color: COLORS.textPrimary,
    textAlign: 'center',
  },
  activeCategoryChipText: {
    color: COLORS.textPrimary,
  },
  categoryChipCount: {
    fontSize: 12,
    color: COLORS.textSecondary,
    textAlign: 'center',
    marginTop: 2,
  },
  activeCategoryChipCount: {
    color: COLORS.textPrimary,
  },
  tasksContainer: {
    paddingHorizontal: 16,
  },
  badgesSection: {
    marginBottom: 24,
  },
  sectionHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: 20,
    marginBottom: 16,
  },
  sectionTitle: {
    fontSize: 18,
    fontWeight: '600',
    color: COLORS.textPrimary,
    marginLeft: 8,
  },
  emptyContainer: {
    alignItems: 'center',
    justifyContent: 'center',
    paddingVertical: 48,
    paddingHorizontal: 32,
  },
  emptyTitle: {
    fontSize: 18,
    fontWeight: '600',
    color: COLORS.textPrimary,
    marginTop: 16,
    marginBottom: 8,
  },
  emptySubtitle: {
    fontSize: 14,
    color: COLORS.textSecondary,
    textAlign: 'center',
    lineHeight: 20,
  },
  bottomSpacing: {
    height: 100,
  },
});
