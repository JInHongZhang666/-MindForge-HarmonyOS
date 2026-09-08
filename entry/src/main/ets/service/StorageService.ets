import { preferences } from '@kit.ArkData'
import { CourseModel } from '../model/CourseModel'
import { ChatSession } from '../model/ChatRecord'
import { EvaluationReport } from '../model/EvaluationModel'
import { LearningNote } from '../model/NoteModel'
import { DailyGoal } from '../model/DashboardModel'
import { LearningGoal } from '../model/LearningPlan'
import { STORAGE_KEYS, STORAGE_KEY_FOCUS_TIMER_STATE, STORAGE_KEY_USER_LOGGED_IN } from '../common/constants'
import { UserProfile } from '../model/UserModel'

const PREF_NAME = 'mindforge_store'

export class StorageService {
  private static dataPref: preferences.Preferences | null = null

  static async init(context: Context): Promise<void> {
    try {
      StorageService.dataPref = await preferences.getPreferences(context, PREF_NAME)
    } catch (_) {
      StorageService.dataPref = null
    }
  }

  static async saveCourses(courses: CourseModel[]): Promise<void> {
    const pref = StorageService.dataPref
    if (!pref) return
    try {
      const json = JSON.stringify(courses)
      await pref.put(STORAGE_KEYS.COURSES, json)
      await pref.flush()
    } catch (_) {
      return
    }
  }

  static async loadCourses(): Promise<CourseModel[]> {
    const pref = StorageService.dataPref
    if (!pref) return []
    try {
      const json = (await pref.get(STORAGE_KEYS.COURSES, '[]')) as string
      return JSON.parse(json) as CourseModel[]
    } catch (_) {
      return []
    }
  }

  static async getCourseById(id: string): Promise<CourseModel | null> {
    const courses = await StorageService.loadCourses()
    return courses.find(c => c.id === id) ?? null
  }

  static async addCourse(course: CourseModel): Promise<void> {
    const courses = await StorageService.loadCourses()
    courses.unshift(course)
    await StorageService.saveCourses(courses)
  }

  static async updateCourse(course: CourseModel): Promise<void> {
    const courses = await StorageService.loadCourses()
    const idx = courses.findIndex(c => c.id === course.id)
    if (idx >= 0) {
      courses[idx] = course
      await StorageService.saveCourses(courses)
    }
  }

  static async deleteCourse(id: string): Promise<void> {
    const courses = await StorageService.loadCourses()
    const filtered = courses.filter(c => c.id !== id)
    await StorageService.saveCourses(filtered)
  }

  static async saveChatSessions(sessions: ChatSession[]): Promise<void> {
    const pref = StorageService.dataPref
    if (!pref) return
    try {
      const json = JSON.stringify(sessions)
      await pref.put(STORAGE_KEYS.CHAT_RECORDS, json)
      await pref.flush()
    } catch (_) {
      return
    }
  }

  static async loadChatSessions(): Promise<ChatSession[]> {
    const pref = StorageService.dataPref
    if (!pref) return []
    try {
      const json = (await pref.get(STORAGE_KEYS.CHAT_RECORDS, '[]')) as string
      return JSON.parse(json) as ChatSession[]
    } catch (_) {
      return []
    }
  }

  static async addChatSession(session: ChatSession): Promise<void> {
    const sessions = await StorageService.loadChatSessions()
    sessions.push(session)
    await StorageService.saveChatSessions(sessions)
  }

  static async saveReports(reports: EvaluationReport[]): Promise<void> {
    const pref = StorageService.dataPref
    if (!pref) return
    try {
      const json = JSON.stringify(reports)
      await pref.put(STORAGE_KEYS.EVALUATIONS, json)
      await pref.flush()
    } catch (_) {
      return
    }
  }

  static async loadReports(): Promise<EvaluationReport[]> {
    const pref = StorageService.dataPref
    if (!pref) return []
    try {
      const json = (await pref.get(STORAGE_KEYS.EVALUATIONS, '[]')) as string
      return JSON.parse(json) as EvaluationReport[]
    } catch (_) {
      return []
    }
  }

