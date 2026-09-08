// 间隔重复记忆模型 — SM-2 算法
import { DimensionScore, AnswerComparison } from './EvaluationModel'

export interface Flashcard {
  id: string
  courseId: string
  question: string
  answer: string
  sourceDimension: string // 来自布鲁姆哪个层级
  easeFactor: number     // 简易度因子 (默认 2.5)
  interval: number       // 复习间隔 (天)
  repetitions: number    // 成功复习次数
  nextReviewAt: number   // 下次复习时间戳
  lastReviewAt: number
  createdAt: number
}

export interface ReviewSession {
  id: string
  courseId: string
  cards: Flashcard[]
  correctCount: number
  incorrectCount: number
  startedAt: number
  completedAt: number
}

export class FlashcardModel {
  static createCard(courseId: string, question: string, answer: string, dimension: string): Flashcard {
    return {
      id: `fc_${Date.now()}_${Math.random().toString(36).substring(2, 6)}`,
      courseId,
      question,
      answer,
      sourceDimension: dimension,
      easeFactor: 2.5,
      interval: 1,
      repetitions: 0,
      nextReviewAt: Date.now(),
      lastReviewAt: 0,
      createdAt: Date.now()
    }
  }

  // SM-2 算法：根据评分更新卡片参数
  // quality: 0=完全忘记 1=勉强记得 2=需要回忆 3=有些犹豫 4=顺利 5=完美
  static updateAfterReview(card: Flashcard, quality: number): Flashcard {
    const next: Flashcard = {
      id: card.id,
      courseId: card.courseId,
      question: card.question,
      answer: card.answer,
      sourceDimension: card.sourceDimension,
      easeFactor: card.easeFactor,
      interval: card.interval,
      repetitions: card.repetitions,
      nextReviewAt: card.nextReviewAt,
      lastReviewAt: card.lastReviewAt,
      createdAt: card.createdAt
    }

    if (quality < 3) {
      // 失败：重置间隔
      next.repetitions = 0
      next.interval = 1
    } else {
      // 成功：按 SM-2 公式计算新间隔
      if (next.repetitions === 0) {
        next.interval = 1
      } else if (next.repetitions === 1) {
        next.interval = 6
      } else {
        next.interval = Math.round(next.interval * next.easeFactor)
      }
      next.repetitions++
    }

    // 更新简易度因子
    next.easeFactor = Math.max(1.3,
      next.easeFactor + (0.1 - (5 - quality) * (0.08 + (5 - quality) * 0.02))
    )

    next.nextReviewAt = Date.now() + next.interval * 24 * 60 * 60 * 1000
    next.lastReviewAt = Date.now()

    return next
  }

  // 获取今日需要复习的卡片
  static getDueCards(cards: Flashcard[]): Flashcard[] {
    const now = Date.now()
    return cards
      .filter(c => c.nextReviewAt <= now)
      .sort((a, b) => a.nextReviewAt - b.nextReviewAt)
  }

  // 从评价报告生成闪卡 — 提取薄弱维度
  static generateFromWeaknesses(
    courseId: string,
    dimensionScores: DimensionScore[],
    comparisons: AnswerComparison[]
  ): Flashcard[] {
    const cards: Flashcard[] = []
    for (const dim of dimensionScores) {
      if (dim.score < 70) {
        const relatedComp = comparisons.find(c =>
          c.questionText.includes(dim.dimension) ||
          dim.dimension.includes(c.questionText.slice(0, 4))
        )
        const question = relatedComp?.questionText ?? `${dim.dimension}核心要点`
        const answer = relatedComp?.aiReferenceAnswer ?? dim.description
        cards.push(FlashcardModel.createCard(courseId, question, answer, dim.dimension))
      }
    }
    return cards
  }
}
