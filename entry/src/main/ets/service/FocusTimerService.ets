import { preferences } from '@kit.ArkData'
import { StorageService } from './StorageService'
import { TimeTracker } from './TimeTracker'
import { HapticService } from './HapticService'
import {
  STORAGE_KEY_FOCUS_TIMER_STATE,
  APPKV_FOCUS_ACTIVE, APPKV_FOCUS_REMAINING, APPKV_FOCUS_PROGRESS,
  APPKV_FOCUS_IS_BREAK, APPKV_FOCUS_COURSE, APPKV_FOCUS_COMPLETED,
  APPKV_FOCUS_PAUSED,
  FOCUS_DEFAULT_MINUTES, BREAK_DEFAULT_MINUTES
} from '../common/constants'

interface FocusTimerState {
  startTime: number
  targetDuration: number
  elapsedBeforePause: number
  isFocusMode: boolean
  isRunning: boolean
  courseTitle: string
  sessionCount: number
  sessionId: string
}

export class FocusTimerService {
  private static pref: preferences.Preferences | null = null
  private static startTime: number = 0
  private static targetDuration: number = 0
  private static elapsedBeforePause: number = 0
  private static isFocusMode: boolean = true
  private static isRunning: boolean = false
  private static courseTitle: string = ''
  private static sessionCount: number = 0
  private static sessionId: string = ''
  private static refreshTimerId: number = 0
  private static completionHandled: boolean = false

  static async init(context: Context): Promise<void> {
    try {
      FocusTimerService.pref = await preferences.getPreferences(context, 'mindforge_focus_service')
      await FocusTimerService.restoreState()
    } catch (_) {
      FocusTimerService.pref = null
    }
  }

  static async startTimer(durationMinutes: number, courseTitle: string, isFocus: boolean): Promise<void> {
    FocusTimerService.isFocusMode = isFocus
    FocusTimerService.courseTitle = courseTitle
    FocusTimerService.targetDuration = durationMinutes * 60
    FocusTimerService.startTime = Date.now()
    FocusTimerService.elapsedBeforePause = 0
    FocusTimerService.isRunning = true
    FocusTimerService.completionHandled = false

    if (isFocus) {
      FocusTimerService.sessionId = `focus_${Date.now()}_${Math.random().toString(36).substring(2, 6)}`
      await TimeTracker.beginFocusSession(durationMinutes)
    }

    AppStorage.setOrCreate(APPKV_FOCUS_PAUSED, false)
    FocusTimerService.syncToAppStorage()
    await FocusTimerService.persistState()
    FocusTimerService.startRefreshLoop()
  }

  static async pauseTimer(): Promise<void> {
    if (!FocusTimerService.isRunning) return
    FocusTimerService.elapsedBeforePause += Math.floor((Date.now() - FocusTimerService.startTime) / 1000)
    FocusTimerService.isRunning = false
    FocusTimerService.stopRefreshLoop()
    AppStorage.setOrCreate(APPKV_FOCUS_PAUSED, true)
    FocusTimerService.syncToAppStorage()
    await FocusTimerService.persistState()
  }

  static async resumeTimer(): Promise<void> {
    if (FocusTimerService.isRunning) return
    FocusTimerService.startTime = Date.now()
    FocusTimerService.isRunning = true
    AppStorage.setOrCreate(APPKV_FOCUS_PAUSED, false)
    FocusTimerService.syncToAppStorage()
    await FocusTimerService.persistState()
    FocusTimerService.startRefreshLoop()
  }

  static async stopTimer(): Promise<void> {
    FocusTimerService.isRunning = false
    FocusTimerService.stopRefreshLoop()
    FocusTimerService.elapsedBeforePause = 0
    FocusTimerService.startTime = 0
    FocusTimerService.completionHandled = true

    if (FocusTimerService.sessionId) {
      await TimeTracker.endFocusSession(false)
      FocusTimerService.sessionId = ''
    }

    AppStorage.setOrCreate(APPKV_FOCUS_ACTIVE, false)
    AppStorage.setOrCreate(APPKV_FOCUS_REMAINING, 0)
    AppStorage.setOrCreate(APPKV_FOCUS_PROGRESS, 1)
    AppStorage.setOrCreate(APPKV_FOCUS_COMPLETED, 0)
    AppStorage.setOrCreate(APPKV_FOCUS_PAUSED, false)
    await FocusTimerService.persistState()
  }

