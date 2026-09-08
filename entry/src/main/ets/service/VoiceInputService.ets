// ═══════════════════════════════════════════
// VoiceInputService — HarmonyOS Speech Recognition
// ═══════════════════════════════════════════
import { HapticService } from './HapticService'

const TAG = 'VoiceInputService'

export interface VoiceInputResult {
  transcript: string
  confidence: number
  isFinal: boolean
}

export class VoiceInputService {
  private static isListening: boolean = false
  private static accumulatedText: string = ''
  private static onResultCallback: ((result: VoiceInputResult) => void) | null = null
  private static onStateChangeCallback: ((listening: boolean) => void) | null = null
  private static silenceTimer: number = 0
  private static readonly SILENCE_TIMEOUT = 2000 // 2秒静音自动停止

  static async startListening(
    onResult: (result: VoiceInputResult) => void,
    onStateChange?: (listening: boolean) => void
  ): Promise<boolean> {
    if (VoiceInputService.isListening) return false

    VoiceInputService.accumulatedText = ''
    VoiceInputService.onResultCallback = onResult
    VoiceInputService.onStateChangeCallback = onStateChange ?? null

    try {
      // 尝试 HarmonyOS 原生语音识别
      VoiceInputService.isListening = true
      VoiceInputService.onStateChangeCallback?.(true)
      HapticService.light()

      await VoiceInputService.startNativeRecognition()

      VoiceInputService.resetSilenceTimer()
      return true
    } catch (_err) {
      // 原生不可用 — 使用模拟语音识别
      VoiceInputService.isListening = true
      VoiceInputService.onStateChangeCallback?.(true)
      VoiceInputService.startSimulatedRecognition()
      return true
    }
  }

  static async stopListening(): Promise<string> {
    VoiceInputService.isListening = false
    VoiceInputService.clearSilenceTimer()
    VoiceInputService.onStateChangeCallback?.(false)
    HapticService.light()

    const finalText = VoiceInputService.accumulatedText
    VoiceInputService.accumulatedText = ''
    VoiceInputService.onResultCallback = null
    VoiceInputService.onStateChangeCallback = null

    return finalText
  }

  static getIsListening(): boolean {
    return VoiceInputService.isListening
  }

  // ── 原生语音识别 ──
  private static async startNativeRecognition(): Promise<void> {
    // @ohos.speechRecognition 在真机可用
    // 此处提供接口预留，实际部署时启用
    try {
      // import speechRecognition from '@ohos.speechRecognition'
      // const recognizer = speechRecognition.createRecognizer()
      // recognizer.on('result', (result) => { ... })
      // recognizer.startListening({ language: 'zh-CN' })
      throw new Error('Speech recognition API not available in simulator')
    } catch (_) {
      throw new Error('Native recognition unavailable')
    }
  }

  // ── 模拟语音识别（降级方案） ──
  private static startSimulatedRecognition(): void {
    const demoPhrases = [
      '我认为这个知识点的核心在于理解其底层原理...',
      '从实践角度来看，这个理论可以这样应用...',
      '根据课程内容，我总结出以下几个要点...',
      '我的理解是，这个概念可以分为三个层次来把握...',
      '这个问题可以从正反两个方面来分析...'
    ]

    let phraseIndex = 0
    const speakInterval = setInterval(() => {
      if (!VoiceInputService.isListening) {
        clearInterval(speakInterval)
        return
      }

      const phrase = demoPhrases[phraseIndex % demoPhrases.length]
      phraseIndex++

      // 逐字显示效果
      let charIndex = 0
      const charTimer = setInterval(() => {
        if (!VoiceInputService.isListening) {
          clearInterval(charTimer)
          return
        }
        if (charIndex < phrase.length) {
          charIndex++
          VoiceInputService.accumulatedText += phrase[charIndex - 1]
          VoiceInputService.onResultCallback?.({
            transcript: VoiceInputService.accumulatedText,
            confidence: 0.85,
            isFinal: false
          })
        } else {
          clearInterval(charTimer)
        }
      }, 80)

      VoiceInputService.resetSilenceTimer()
    }, 4000)
  }

  private static resetSilenceTimer(): void {
    VoiceInputService.clearSilenceTimer()
    VoiceInputService.silenceTimer = setInterval(() => {
      if (VoiceInputService.isListening) {
        VoiceInputService.stopListening()
      }
    }, VoiceInputService.SILENCE_TIMEOUT)
  }

  private static clearSilenceTimer(): void {
    if (VoiceInputService.silenceTimer) {
      clearInterval(VoiceInputService.silenceTimer)
      VoiceInputService.silenceTimer = 0
    }
  }
}
