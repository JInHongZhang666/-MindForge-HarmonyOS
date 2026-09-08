import { CourseModel } from './CourseModel'
import { Flashcard } from './FlashcardModel'
import { EvaluationReport, DimensionScore } from './EvaluationModel'
import { SRCard } from './SRSchedule'

export interface CourseHealth {
  courseId: string
  courseTitle: string
  healthScore: number
  lastReviewedAt: number
  decayRate: number
  warningLevel: string // 'healthy' | 'fading' | 'critical'
  dimensionHealth: number[]
}

export interface OverallHealth {
  overallScore: number
  dimensionScores: number[]
  totalCards: number
  dueCards: number
  reviewCompletionRate: number
  streak: number
  weakDimensions: string[]
}

interface DimTuple {
  name: string
  score: number
}

export class KnowledgeHealthModel {
  static readonly DECAY_RATE_PER_DAY = 1.5
  static readonly REVIEW_BOOST_AMOUNT = 25
  static readonly HEALTHY_THRESHOLD = 80
  static readonly FADING_THRESHOLD = 50

  static computeHealthForCourse(
    course: CourseModel,
    courseFlashcards: Flashcard[],
    courseReports: EvaluationReport[]
  ): CourseHealth {
    let lastReviewedAt = 0
    // 取最近复习时间（闪卡 + 报告 max）
    for (let i = 0; i < courseFlashcards.length; i++) {
      if (courseFlashcards[i].lastReviewAt > lastReviewedAt) {
        lastReviewedAt = courseFlashcards[i].lastReviewAt
      }
    }
    for (let i = 0; i < courseReports.length; i++) {
      if (courseReports[i].generatedAt > lastReviewedAt) {
        lastReviewedAt = courseReports[i].generatedAt
      }
    }
    if (lastReviewedAt === 0) {
      lastReviewedAt = course.lastAccessedAt
    }

    // 计算平均 easeFactor
    let avgEase = 2.5
    if (courseFlashcards.length > 0) {
      let sumEase = 0
      for (let i = 0; i < courseFlashcards.length; i++) {
        sumEase += courseFlashcards[i].easeFactor
      }
      avgEase = sumEase / courseFlashcards.length
    }

    // easeFactor 越高衰减越慢
    const decayRate = KnowledgeHealthModel.DECAY_RATE_PER_DAY * (3.0 - avgEase)
    const daysSinceReview = Math.max(0, (Date.now() - lastReviewedAt) / (24 * 60 * 60 * 1000))
    let healthScore = Math.round(100 - daysSinceReview * decayRate)

    // 最近有测评报告可提升底线
    if (courseReports.length > 0) {
      const latestReport = courseReports[0]
      healthScore = Math.max(healthScore, Math.round(latestReport.totalScore * 0.3))
    }

    healthScore = Math.max(5, Math.min(100, healthScore))

    let warningLevel = 'healthy'
    if (healthScore < KnowledgeHealthModel.FADING_THRESHOLD) {
      warningLevel = 'critical'
    } else if (healthScore < KnowledgeHealthModel.HEALTHY_THRESHOLD) {
      warningLevel = 'fading'
    }

    // 计算各布鲁姆维度的健康度
    const dimensionHealth = KnowledgeHealthModel.computeDimensionHealth(courseReports)
    for (let i = 0; i < dimensionHealth.length; i++) {
      dimensionHealth[i] = Math.max(5, Math.min(100, dimensionHealth[i]))
    }

    const result: CourseHealth = {
      courseId: course.id,
      courseTitle: course.title,
      healthScore: healthScore,
      lastReviewedAt: lastReviewedAt,
      decayRate: Math.round(decayRate * 10) / 10,
      warningLevel: warningLevel,
      dimensionHealth: dimensionHealth
    }
    return result
  }

  // 从测评报告计算6维健康度
  static computeDimensionHealth(reports: EvaluationReport[]): number[] {
    const dimScores: number[] = [0, 0, 0, 0, 0, 0]
    const dimCounts: number[] = [0, 0, 0, 0, 0, 0]

    for (let i = 0; i < reports.length; i++) {
      const ds = reports[i].dimensionScores
      for (let j = 0; j < ds.length; j++) {
        // dimensionScores 按 bloomLevel 排列
        const idx = Math.min(j, 5)
        dimScores[idx] += ds[j].score
        dimCounts[idx]++
      }
    }

    const result: number[] = []
    for (let i = 0; i < 6; i++) {
      if (dimCounts[i] > 0) {
        result.push(Math.round(dimScores[i] / dimCounts[i]))
      } else {
        result.push(0)
      }
    }
    return result
  }

  static boostHealth(health: CourseHealth): CourseHealth {
    const boosted: CourseHealth = {
      courseId: health.courseId,
      courseTitle: health.courseTitle,
      healthScore: Math.min(100, health.healthScore + KnowledgeHealthModel.REVIEW_BOOST_AMOUNT),
      lastReviewedAt: Date.now(),
      decayRate: health.decayRate,
      warningLevel: 'healthy',
      dimensionHealth: health.dimensionHealth
    }
    return boosted
  }

  static computeOverallHealth(healths: CourseHealth[]): number {
    if (healths.length === 0) return 0
    let sum = 0
    for (let i = 0; i < healths.length; i++) {
      sum += healths[i].healthScore
    }
    return Math.round(sum / healths.length)
  }

  // 综合健康度汇总（跨所有课程）
  static computeOverallHealthData(
    healths: CourseHealth[],
    srCards: SRCard[]
  ): OverallHealth {
    const overallScore = KnowledgeHealthModel.computeOverallHealth(healths)

    // 聚合6维分数
    const dimScores: number[] = [0, 0, 0, 0, 0, 0]
    let dimCount = 0
    for (let i = 0; i < healths.length; i++) {
      const dh = healths[i].dimensionHealth
      if (dh && dh.length === 6) {
        for (let j = 0; j < 6; j++) {
          dimScores[j] += dh[j]
        }
        dimCount++
      }
    }
    const avgDimScores: number[] = []
    for (let i = 0; i < 6; i++) {
      avgDimScores.push(dimCount > 0 ? Math.round(dimScores[i] / dimCount) : 0)
    }

    const now = Date.now()
    let dueCards = 0
    let totalCards = srCards.length
    for (let i = 0; i < srCards.length; i++) {
      if (srCards[i].nextReviewAt <= now) {
        dueCards++
      }
    }
    const reviewedCount = srCards.filter(c => c.totalReviews > 0).length
    const reviewCompletionRate = totalCards > 0 ? Math.round(reviewedCount / totalCards * 100) : 0

    // 识别薄弱维度（最低2个）
    const dimNames = ['记忆', '理解', '应用', '分析', '评价', '创造']
    const dimTuples: DimTuple[] = []
    for (let i = 0; i < 6; i++) {
      const dt: DimTuple = { name: dimNames[i], score: avgDimScores[i] }
      dimTuples.push(dt)
    }
    dimTuples.sort((a, b) => a.score - b.score)
    const weakDimensions = dimTuples
      .filter(d => d.score < 70)
      .slice(0, 2)
      .map(d => d.name)

    const result: OverallHealth = {
      overallScore: overallScore,
      dimensionScores: avgDimScores,
      totalCards: totalCards,
      dueCards: dueCards,
      reviewCompletionRate: reviewCompletionRate,
      streak: 0,
      weakDimensions: weakDimensions
    }
    return result
  }
}
