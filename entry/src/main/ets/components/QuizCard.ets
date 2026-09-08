import { QuizQuestion } from '../model/ThreeQModel'
import {
  COLOR_Q3, COLOR_SURFACE, COLOR_TEXT_PRIMARY, COLOR_TEXT_SECONDARY,
  COLOR_TEXT_TERTIARY, COLOR_BORDER, BLOOM_LEVELS, COLOR_DANGER, COLOR_WARNING,
  SHADOW_GLOW_Q3, SHADOW_CARD_PREMIUM, COLOR_PRIMARY, RADIUS_FULL
} from '../common/constants'
import { ICON_WARNING } from '../common/Icons'
import { ThemeProvider } from '../common/ThemeProvider'
import { pasteboard } from '@kit.BasicServicesKit'
import { HapticService } from '../service/HapticService'
import { VoiceInputService, VoiceInputResult } from '../service/VoiceInputService'

// ── 阴影选项接口 ──
interface ShadowOptions {
  radius: number
  color: string
  offsetX: number
  offsetY: number
}

@Component
export struct QuizCard {
  @Prop question: QuizQuestion = {
    id: '', bloomLevel: 0, questionText: '', referenceAnswer: '', difficulty: 1, knowledgePointId: ''
  }
  @Prop index: number = 1
  @Prop totalCount: number = 6
  onAnswer?: (questionId: string, answerText: string, pasteDetected: boolean, duration: number) => void
  @State userAnswer: string = ''
  @State pasteDetected: boolean = false
  @State pasteConfidence: number = 0
  @State pasteWarning: string = ''
  @State pasteAttemptCount: number = 0
  @State isRecording: boolean = false
  @State micPulse: number = 1
  private answerStartTime: number = 0
  private lastPasteboardContent: string = ''
  private clipboardTimer: number = 0
  private lastKeystrokeTime: number = 0
  private keystrokeCount: number = 0

  aboutToAppear(): void {
    this.answerStartTime = Date.now()
    this.checkInitialPasteboard()
    // 启动剪贴板轮询
    this.clipboardTimer = setInterval(() => {
      this.pollClipboard()
    }, 3000)
  }

  aboutToDisappear(): void {
    if (this.clipboardTimer) {
      clearInterval(this.clipboardTimer)
    }
  }

  private async checkInitialPasteboard(): Promise<void> {
    try {
      const sysPasteboard = pasteboard.getSystemPasteboard()
      const data = await sysPasteboard.getData()
      this.lastPasteboardContent = data.getPrimaryText() ?? ''
    } catch (_) {
      // pasteboard 不可用时忽略
    }
  }

  private async pollClipboard(): Promise<void> {
    if (this.pasteDetected) return // 已检测到，不再轮询
    try {
      const sysPasteboard = pasteboard.getSystemPasteboard()
      const data = await sysPasteboard.getData()
      const currentContent = data.getPrimaryText() ?? ''
      if (currentContent && currentContent !== this.lastPasteboardContent && currentContent.length > 10) {
        // 剪贴板内容已变化，检测是否与当前答案相关
        if (this.userAnswer.length > 0 && currentContent.includes(this.userAnswer.slice(-20))) {
          // 剪贴板包含答案片段——可能粘贴了新内容
          this.detectPaste('剪贴板变化匹配')
        }
        this.lastPasteboardContent = currentContent
      }
    } catch (_) {
      // 忽略剪贴板不可用
    }
  }

  private detectTypingBurst(delta: number): boolean {
    const now = Date.now()
    const timeSinceLastKeystroke = now - this.lastKeystrokeTime

    if (timeSinceLastKeystroke < 200 && delta > 30) {
      // 200ms内出现30+字符——疑似粘贴
      this.keystrokeCount++
      if (this.keystrokeCount > 3) {
        return true
      }
    } else {
      this.keystrokeCount = 0
    }
    this.lastKeystrokeTime = now
    return false
  }

  private detectPaste(reason: string): void {
    this.pasteDetected = true
    this.pasteAttemptCount++
    // 置信度基于检测次数和理由叠加
    this.pasteConfidence = Math.min(100, this.pasteConfidence + 35 + (this.pasteAttemptCount - 1) * 10)
    const penalty = this.pasteConfidence >= 80 ? '严重' : this.pasteConfidence >= 50 ? '中度' : '轻微'
    this.pasteWarning = `${ICON_WARNING} 检测到可能的粘贴行为(${penalty}，置信度${this.pasteConfidence}%)`
    HapticService.warning()
  }

