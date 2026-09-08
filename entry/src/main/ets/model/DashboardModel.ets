import { CourseModel } from './CourseModel'
import { DailyTimeData } from '../service/TimeTracker'
import { EvaluationReport, DimensionScore } from './EvaluationModel'
import { Flashcard } from './FlashcardModel'
import { KnowledgeHealthModel, CourseHealth } from './KnowledgeHealth'
import { SRCard } from './SRSchedule'
import { BLOOM_LEVELS } from '../common/constants'

export interface DailyGoal {
  dailyMinutesTarget: number
  weeklyCoursesTarget: number
}

export interface StreakData {
  currentStreak: number
  longestStreak: number
  lastActiveDate: string
}

export interface DashboardData {
  todayMinutes: number
  pendingReviews: number
  streak: number
  goalProgress: number
  activeCourseCount: number
  lastActiveCourse: CourseModel | null
  recommendedTask: string
  weekCompletedCourses: number
  // v3.0 新增
  knowledgeHealth: number
  dimensionScores: number[]
  weekTrend: number[]
  reviewCompletionRate: number
  totalStudyMinutes: number
  weakDimensions: string[]
  recommendedAction: string
}

export class DashboardModel {
  static computeGoalProgress(todayMinutes: number, goal: number): number {
    if (goal <= 0) return 0
    return Math.min(1, todayMinutes / goal)
  }

  static computeStreak(dailyData: DailyTimeData[], goalMinutes: number): StreakData {
    let currentStreak = 0
    let longestStreak = 0
    let streakCount = 0
    const sorted = dailyData.slice().sort((a, b) => b.date.localeCompare(a.date))
    for (let i = 0; i < sorted.length; i++) {
      if (sorted[i].minutes >= goalMinutes) {
        streakCount++
        if (streakCount > longestStreak) {
          longestStreak = streakCount
        }
      } else {
        break
      }
    }
    currentStreak = streakCount
    const lastActiveDate = sorted.length > 0 ? sorted[0].date : ''
    const result: StreakData = {
      currentStreak: currentStreak,
      longestStreak: longestStreak,
      lastActiveDate: lastActiveDate
    }
    return result
  }

  static buildDashboard(
    courses: CourseModel[],
    todayMinutes: number,
    flashcards: Flashcard[],
    reports: EvaluationReport[],
    dailyData: DailyTimeData[],
    goalMinutes: number,
    courseHealths: CourseHealth[] = [],
    srCards: SRCard[] = []
  ): DashboardData {
    const now = Date.now()
    let pendingReviews = 0
    for (let i = 0; i < flashcards.length; i++) {
      if (flashcards[i].nextReviewAt <= now) {
        pendingReviews++
      }
    }

    const streakData = DashboardModel.computeStreak(dailyData, goalMinutes)
    let lastActiveCourse: CourseModel | null = null
    let maxAccess = 0
    for (let i = 0; i < courses.length; i++) {
      const c = courses[i]
      if (c.lastAccessedAt > maxAccess) {
        maxAccess = c.lastAccessedAt
        lastActiveCourse = c
      }
    }

    const activeCount = courses.filter(c => c.status === 1 || c.status === 0).length
    const completedCount = courses.filter(c => c.progress >= 100).length

    const recommendedTask = DashboardModel.generateRecommendedTask(reports)

    // v3.0: 知识健康度
    const overallHealth = KnowledgeHealthModel.computeOverallHealthData(courseHealths, srCards)
    const knowledgeHealth = overallHealth.overallScore
    const dimensionScores = overallHealth.dimensionScores.length === 6
      ? overallHealth.dimensionScores
      : [0, 0, 0, 0, 0, 0]
    const reviewCompletionRate = overallHealth.reviewCompletionRate

    // 近7天趋势
    const weekTrend = DashboardModel.buildWeekTrend(dailyData)

    // 总学习时长
    let totalStudyMinutes = 0
    for (let i = 0; i < dailyData.length; i++) {
      totalStudyMinutes += dailyData[i].minutes
    }

    const recommendedAction = DashboardModel.generateAction(
      overallHealth.weakDimensions, pendingReviews, todayMinutes
    )

    const result: DashboardData = {
      todayMinutes: todayMinutes,
      pendingReviews: pendingReviews,
      streak: streakData.currentStreak,
      goalProgress: DashboardModel.computeGoalProgress(todayMinutes, goalMinutes),
      activeCourseCount: activeCount,
      lastActiveCourse: lastActiveCourse,
      recommendedTask: recommendedTask,
      weekCompletedCourses: completedCount,
      knowledgeHealth: knowledgeHealth,
      dimensionScores: dimensionScores,
      weekTrend: weekTrend,
      reviewCompletionRate: reviewCompletionRate,
      totalStudyMinutes: totalStudyMinutes,
      weakDimensions: overallHealth.weakDimensions,
      recommendedAction: recommendedAction
    }
    return result
  }

  static buildWeekTrend(dailyData: DailyTimeData[]): number[] {
    const trend: number[] = [0, 0, 0, 0, 0, 0, 0]
    const now = new Date()
    for (let i = 6; i >= 0; i--) {
      const d = new Date(now.getFullYear(), now.getMonth(), now.getDate() - (6 - i))
      const dateStr = `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`
      for (let j = 0; j < dailyData.length; j++) {
        if (dailyData[j].date === dateStr) {
          trend[i] = dailyData[j].minutes
          break
        }
      }
    }
    return trend
  }

  static generateAction(weakDimensions: string[], pendingReviews: number, todayMinutes: number): string {
    if (pendingReviews > 0) {
      return `你有 ${pendingReviews} 张闪卡待复习，开始今日巩固吧`
    }
    if (weakDimensions.length > 0) {
      return `"${weakDimensions.join('" 和 "')}" 维度偏低，建议回顾Q2争议分析加深理解`
    }
    if (todayMinutes < 10) {
      return '今天还没开始学习，选择一个课程开启三问之旅吧'
    }
    return '继续保持！你的知识体系正在稳步巩固中'
  }

  static generateRecommendedTask(reports: EvaluationReport[]): string {
    if (reports.length === 0) {
      return '创建你的第一个课程，开启三问学习之旅'
    }
    const latest = reports[0]
    let weakestDim: DimensionScore | null = null
    let minScore = 100
    for (let i = 0; i < latest.dimensionScores.length; i++) {
      const d = latest.dimensionScores[i]
      if (d.score < minScore) {
        minScore = d.score
        weakestDim = d
      }
    }
    if (weakestDim && weakestDim.score < 70) {
      return `加强「${weakestDim.dimension}」维度（当前${weakestDim.score}分）— 建议回顾相关知识点`
    }
    return '继续学习新课程，拓宽知识领域'
  }

  static createDefaultGoal(): DailyGoal {
    const result: DailyGoal = {
      dailyMinutesTarget: 30,
      weeklyCoursesTarget: 3
    }
    return result
  }
}
