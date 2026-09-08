import { hilog } from '@kit.PerformanceAnalysisKit'
import { promptAction } from '@kit.ArkUI'

const TAG = 'MindForge'

export class ErrorHandler {
  static log(tag: string, error: Error | string): void {
    const msg = typeof error === 'string' ? error : error.message
    hilog.error(0x0001, TAG, `[${tag}] ${msg}`)
  }

  static warn(tag: string, message: string): void {
    hilog.warn(0x0001, TAG, `[${tag}] ${message}`)
  }

  static info(tag: string, message: string): void {
    hilog.info(0x0001, TAG, `[${tag}] ${message}`)
  }

  static showToast(message: string, duration: number = 2000): void {
    try {
      promptAction.showToast({ message, duration })
    } catch (_) {
      // Toast不可用时静默
    }
  }

  static async safeAsync<T>(
    fn: () => Promise<T>,
    fallback: T,
    tag: string = 'safeAsync'
  ): Promise<T> {
    try {
      return await fn()
    } catch (err) {
      ErrorHandler.log(tag, err as Error)
      return fallback
    }
  }

  static safe<T>(fn: () => T, fallback: T, tag: string = 'safe'): T {
    try {
      return fn()
    } catch (err) {
      ErrorHandler.log(tag, err as Error)
      return fallback
    }
  }

  static handleStorageError(tag: string): void {
    ErrorHandler.warn(tag, 'Storage operation failed — preferences may not be available')
  }

  static handleNetworkError(tag: string): void {
    ErrorHandler.warn(tag, 'Network request failed — check connectivity')
  }
}