  build() {
    Column() {
      // 题号行
      Row() {
        Column() {
          Text(`${this.index}`)
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
        }
        .width(28).height(28)
        .borderRadius(14)
        .backgroundColor(COLOR_Q3)
        .shadow(SHADOW_GLOW_Q3)
        .margin({ right: 10 })

        Column() {
          Text(`第 ${this.index} 题 / 共 ${this.totalCount} 题`)
            .fontSize(12)
            .fontColor(COLOR_TEXT_SECONDARY)
          Text(BLOOM_LEVELS[this.question.bloomLevel] ?? '')
            .fontSize(10)
            .fontColor(COLOR_Q3)
            .fontWeight(FontWeight.Medium)
            .margin({ top: 1 })
        }
        .alignItems(HorizontalAlign.Start)
        Blank()

        // 难度星星
        Row() {
          ForEach([1, 2, 3, 4, 5], (star: number) => {
            Text(star <= this.question.difficulty ? '★' : '☆')
              .fontSize(12)
              .fontColor(star <= this.question.difficulty ? '#F59E0B' : COLOR_BORDER)
              .margin({ left: 1 })
          })
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 14 })

      // 题干
      Column() {
        Text(this.question.questionText)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(COLOR_TEXT_PRIMARY)
          .lineHeight(22)
          .maxLines(6)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 8 })
      .backgroundColor(ThemeProvider.isDark ? '#1E293B' : '#F9FAFB')
      .borderRadius(12)
      .border({ width: 0.5, color: ThemeProvider.isDark ? '#334155' : '#E2E8F0' })
      .margin({ left: 16, right: 16, top: 10 })

      // 答题框 + 语音输入
      Column() {
        TextArea({
          text: this.userAnswer,
          placeholder: '写下你的思考...（独立作答，禁止粘贴）'
        })
          .height(130)
          .width('100%')
          .padding(14)
          .fontSize(14)
          .placeholderColor(COLOR_TEXT_TERTIARY)
          .backgroundColor('#FAFAFB')
          .borderRadius(12)
          .border({
            width: 1.5,
            color: this.pasteConfidence >= 80 ? '#EF4444' :
              this.pasteDetected ? '#F59E0B' :
              this.userAnswer.trim() ? COLOR_Q3 + '40' : COLOR_BORDER
          })
          .onChange((value: string) => {
            const delta = value.length - this.userAnswer.length
            if (this.detectTypingBurst(delta)) {
              this.detectPaste('打字速度异常(突增' + delta + '字符)')
            }
            if (delta > 50 && value.includes(this.userAnswer) && this.userAnswer.length > 0) {
              this.detectPaste('文本量突增' + delta + '字符')
            }
            this.userAnswer = value
          })
          .onPaste(() => {
            this.detectPaste('系统粘贴事件')
          })

        // 语音输入按钮
        Row() {
          Button() {
            Row() {
              Text(this.isRecording ? '⏹' : '🎤')
                .fontSize(16)
              Text(this.isRecording ? '停止录音' : '语音输入')
                .fontSize(11)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.isRecording ? '#EF4444' : COLOR_PRIMARY)
                .margin({ left: 4 })
            }
          }
          .height(32)
          .padding({ left: 12, right: 12 })
          .backgroundColor(this.isRecording ? '#FEF2F2' : ThemeProvider.brandLight)
          .borderRadius(RADIUS_FULL)
          .border({ width: 1, color: this.isRecording ? '#FECACA' : COLOR_PRIMARY + '30' })
          .scale({ x: this.micPulse, y: this.micPulse })
          .animation({ duration: 600, curve: Curve.EaseInOut })
          .onClick(() => this.toggleMic())

          if (this.isRecording) {
            Row() {
              Column()
                .width(6)
                .height(6)
                .borderRadius(3)
                .backgroundColor('#EF4444')
                .opacity(0.8)
              Text('录音中...')
                .fontSize(10)
                .fontColor('#EF4444')
                .margin({ left: 4 })
            }
            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
            .backgroundColor('#FEF2F2')
            .borderRadius(RADIUS_FULL)
            .margin({ left: 8 })
          }

          Blank()
          Text(`${this.userAnswer.length} 字`)
            .fontSize(10)
            .fontColor(COLOR_TEXT_TERTIARY)
        }
        .width('100%')
        .margin({ top: 8 })
      }
      .margin({ left: 16, right: 16, top: 10 })