  static async addReport(report: EvaluationReport): Promise<void> {
    const reports = await StorageService.loadReports()
    reports.unshift(report)
    await StorageService.saveReports(reports)
  }

  static async saveUserProfile(profile: Record<string, string>): Promise<void> {
    const pref = StorageService.dataPref
    if (!pref) return
    try {
      await pref.put(STORAGE_KEYS.USER_PROFILE, JSON.stringify(profile))
      await pref.flush()
    } catch (_) {
      return
    }
  }

  // ── 用户信息持久化（增强版） ──
  static async loadUserProfile(): Promise<UserProfile | null> {
    const pref = StorageService.dataPref
    if (!pref) return null
    try {
      const json = await pref.get(STORAGE_KEYS.USER_PROFILE, '') as string
      if (!json) return null
      return JSON.parse(json) as UserProfile
    } catch (_) {
      return null
    }
  }

  static async saveUser(user: UserProfile): Promise<void> {
    const pref = StorageService.dataPref
    if (!pref) return
    try {
      await pref.put(STORAGE_KEYS.USER_PROFILE, JSON.stringify(user))
      await pref.put(STORAGE_KEY_USER_LOGGED_IN, '1')
      await pref.flush()
    } catch (_) {
      return
    }
  }

  static async updateUser(user: UserProfile): Promise<void> {
    await StorageService.saveUser(user)
  }

  static async isUserLoggedIn(): Promise<boolean> {
    const val = await StorageService.getPreference(STORAGE_KEY_USER_LOGGED_IN, '0')
    return val === '1'
  }

  static async getPreference(key: string, defaultValue: string = ''): Promise<string> {
    const pref = StorageService.dataPref
    if (!pref) return defaultValue
    try {
      return await pref.get(key, defaultValue) as string
    } catch (_) {
      return defaultValue
    }
  }

  static async setPreference(key: string, value: string): Promise<void> {
    const pref = StorageService.dataPref
    if (!pref) return
    try {
      await pref.put(key, value)
      await pref.flush()
    } catch (_) {
      return
    }
  }

  static async saveApiKey(key: string): Promise<void> {
    const pref = StorageService.dataPref
    if (!pref) return
    try {
      await pref.put('mindforge_api_key', key)
      await pref.flush()
    } catch (_) {
      return
    }
  }

  static async loadApiKey(): Promise<string> {
    const pref = StorageService.dataPref
    if (!pref) return ''
    try {
      return await pref.get('mindforge_api_key', '') as string
    } catch (_) {
      return ''
    }
  }

  static async saveSettings(settings: Record<string, string>): Promise<void> {
    const pref = StorageService.dataPref
    if (!pref) return
    try {
      const existing = await pref.get(STORAGE_KEYS.APP_SETTINGS, '{}') as string
      const current = JSON.parse(existing) as Record<string, string>
      for (const key of Object.keys(settings)) {
        current[key] = settings[key]
      }
      await pref.put(STORAGE_KEYS.APP_SETTINGS, JSON.stringify(current))
      await pref.flush()
    } catch (_) {
      return
    }
  }

  static async loadSettings(): Promise<Record<string, string>> {
    const pref = StorageService.dataPref
    if (!pref) return {}
    try {
      const existing = await pref.get(STORAGE_KEYS.APP_SETTINGS, '{}') as string
      return JSON.parse(existing) as Record<string, string>
    } catch (_) {
      return {}
    }
  }

  // ── 学习笔记持久化 ──
  static async loadNotes(): Promise<LearningNote[]> {
    const pref = StorageService.dataPref
    if (!pref) return []
    try {
      const json = await pref.get('mindforge_notes', '[]') as string
      return JSON.parse(json) as LearningNote[]
    } catch (_) {
      return []
    }
  }

  static async saveNotes(notes: LearningNote[]): Promise<void> {
    const pref = StorageService.dataPref
    if (!pref) return
    try {
      await pref.put('mindforge_notes', JSON.stringify(notes))
      await pref.flush()
    } catch (_) {
      return
    }
  }

