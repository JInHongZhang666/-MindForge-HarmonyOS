import { vibrator } from '@kit.SensorServiceKit'

export class HapticService {
  private static readonly LIGHT_DURATION = 15
  private static readonly MEDIUM_DURATION = 30
  private static readonly HEAVY_DURATION = 60
  private static readonly SUCCESS_PATTERN = [0, 40, 60, 40, 60, 40]

  static async light(): Promise<void> {
    try {
      await vibrator.startVibration({
        type: 'time',
        duration: HapticService.LIGHT_DURATION
      }, { usage: 'unknown', id: 0 })
    } catch (_) { /* 设备不支持振动 */ }
  }

  static async medium(): Promise<void> {
    try {
      await vibrator.startVibration({
        type: 'time',
        duration: HapticService.MEDIUM_DURATION
      }, { usage: 'unknown', id: 0 })
    } catch (_) { /* 设备不支持振动 */ }
  }

  static async heavy(): Promise<void> {
    try {
      await vibrator.startVibration({
        type: 'time',
        duration: HapticService.HEAVY_DURATION
      }, { usage: 'unknown', id: 0 })
    } catch (_) { /* 设备不支持振动 */ }
  }

  static async warning(): Promise<void> {
    try {
      await vibrator.startVibration({
        type: 'preset',
        effectId: 'haptic.warning'
      }, { usage: 'unknown', id: 0 })
    } catch (_) { /* fallback */ }
    try {
      await vibrator.startVibration({
        type: 'time',
        duration: HapticService.HEAVY_DURATION
      }, { usage: 'unknown', id: 0 })
    } catch (_) { /* 设备不支持振动 */ }
  }

  static async success(): Promise<void> {
    try {
      await vibrator.startVibration({
        type: 'time',
        duration: HapticService.LIGHT_DURATION
      }, { usage: 'unknown', id: 0 })
    } catch (_) { /* 设备不支持振动 */ }
  }
}