  static getRemainingSeconds(): number {
    if (!FocusTimerService.isRunning) {
      return Math.max(0, FocusTimerService.targetDuration - FocusTimerService.elapsedBeforePause)
    }
    const elapsedNow = Math.floor((Date.now() - FocusTimerService.startTime) / 1000)
    const totalElapsed = FocusTimerService.elapsedBeforePause + elapsedNow
    return Math.max(0, FocusTimerService.targetDuration - totalElapsed)
  }

  static getElapsedSeconds(): number {
    if (!FocusTimerService.isRunning) {
      return FocusTimerService.elapsedBeforePause
    }
    return FocusTimerService.elapsedBeforePause + Math.floor((Date.now() - FocusTimerService.startTime) / 1000)
  }

  static getProgress(): number {
    if (FocusTimerService.targetDuration <= 0) return 1
    return FocusTimerService.getRemainingSeconds() / FocusTimerService.targetDuration
  }

  static getIsRunning(): boolean {
    return FocusTimerService.isRunning
  }

  static getIsFocusMode(): boolean {
    return FocusTimerService.isFocusMode
  }

  static getSessionCount(): number {
    return FocusTimerService.sessionCount
  }

  static getCourseTitle(): string {
    return FocusTimerService.courseTitle
  }

  static onForeground(): void {
    const remaining = FocusTimerService.getRemainingSeconds()
    if (FocusTimerService.isRunning) {
      FocusTimerService.startRefreshLoop()
    }
    if (remaining <= 0 && FocusTimerService.isRunning && !FocusTimerService.completionHandled) {
      FocusTimerService.handleCompletion()
    }
    FocusTimerService.syncToAppStorage()
  }

  static onBackground(): void {
    FocusTimerService.stopRefreshLoop()
    FocusTimerService.persistState()
  }

  private static syncToAppStorage(): void {
    const remaining = FocusTimerService.getRemainingSeconds()
    const progress = FocusTimerService.targetDuration > 0
      ? remaining / FocusTimerService.targetDuration
      : 1
    const active = FocusTimerService.isRunning || (!FocusTimerService.isRunning && remaining > 0 && FocusTimerService.startTime > 0)

    AppStorage.setOrCreate(APPKV_FOCUS_ACTIVE, active)
    AppStorage.setOrCreate(APPKV_FOCUS_REMAINING, remaining)
    AppStorage.setOrCreate(APPKV_FOCUS_PROGRESS, progress)
    AppStorage.setOrCreate(APPKV_FOCUS_IS_BREAK, !FocusTimerService.isFocusMode)
    AppStorage.setOrCreate(APPKV_FOCUS_COURSE, FocusTimerService.courseTitle)
  }

  private static startRefreshLoop(): void {
    FocusTimerService.stopRefreshLoop()
    FocusTimerService.refreshTimerId = setInterval(() => {
      const remaining = FocusTimerService.getRemainingSeconds()
      const progress = FocusTimerService.targetDuration > 0
        ? remaining / FocusTimerService.targetDuration
        : 1
      AppStorage.setOrCreate(APPKV_FOCUS_REMAINING, remaining)
      AppStorage.setOrCreate(APPKV_FOCUS_PROGRESS, progress)

      if (remaining <= 0 && !FocusTimerService.completionHandled) {
        FocusTimerService.handleCompletion()
      }
    }, 1000)
  }

  private static stopRefreshLoop(): void {
    if (FocusTimerService.refreshTimerId) {
      clearInterval(FocusTimerService.refreshTimerId)
      FocusTimerService.refreshTimerId = 0
    }
  }