  static async addNote(note: LearningNote): Promise<void> {
    const notes = await StorageService.loadNotes()
    notes.unshift(note)
    await StorageService.saveNotes(notes)
  }

  static async updateNote(updated: LearningNote): Promise<void> {
    const notes = await StorageService.loadNotes()
    const idx = notes.findIndex(n => n.id === updated.id)
    if (idx >= 0) {
      notes[idx] = updated
      await StorageService.saveNotes(notes)
    }
  }

  static async deleteNote(noteId: string): Promise<void> {
    const notes = await StorageService.loadNotes()
    const filtered = notes.filter(n => n.id !== noteId)
    await StorageService.saveNotes(filtered)
  }

  static async getNotesByCourse(courseId: string): Promise<LearningNote[]> {
    const notes = await StorageService.loadNotes()
    return notes.filter(n => n.courseId === courseId)
  }

  // ── 每日目标持久化 ──
  static async loadDailyGoal(): Promise<DailyGoal> {
    const raw = await StorageService.getPreference(STORAGE_KEYS.DAILY_GOAL, '{"dailyMinutesTarget":30,"weeklyCoursesTarget":3}')
    return JSON.parse(raw) as DailyGoal
  }

  static async saveDailyGoal(goal: DailyGoal): Promise<void> {
    await StorageService.setPreference(STORAGE_KEYS.DAILY_GOAL, JSON.stringify(goal))
  }

  static async loadStreakData(): Promise<Record<string, Object>> {
    const raw = await StorageService.getPreference(STORAGE_KEYS.STREAK_DATA, '{"currentStreak":0,"longestStreak":0,"lastActiveDate":""}')
    return JSON.parse(raw) as Record<string, Object>
  }

  static async saveStreakData(data: Record<string, Object>): Promise<void> {
    await StorageService.setPreference(STORAGE_KEYS.STREAK_DATA, JSON.stringify(data))
  }

  // ── 知识健康度持久化 ──
  static async loadHealthData(): Promise<Record<string, Object>[]> {
    const raw = await StorageService.getPreference(STORAGE_KEYS.HEALTH_DATA, '[]')
    return JSON.parse(raw) as Record<string, Object>[]
  }

  static async saveHealthData(data: Record<string, Object>[]): Promise<void> {
    await StorageService.setPreference(STORAGE_KEYS.HEALTH_DATA, JSON.stringify(data))
  }

  // ── 专注会话持久化 ──
  static async loadFocusSessions(): Promise<Record<string, Object>[]> {
    const raw = await StorageService.getPreference(STORAGE_KEYS.FOCUS_SESSIONS, '[]')
    return JSON.parse(raw) as Record<string, Object>[]
  }

  static async saveFocusSessions(sessions: Record<string, Object>[]): Promise<void> {
    await StorageService.setPreference(STORAGE_KEYS.FOCUS_SESSIONS, JSON.stringify(sessions))
  }

  // ── 学习目标持久化 ──
  static async loadGoals(): Promise<LearningGoal[]> {
    const raw = await StorageService.getPreference(STORAGE_KEYS.GOALS, '[]')
    return JSON.parse(raw) as LearningGoal[]
  }

  static async saveGoals(goals: LearningGoal[]): Promise<void> {
    await StorageService.setPreference(STORAGE_KEYS.GOALS, JSON.stringify(goals))
  }

  static async saveFocusTimerState(state: Record<string, Object>): Promise<void> {
    await StorageService.setPreference(STORAGE_KEY_FOCUS_TIMER_STATE, JSON.stringify(state))
  }

  static async loadFocusTimerState(): Promise<Record<string, Object> | null> {
    const raw = await StorageService.getPreference(STORAGE_KEY_FOCUS_TIMER_STATE, '')
    if (!raw) return null
    try {
      return JSON.parse(raw) as Record<string, Object>
    } catch (_) {
      return null
    }
  }
}
