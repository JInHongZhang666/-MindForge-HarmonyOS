// ═══════════════════════════════════════════
// GamificationService — 成就系统 & 游戏化引擎
// ═══════════════════════════════════════════
import { Achievement, ALL_ACHIEVEMENTS, AchievementRegistry, AchievementCategory } from '../model/AchievementModel'
import { StorageService } from './StorageService'
import { HapticService } from './HapticService'

const TAG = 'GamificationService'
const STORAGE_KEY_ACHIEVEMENTS = 'mindforge_achievements'
const STORAGE_KEY_SPARKS = 'mindforge_sparks'

export interface AchievementUnlockEvent {
  achievement: Achievement
  isNew: boolean
}

export class GamificationService {
  private static registry: AchievementRegistry = { achievements: [], totalUnlocked: 0, lastUnlockedId: null, lastUnlockedAt: null }
  private static sparks: number = 0
  private static initialized: boolean = false

  static async init(): Promise<void> {
    if (GamificationService.initialized) return
    try {
      const raw = await StorageService.getPreference(STORAGE_KEY_ACHIEVEMENTS, '{}')
      const saved = JSON.parse(raw) as AchievementRegistry
      if (saved.achievements && saved.achievements.length > 0) {
        // 合并已有成就与全量成就列表
        GamificationService.registry = saved
        GamificationService.mergeNewAchievements()
      } else {
        GamificationService.registry = {
          achievements: ALL_ACHIEVEMENTS.map(a => GamificationService.copyAchievement(a)),
          totalUnlocked: 0,
          lastUnlockedId: null,
          lastUnlockedAt: null
        }
      }
      const sparksRaw = await StorageService.getPreference(STORAGE_KEY_SPARKS, '0')
      GamificationService.sparks = parseInt(sparksRaw) || 0
      GamificationService.initialized = true
    } catch (_) {
      GamificationService.registry = {
        achievements: ALL_ACHIEVEMENTS.map(a => GamificationService.copyAchievement(a)),
        totalUnlocked: 0,
        lastUnlockedId: null,
        lastUnlockedAt: null
      }
      GamificationService.sparks = 0
      GamificationService.initialized = true
    }
  }

  // 合并新增成就（升级后出现的新成就）
  private static mergeNewAchievements(): void {
    const existingIds = GamificationService.registry.achievements.map(a => a.id)
    for (const newA of ALL_ACHIEVEMENTS) {
      if (existingIds.indexOf(newA.id) === -1) {
        GamificationService.registry.achievements.push(GamificationService.copyAchievement(newA))
      }
    }
  }

  // ═══ 进度更新 ═══

  static async updateProgress(achievementId: string, progress: number): Promise<AchievementUnlockEvent | null> {
    await GamificationService.init()
    const ach = GamificationService.registry.achievements.find(a => a.id === achievementId)
    if (!ach) return null
    if (ach.unlockedAt) return null // 已解锁

    ach.progress = Math.max(ach.progress, Math.min(progress, ach.target))

    if (ach.progress >= ach.target) {
      ach.unlockedAt = Date.now()
      ach.progress = ach.target
      GamificationService.registry.totalUnlocked++
      GamificationService.registry.lastUnlockedId = ach.id
      GamificationService.registry.lastUnlockedAt = ach.unlockedAt

      // 奖励"思维火花"
      const sparkReward = GamificationService.getSparkReward(ach)
      GamificationService.sparks += sparkReward

      HapticService.success()
      await GamificationService.persist()

      return { achievement: ach, isNew: true }
    }

    await GamificationService.persist()
    return null
  }

  // ═══ 便捷更新方法 ═══

  static async onStreakChange(streak: number): Promise<AchievementUnlockEvent | null> {
    let result: AchievementUnlockEvent | null = null
    if (streak >= 3) result = await GamificationService.updateProgress('streak_3', streak)
    if (streak >= 7) {
      const r = await GamificationService.updateProgress('streak_7', streak)
      if (r) result = r
    }
    if (streak >= 30) {
      const r = await GamificationService.updateProgress('streak_30', streak)
      if (r) result = r
    }
    return result
  }

