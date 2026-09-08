import { Flashcard, FlashcardModel } from '../model/FlashcardModel'
import { SRCard, SRSession, SRDailyStats, SRScheduleModel } from '../model/SRSchedule'
import { StorageService } from './StorageService'
import {
  STORAGE_KEY_REVIEW_CARDS,
  SM2_DEFAULT_EASE_FACTOR,
  SM2_MIN_EASE_FACTOR,
  DAILY_NEW_CARD_LIMIT
} from '../common/constants'

interface TodayStats {
  due: number
  upcoming: number
  totalCards: number
  avgEaseFactor: number
}

export class SRScheduler {
  // 加载课程的所有闪卡
  static async loadCards(courseId: string): Promise<SRCard[]> {
    const raw = await StorageService.getPreference(STORAGE_KEY_REVIEW_CARDS, '[]')
    const allCards: SRCard[] = JSON.parse(raw) as SRCard[]
    const courseCards: SRCard[] = []
    for (let i = 0; i < allCards.length; i++) {
      if (allCards[i].courseId === courseId) {
        courseCards.push(allCards[i])
      }
    }
    return courseCards
  }

  // 加载全部闪卡
  static async loadAllCards(): Promise<SRCard[]> {
    const raw = await StorageService.getPreference(STORAGE_KEY_REVIEW_CARDS, '[]')
    return JSON.parse(raw) as SRCard[]
  }

  // 提交复习评分
  static async submitReview(card: SRCard, quality: number): Promise<SRCard> {
    const updated = FlashcardModel.updateAfterReview(card, quality) as SRCard
    // 保留 SR 特有字段
    updated.sourceType = card.sourceType
    updated.sourceId = card.sourceId
    updated.bloomLevel = card.bloomLevel
    updated.totalReviews = (card.totalReviews ?? 0) + 1
    if (quality >= 3) {
      updated.totalCorrect = (card.totalCorrect ?? 0) + 1
    } else {
      updated.totalCorrect = card.totalCorrect ?? 0
    }

    await SRScheduler.persistCard(updated)
    return updated
  }

  // 持久化单张卡片
  static async persistCard(card: SRCard): Promise<void> {
    const raw = await StorageService.getPreference(STORAGE_KEY_REVIEW_CARDS, '[]')
    const allCards: SRCard[] = JSON.parse(raw) as SRCard[]
    const idx = allCards.findIndex(c => c.id === card.id)
    if (idx >= 0) {
      allCards[idx] = card
    } else {
      allCards.push(card)
    }
    await StorageService.setPreference(STORAGE_KEY_REVIEW_CARDS, JSON.stringify(allCards))
  }

  // 批量持久化
  static async persistCards(cards: SRCard[]): Promise<void> {
    const raw = await StorageService.getPreference(STORAGE_KEY_REVIEW_CARDS, '[]')
    const allCards: SRCard[] = JSON.parse(raw) as SRCard[]
    for (let i = 0; i < cards.length; i++) {
      const idx = allCards.findIndex(c => c.id === cards[i].id)
      if (idx >= 0) {
        allCards[idx] = cards[i]
      } else {
        allCards.push(cards[i])
      }
    }
    await StorageService.setPreference(STORAGE_KEY_REVIEW_CARDS, JSON.stringify(allCards))
  }

  // 获取今日复习统计
  static async getTodayStats(courseId?: string): Promise<TodayStats> {
    const allCards = await SRScheduler.loadAllCards()
    const cards = courseId
      ? allCards.filter(c => c.courseId === courseId)
      : allCards

    const now = Date.now()
    const tomorrow = now + 24 * 60 * 60 * 1000
    let due = 0
    let upcoming = 0
    let sumEase = 0

    for (let i = 0; i < cards.length; i++) {
      if (cards[i].nextReviewAt <= now) {
        due++
      } else if (cards[i].nextReviewAt <= tomorrow) {
        upcoming++
      }
      sumEase += cards[i].easeFactor
    }

    const result: TodayStats = {
      due: due,
      upcoming: upcoming,
      totalCards: cards.length,
      avgEaseFactor: cards.length > 0 ? Math.round(sumEase / cards.length * 100) / 100 : SM2_DEFAULT_EASE_FACTOR
    }
    return result
  }

  // 检查是否可以添加新卡片
  static async canAddNewCards(): Promise<boolean> {
    const stats = await SRScheduler.getTodayStats()
    return stats.due < DAILY_NEW_CARD_LIMIT
  }

  // 删除卡片
  static async deleteCard(cardId: string): Promise<void> {
    const raw = await StorageService.getPreference(STORAGE_KEY_REVIEW_CARDS, '[]')
    const allCards: SRCard[] = JSON.parse(raw) as SRCard[]
    const filtered = allCards.filter(c => c.id !== cardId)
    await StorageService.setPreference(STORAGE_KEY_REVIEW_CARDS, JSON.stringify(filtered))
  }

  // 删除课程的所有卡片
  static async deleteCourseCards(courseId: string): Promise<void> {
    const raw = await StorageService.getPreference(STORAGE_KEY_REVIEW_CARDS, '[]')
    const allCards: SRCard[] = JSON.parse(raw) as SRCard[]
    const filtered = allCards.filter(c => c.courseId !== courseId)
    await StorageService.setPreference(STORAGE_KEY_REVIEW_CARDS, JSON.stringify(filtered))
  }
}
