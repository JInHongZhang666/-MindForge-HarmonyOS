import { Flashcard } from './FlashcardModel'

// SM-2 增强型闪卡 — 增加来源追踪和能力维度
export interface SRCard extends Flashcard {
  sourceType: string       // 'ai_graph' | 'ai_quiz_miss' | 'manual'
  sourceId: string         // 关联的图谱节点ID或测评题ID
  bloomLevel: number       // 关联的布鲁姆认知层级 0-5
  totalReviews: number     // 总复习次数
  totalCorrect: number     // 总正确次数 (quality >= 3)
}

// 每日复习统计
export interface SRDailyStats {
  date: string
  totalCards: number
  reviewedCount: number
  correctCount: number
  avgQuality: number
  studyMinutes: number
}

// 复习会话
export interface SRSession {
  id: string
  courseId: string
  cards: SRCard[]
  correctCount: number
  incorrectCount: number
  avgQuality: number
  startedAt: number
  completedAt: number
}

// 卡片生成请求
export interface SRGenerateRequest {
  courseId: string
  topic: string
  sourceType: string
  sourceId: string
  count: number
}

export class SRScheduleModel {
  static createSRCard(
    flashcard: Flashcard,
    sourceType: string,
    sourceId: string,
    bloomLevel: number = 0
  ): SRCard {
    const card: SRCard = {
      id: flashcard.id,
      courseId: flashcard.courseId,
      question: flashcard.question,
      answer: flashcard.answer,
      sourceDimension: flashcard.sourceDimension,
      easeFactor: flashcard.easeFactor,
      interval: flashcard.interval,
      repetitions: flashcard.repetitions,
      nextReviewAt: flashcard.nextReviewAt,
      lastReviewAt: flashcard.lastReviewAt,
      createdAt: flashcard.createdAt,
      sourceType: sourceType,
      sourceId: sourceId,
      bloomLevel: bloomLevel,
      totalReviews: 0,
      totalCorrect: 0
    }
    return card
  }

  static getDueCards(cards: SRCard[]): SRCard[] {
    const now = Date.now()
    const due: SRCard[] = []
    for (let i = 0; i < cards.length; i++) {
      if (cards[i].nextReviewAt <= now) {
        due.push(cards[i])
      }
    }
    due.sort((a, b) => a.nextReviewAt - b.nextReviewAt)
    return due
  }

  static getUpcomingCards(cards: SRCard[], days: number): SRCard[] {
    const now = Date.now()
    const future = now + days * 24 * 60 * 60 * 1000
    const upcoming: SRCard[] = []
    for (let i = 0; i < cards.length; i++) {
      if (cards[i].nextReviewAt > now && cards[i].nextReviewAt <= future) {
        upcoming.push(cards[i])
      }
    }
    upcoming.sort((a, b) => a.nextReviewAt - b.nextReviewAt)
    return upcoming
  }

  static computeSessionStats(session: SRSession): SRDailyStats {
    const elapsed = (session.completedAt - session.startedAt) / 60000
    const total = session.correctCount + session.incorrectCount
    const stats: SRDailyStats = {
      date: new Date(session.completedAt).toISOString().split('T')[0],
      totalCards: session.cards.length,
      reviewedCount: total,
      correctCount: session.correctCount,
      avgQuality: total > 0 ? Math.round(session.avgQuality / total * 10) / 10 : 0,
      studyMinutes: Math.round(elapsed)
    }
    return stats
  }

  static getSourceLabel(sourceType: string): string {
    switch (sourceType) {
      case 'ai_graph': return 'AI 图谱生成'
      case 'ai_quiz_miss': return 'AI 错题生成'
      case 'manual': return '手动创建'
      default: return '未知来源'
    }
  }
}
