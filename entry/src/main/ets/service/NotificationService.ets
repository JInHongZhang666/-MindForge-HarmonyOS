import { StorageService } from './StorageService'
import { SRScheduler } from './SRScheduler'
import { DEFAULT_REVIEW_REMINDER_HOUR, REVIEW_STREAK_WARNING_DAYS } from '../common/constants'

export interface ReminderSettings {
  enabled: boolean
  hour: number
  minute: number
}

export class NotificationService {
  // 检查是否应该发送复习提醒
  static async shouldRemindToday(): Promise<boolean> {
    const settings = await NotificationService.getSettings()
    if (!settings.enabled) return false

    const stats = await SRScheduler.getTodayStats()
    if (stats.due === 0) return false

    // 检查今天是否已经提醒过
    const today = new Date().toISOString().split('T')[0]
    const lastReminderDate = await StorageService.getPreference('last_review_reminder_date', '')
    if (lastReminderDate === today) return false

    const now = new Date()
    const currentHour = now.getHours()
    if (currentHour < settings.hour) return false

    return true
  }

  // 获取提醒消息
  static async getReminderMessage(): Promise<string> {
    const stats = await SRScheduler.getTodayStats()
    if (stats.due === 0) return ''

    if (stats.due === 1) {
      return `你有 1 张闪卡待复习，花1分钟巩固一下吧`
    }
    return `你有 ${stats.due} 张闪卡待复习，别忘了今日巩固`
  }

  // 检查连续未复习天数
  static async getStreakWarningDays(): Promise<number> {
    const allCards = await SRScheduler.loadAllCards()
    if (allCards.length === 0) return 0

    const now = Date.now()
    let oldestDue = now
    for (let i = 0; i < allCards.length; i++) {
      if (allCards[i].nextReviewAt <= now && allCards[i].nextReviewAt < oldestDue) {
        oldestDue = allCards[i].nextReviewAt
      }
    }

    if (oldestDue === now) return 0
    const daysOverdue = Math.ceil((now - oldestDue) / (24 * 60 * 60 * 1000))
    return daysOverdue
  }

  // 检查是否需要发送衰退警告
  static async shouldWarnStreak(): Promise<boolean> {
    const days = await NotificationService.getStreakWarningDays()
    if (days < REVIEW_STREAK_WARNING_DAYS) return false

    const today = new Date().toISOString().split('T')[0]
    const lastWarnDate = await StorageService.getPreference('last_streak_warning_date', '')
    return lastWarnDate !== today
  }

  // 标记提醒已发送
  static async markReminderSent(): Promise<void> {
    const today = new Date().toISOString().split('T')[0]
    await StorageService.setPreference('last_review_reminder_date', today)
  }

  static async markStreakWarning(): Promise<void> {
    const today = new Date().toISOString().split('T')[0]
    await StorageService.setPreference('last_streak_warning_date', today)
  }

  // 获取/保存提醒设置
  static async getSettings(): Promise<ReminderSettings> {
    const raw = await StorageService.getPreference('reminder_settings', '{"enabled":true,"hour":9,"minute":0}')
    return JSON.parse(raw) as ReminderSettings
  }

  static async saveSettings(settings: ReminderSettings): Promise<void> {
    await StorageService.setPreference('reminder_settings', JSON.stringify(settings))
  }
}
