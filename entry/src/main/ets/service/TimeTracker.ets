import { preferences } from '@kit.ArkData'

const TRACKER_PREF = 'mindforge_timetracker'

interface SessionRecord {
  courseId: string
  durationMs: number
  startTime: number
  endTime: number
}

interface FocusSession {
  id: string
  startedAt: number
  targetMinutes: number
  completed: boolean
  endedAt?: number
}

export interface DailyTimeData {
  date: string
  minutes: number
}

export interface CourseTimeData {
  courseId: string
  minutes: number
}

// 学习时长追踪服务 — 真实采集行为数据
export class TimeTracker {
  private static dataPref: preferences.Preferences | null = null
  private static currentTopic: string = ''
  private static sessionStart: number = 0
  private static totalToday: number = 0

  static async init(context: Context): Promise<void> {
    TimeTracker.dataPref = await preferences.getPreferences(context, TRACKER_PREF)
    const today = TimeTracker.dateKey()
    TimeTracker.totalToday = await TimeTracker.dataPref?.get(today, 0) as number
  }

  static startSession(courseId: string): void {
    if (TimeTracker.sessionStart > 0) {
      TimeTracker.endSession()
    }
    TimeTracker.currentTopic = courseId
    TimeTracker.sessionStart = Date.now()
  }

  static async endSession(): Promise<number> {
    if (TimeTracker.sessionStart === 0) {
      return 0
    }
    const duration = Date.now() - TimeTracker.sessionStart
    TimeTracker.sessionStart = 0
    TimeTracker.totalToday += duration

    const today = TimeTracker.dateKey()
    await TimeTracker.dataPref?.put(today, TimeTracker.totalToday)
    await TimeTracker.dataPref?.flush()

    const sessionsKey = `sessions_${today}`
    const existing = await TimeTracker.dataPref?.get(sessionsKey, '[]') as string
    const sessions: SessionRecord[] = JSON.parse(existing) as SessionRecord[]
    const record: SessionRecord = {
      courseId: TimeTracker.currentTopic,
      durationMs: duration,
      startTime: Date.now() - duration,
      endTime: Date.now()
    }
    sessions.push(record)
    await TimeTracker.dataPref?.put(sessionsKey, JSON.stringify(sessions))
    await TimeTracker.dataPref?.flush()

    return duration
  }

  static async getTodayMinutes(): Promise<number> {
    const today = TimeTracker.dateKey()
    const ms = await TimeTracker.dataPref?.get(today, 0) as number
    return Math.round((ms + TimeTracker.sessionElapsed()) / 60000)
  }

  static async getWeekMinutes(): Promise<number> {
    let total = 0
    for (let i = 0; i < 7; i++) {
      const d = new Date()
      d.setDate(d.getDate() - i)
      const key = `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`
      total += await TimeTracker.dataPref?.get(key, 0) as number
    }
    return Math.round((total + TimeTracker.sessionElapsed()) / 60000)
  }

  static async getDailyData(days: number = 7): Promise<DailyTimeData[]> {
    const result: DailyTimeData[] = []
    for (let i = days - 1; i >= 0; i--) {
      const d = new Date()
      d.setDate(d.getDate() - i)
      const key = `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`
      const ms = await TimeTracker.dataPref?.get(key, 0) as number
      const entry: DailyTimeData = {
        date: `${d.getMonth() + 1}/${d.getDate()}`,
        minutes: Math.round(ms / 60000)
      }
      result.push(entry)
    }
    if (result.length > 0) {
      const last = result[result.length - 1]
      if (TimeTracker.sessionStart > 0) {
        last.minutes = Math.round((TimeTracker.totalToday + TimeTracker.sessionElapsed()) / 60000)
      }
    }
    return result
  }

  static async getCourseRanking(): Promise<CourseTimeData[]> {
    const today = TimeTracker.dateKey()
    const sessionsKey = `sessions_${today}`
    const existing = await TimeTracker.dataPref?.get(sessionsKey, '[]') as string
    const sessions: SessionRecord[] = JSON.parse(existing) as SessionRecord[]
    const map: Record<string, number> = {}
    sessions.forEach((s: SessionRecord) => {
      map[s.courseId] = (map[s.courseId] ?? 0) + s.durationMs
    })
    const entries = Object.entries(map)
    entries.sort((a, b) => b[1] - a[1])
    const top = entries.slice(0, 10)
    const result: CourseTimeData[] = top.map((entry) => {
      const id = entry[0]
      const ms = entry[1]
      const item: CourseTimeData = { courseId: id, minutes: Math.round(ms / 60000) }
      return item
    })
    return result
  }

  private static sessionElapsed(): number {
    if (TimeTracker.sessionStart === 0) {
      return 0
    }
    return Date.now() - TimeTracker.sessionStart
  }

  // ── 专注会话 ──
  static async beginFocusSession(minutes: number): Promise<void> {
    const session: FocusSession = {
      id: `focus_${Date.now()}`,
      startedAt: Date.now(),
      targetMinutes: minutes,
      completed: false
    }
    const sessions = await TimeTracker.loadFocusSessions()
    sessions.push(session)
    await TimeTracker.saveFocusSessions(sessions)
  }

  static async endFocusSession(completed: boolean): Promise<void> {
    const sessions = await TimeTracker.loadFocusSessions()
    if (sessions.length > 0) {
      const last = sessions[sessions.length - 1]
      if (!last.completed) {
        last.completed = completed
        last.endedAt = Date.now()
      }
    }
    await TimeTracker.saveFocusSessions(sessions)
  }

  static async updateFocusSession(sessionId: string, completed: boolean): Promise<void> {
    const sessions = await TimeTracker.loadFocusSessions()
    for (let i = 0; i < sessions.length; i++) {
      if (sessions[i].id === sessionId) {
        sessions[i].completed = completed
        sessions[i].endedAt = Date.now()
        break
      }
    }
    await TimeTracker.saveFocusSessions(sessions)
  }

  static async getTodayFocusCount(): Promise<number> {
    const sessions = await TimeTracker.loadFocusSessions()
    const today = TimeTracker.dateKey()
    let count = 0
    for (let i = 0; i < sessions.length; i++) {
      const s = sessions[i]
      const d = new Date(s.startedAt)
      const key = `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`
      if (key === today && s.completed) {
        count++
      }
    }
    return count
  }

  private static async loadFocusSessions(): Promise<FocusSession[]> {
    if (!TimeTracker.dataPref) return []
    try {
      const raw = await TimeTracker.dataPref.get('mindforge_focus_sessions', '[]') as string
      return JSON.parse(raw) as FocusSession[]
    } catch (_) {
      return []
    }
  }

  private static async saveFocusSessions(sessions: FocusSession[]): Promise<void> {
    if (!TimeTracker.dataPref) return
    try {
      await TimeTracker.dataPref.put('mindforge_focus_sessions', JSON.stringify(sessions))
      await TimeTracker.dataPref.flush()
    } catch (_) {
      return
    }
  }

  private static dateKey(): string {
    const d = new Date()
    return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`
  }
}