      // 粘贴警告
      if (this.pasteDetected) {
        Column() {
          Row() {
            Text(this.pasteWarning)
              .fontSize(11)
              .fontColor(this.pasteConfidence >= 80 ? '#EF4444' : '#F59E0B')
          }
          .width('100%')

          if (this.pasteConfidence >= 50) {
            Text(
              this.pasteAttemptCount >= 2 ?
                '多次检测到粘贴行为，将严重影响评分。请独立完成测评。' :
                '请删除粘贴内容，用自己的话重新作答。'
            )
              .fontSize(10)
              .fontColor('#EF4444')
              .margin({ top: 4 })
              .maxLines(2)
          }
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 6, bottom: 8 })
        .backgroundColor(ThemeProvider.isDark ? '#450A0A80' : '#FEF2F2')
        .backdropBlur(10)
        .borderRadius(8)
        .border({ width: 0.5, color: ThemeProvider.isDark ? '#EF444430' : '#FECACA' })
        .margin({ left: 16, right: 16, top: 6 })
      }

      // 提交按钮
      Button() {
        Row() {
          Text(this.userAnswer.trim().length > 0 ? '提交答案' : '请输入回答')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FFFFFF')
          if (this.pasteDetected) {
            Text(` ${ICON_WARNING}${this.pasteConfidence}%`)
              .fontSize(11)
              .opacity(0.8)
          }
        }
      }
      .width('88%')
      .height(46)
      .backgroundColor(
        this.pasteConfidence >= 80 ? '#EF4444' :
          this.pasteDetected ? '#F59E0B' :
          this.userAnswer.trim().length > 0 ? COLOR_Q3 : '#D1D5DB'
      )
      .borderRadius(23)
      .margin({ top: 14, bottom: 16 })
      .enabled(this.userAnswer.trim().length > 0)
      .shadow(
        this.userAnswer.trim().length > 0
          ? {
            radius: 10,
            color: (this.pasteConfidence >= 80 ? '#EF4444' :
              this.pasteDetected ? '#F59E0B' : COLOR_Q3) + '40',
            offsetX: 0, offsetY: 5
          } as ShadowOptions
          : { radius: 0, color: 'transparent', offsetX: 0, offsetY: 0 } as ShadowOptions
      )
      .onClick(() => {
        const duration = Date.now() - this.answerStartTime
        // 传递pasteDetected标志和置信度（通过答案文本附加标记，保持接口兼容）
        if (this.onAnswer) {
          this.onAnswer(this.question.id, this.userAnswer, this.pasteDetected, duration)
        }
      })
    }
    .width('100%')
    .backgroundColor(COLOR_SURFACE)
    .borderRadius(16)
    .shadow({
      radius: 12, color: '#0000000A', offsetX: 0, offsetY: 4
    })
    .margin({ bottom: 14 })
  }

  // ═══ 语音输入 ═══

  private async toggleMic(): Promise<void> {
    if (this.isRecording) {
      await this.stopVoiceInput()
    } else {
      await this.startVoiceInput()
    }
  }

  private async startVoiceInput(): Promise<void> {
    const started = await VoiceInputService.startListening(
      (result: VoiceInputResult) => {
        this.userAnswer = result.transcript
        if (result.isFinal) {
          this.isRecording = false
        }
      },
      (listening: boolean) => {
        this.isRecording = listening
        if (listening) {
          this.startMicPulse()
        } else {
          this.stopMicPulse()
        }
      }
    )
    if (started) {
      this.isRecording = true
      this.startMicPulse()
    }
  }

  private async stopVoiceInput(): Promise<void> {
    await VoiceInputService.stopListening()
    this.isRecording = false
    this.stopMicPulse()
  }

  private micPulseTimer: number = 0
  private startMicPulse(): void {
    this.micPulseTimer = setInterval(() => {
      this.micPulse = this.micPulse === 1 ? 1.15 : 1
    }, 600)
  }

  private stopMicPulse(): void {
    if (this.micPulseTimer) {
      clearInterval(this.micPulseTimer)
      this.micPulseTimer = 0
    }
    this.micPulse = 1
  }
}
