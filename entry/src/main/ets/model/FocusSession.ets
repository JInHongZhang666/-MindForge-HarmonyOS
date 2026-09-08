export interface FocusSessionRecord {
  id: string
  courseId: string
  type: string // 'focus' | 'break'
  startedAt: number
  completedAt: number
  targetMinutes: number
  actualMinutes: number
  completed: boolean
}

export class FocusSessionModel {
  static create(courseId: string, type: string, targetMinutes: number): FocusSessionRecord {
    const result: FocusSessionRecord = {
      id: `focus_${Date.now()}_${Math.random().toString(36).substring(2, 6)}`,
      courseId: courseId,
      type: type,
      startedAt: Date.now(),
      completedAt: 0,
      targetMinutes: targetMinutes,
      actualMinutes: 0,
      completed: false
    }
    return result
  }

  static complete(session: FocusSessionRecord): FocusSessionRecord {
    const now = Date.now()
    const completed: FocusSessionRecord = {
      id: session.id,
      courseId: session.courseId,
      type: session.type,
      startedAt: session.startedAt,
      completedAt: now,
      targetMinutes: session.targetMinutes,
      actualMinutes: Math.round((now - session.startedAt) / 60000),
      completed: true
    }
    return completed
  }

  static getTodayFocusMinutes(sessions: FocusSessionRecord[]): number {
    const todayStart = new Date()
    todayStart.setHours(0, 0, 0, 0)
    const ts = todayStart.getTime()
    let total = 0
    for (let i = 0; i < sessions.length; i++) {
      if (sessions[i].completed && sessions[i].startedAt >= ts && sessions[i].type === 'focus') {
        total += sessions[i].actualMinutes
      }
    }
    return total
  }

  static getSessionCount(sessions: FocusSessionRecord[]): number {
    let count = 0
    for (let i = 0; i < sessions.length; i++) {
      if (sessions[i].completed && sessions[i].type === 'focus') {
        count++
      }
    }
    return count
  }
}