  static async onQuizCompleted(dimensionScores: number[], pasteDetected: boolean): Promise<AchievementUnlockEvent | null> {
    let result: AchievementUnlockEvent | null = null

    // 首次测评
    result = await GamificationService.updateProgress('quiz_first', 1)

    // 六维满检查
    const allAbove80 = dimensionScores.every(s => s >= 80)
    const allAbove90 = dimensionScores.every(s => s >= 90)

    if (allAbove90) result = await GamificationService.updateProgress('bloom_all_90', 6)
    else if (allAbove80) result = await GamificationService.updateProgress('bloom_all_80', 6)

    // 零粘贴
    if (!pasteDetected) {
      const ach = GamificationService.registry.achievements.find(a => a.id === 'no_paste_3')
      const current = (ach?.progress ?? 0) + 1
      const r = await GamificationService.updateProgress('no_paste_3', current)
      if (r) result = r
      if (current >= 10) {
        const r2 = await GamificationService.updateProgress('no_paste_10', current)
        if (r2) result = r2
      }
    }

    return result
  }

  static async onCourseCompleted(courseCount: number): Promise<AchievementUnlockEvent | null> {
    return await GamificationService.updateProgress('courses_5', courseCount)
  }

  static async onGraphNodesAdded(totalNodes: number): Promise<AchievementUnlockEvent | null> {
    return await GamificationService.updateProgress('graph_nodes_20', totalNodes)
  }

  static async onFocusSessionCompleted(sessionCount: number, longestMin: number): Promise<AchievementUnlockEvent | null> {
    let result: AchievementUnlockEvent | null = null
    result = await GamificationService.updateProgress('focus_10', sessionCount)
    if (longestMin >= 60) {
      const r = await GamificationService.updateProgress('focus_60min', 1)
      if (r) result = r
    }
    return result
  }

  static async onDebateJoined(count: number): Promise<AchievementUnlockEvent | null> {
    let result: AchievementUnlockEvent | null = null
    result = await GamificationService.updateProgress('first_debate', count)
    if (count >= 5) {
      const r = await GamificationService.updateProgress('debate_5', count)
      if (r) result = r
    }
    return result
  }

  // ═══ 查询 ═══

  static getAchievements(): Achievement[] {
    return GamificationService.registry.achievements
  }

  static getUnlockedCount(): number {
    return GamificationService.registry.totalUnlocked
  }

  static getTotalCount(): number {
    return GamificationService.registry.achievements.length
  }

  static getSparks(): number {
    return GamificationService.sparks
  }

  static addSparks(amount: number): void {
    GamificationService.sparks += amount
  }

  static getAchievementsByCategory(cat: AchievementCategory): Achievement[] {
    return GamificationService.registry.achievements.filter(a => a.category === cat)
  }

  // ═══ 内部方法 ═══

  private static copyAchievement(a: Achievement): Achievement {
    return {
      id: a.id,
      name: a.name,
      description: a.description,
      icon: a.icon,
      category: a.category,
      rarity: a.rarity,
      unlockedAt: a.unlockedAt,
      progress: a.progress,
      target: a.target,
      progressLabel: a.progressLabel
    }
  }

  private static getSparkReward(ach: Achievement): number {
    switch (ach.rarity) {
      case 'common': return 10
      case 'rare': return 30
      case 'epic': return 80
      case 'legendary': return 200
      default: return 10
    }
  }

  private static async persist(): Promise<void> {
    await StorageService.setPreference(STORAGE_KEY_ACHIEVEMENTS, JSON.stringify(GamificationService.registry))
    await StorageService.setPreference(STORAGE_KEY_SPARKS, GamificationService.sparks.toString())
  }
}