  private static async handleCompletion(): Promise<void> {
    FocusTimerService.completionHandled = true
    FocusTimerService.isRunning = false
    FocusTimerService.stopRefreshLoop()

    if (FocusTimerService.isFocusMode) {
      FocusTimerService.sessionCount++
      if (FocusTimerService.sessionId) {
        await TimeTracker.endFocusSession(true)
      }
    }

    HapticService.success()
    AppStorage.setOrCreate(APPKV_FOCUS_COMPLETED, Date.now())
    await FocusTimerService.persistState()
  }

  static consumeCompletion(): boolean {
    const val = AppStorage.get<number>(APPKV_FOCUS_COMPLETED)
    if (val && val > 0) {
      AppStorage.setOrCreate(APPKV_FOCUS_COMPLETED, 0)
      return true
    }
    return false
  }

  static async switchToBreak(): Promise<void> {
    const courseTitle = FocusTimerService.courseTitle
    const sessions = FocusTimerService.sessionCount

    FocusTimerService.completionHandled = false
    FocusTimerService.isFocusMode = false
    FocusTimerService.targetDuration = BREAK_DEFAULT_MINUTES * 60
    FocusTimerService.startTime = Date.now()
    FocusTimerService.elapsedBeforePause = 0
    FocusTimerService.isRunning = true
    FocusTimerService.sessionCount = sessions

    AppStorage.setOrCreate(APPKV_FOCUS_PAUSED, false)
    FocusTimerService.syncToAppStorage()
    await FocusTimerService.persistState()
    FocusTimerService.startRefreshLoop()
  }

  static async switchToFocus(): Promise<void> {
    FocusTimerService.completionHandled = false
    FocusTimerService.isFocusMode = true
    FocusTimerService.targetDuration = FOCUS_DEFAULT_MINUTES * 60
    FocusTimerService.startTime = Date.now()
    FocusTimerService.elapsedBeforePause = 0
    FocusTimerService.isRunning = true
    FocusTimerService.sessionId = `focus_${Date.now()}_${Math.random().toString(36).substring(2, 6)}`

    AppStorage.setOrCreate(APPKV_FOCUS_PAUSED, false)
    FocusTimerService.syncToAppStorage()
    await FocusTimerService.persistState()
    FocusTimerService.startRefreshLoop()
  }

  private static async persistState(): Promise<void> {
    if (!FocusTimerService.pref) return
    try {
      const state: FocusTimerState = {
        startTime: FocusTimerService.startTime,
        targetDuration: FocusTimerService.targetDuration,
        elapsedBeforePause: FocusTimerService.elapsedBeforePause,
        isFocusMode: FocusTimerService.isFocusMode,
        isRunning: FocusTimerService.isRunning,
        courseTitle: FocusTimerService.courseTitle,
        sessionCount: FocusTimerService.sessionCount,
        sessionId: FocusTimerService.sessionId
      }
      await FocusTimerService.pref.put(STORAGE_KEY_FOCUS_TIMER_STATE, JSON.stringify(state))
      await FocusTimerService.pref.flush()
    } catch (_) {
      return
    }
  }

  private static async restoreState(): Promise<void> {
    if (!FocusTimerService.pref) return
    try {
      const raw = await FocusTimerService.pref.get(STORAGE_KEY_FOCUS_TIMER_STATE, '') as string
      if (!raw) return
      const state: FocusTimerState = JSON.parse(raw) as FocusTimerState

      FocusTimerService.startTime = state.startTime
      FocusTimerService.targetDuration = state.targetDuration
      FocusTimerService.elapsedBeforePause = state.elapsedBeforePause
      FocusTimerService.isFocusMode = state.isFocusMode
      FocusTimerService.isRunning = state.isRunning
      FocusTimerService.courseTitle = state.courseTitle
      FocusTimerService.sessionCount = state.sessionCount
      FocusTimerService.sessionId = state.sessionId
      FocusTimerService.completionHandled = false

      const remaining = FocusTimerService.getRemainingSeconds()

      if (FocusTimerService.isRunning && remaining <= 0) {
        await FocusTimerService.handleCompletion()
      } else if (FocusTimerService.isRunning) {
        FocusTimerService.startRefreshLoop()
      }

      FocusTimerService.syncToAppStorage()
    } catch (_) {
      return
    }
  }
}
