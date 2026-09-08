import { HapticService } from '../service/HapticService'
import { FocusTimerService } from '../service/FocusTimerService'
import { FocusCompleteDialog } from './FocusCompleteDialog'
import { AudioFocusService, AMBIENT_SOUNDS, AmbientSound } from '../service/AudioFocusService'
import { GamificationService } from '../service/GamificationService'
import {
  COLOR_FOCUS, COLOR_FOCUS_LIGHT, COLOR_BREAK, COLOR_BREAK_LIGHT,
  COLOR_TEXT_PRIMARY, COLOR_TEXT_SECONDARY, COLOR_TEXT_TERTIARY,
  FOCUS_DEFAULT_MINUTES, BREAK_DEFAULT_MINUTES,
  APPKV_FOCUS_ACTIVE, APPKV_FOCUS_REMAINING, APPKV_FOCUS_PROGRESS,
  APPKV_FOCUS_IS_BREAK, APPKV_FOCUS_COURSE, APPKV_FOCUS_COMPLETED,
  APPKV_FOCUS_PAUSED,
  GLASS_BG_STRONG, GLASS_BG_STRONG_DARK, BACKDROP_BLUR_MD,
  RADIUS_FULL, RADIUS_LG, RADIUS_XL, RADIUS_2XL, RADIUS_MD,
  SHADOW_CARD_PREMIUM, SHADOW_BTN_GLOW,
  DURATION_NORMAL, DURATION_ENTER, STAGGER_BASE_DELAY,
  DECOR_ORB_SIZE_LG, DECOR_ORB_SIZE_MD,
  GRADIENT_DECOR_BRAND, GRADIENT_DECOR_DARK_BRAND,
  COLOR_PRIMARY
} from '../common/constants'
import { ThemeProvider } from '../common/ThemeProvider'
import { curves } from '@kit.ArkUI'
import { ICON_LIGHTNING, ICON_CLOSE, ICON_TARGET, ICON_STAR, ICON_FIRE } from '../common/Icons'

const DURATION_OPTIONS: number[] = [15, 20, 25, 30, 45]

@Component
export struct FocusTimer {
  @Prop courseTitle: string = ''
  @StorageProp(APPKV_FOCUS_ACTIVE) focusActive: boolean = false
  @StorageProp(APPKV_FOCUS_REMAINING) remainingSec: number = 0
  @StorageProp(APPKV_FOCUS_PROGRESS) progress: number = 1
  @StorageProp(APPKV_FOCUS_IS_BREAK) isBreak: boolean = false
  @StorageProp(APPKV_FOCUS_COURSE) currentCourse: string = ''
  @StorageProp(APPKV_FOCUS_COMPLETED) completionTrigger: number = 0
  @StorageProp(APPKV_FOCUS_PAUSED) isPaused: boolean = false
  @State localDuration: number = FOCUS_DEFAULT_MINUTES
  @State localSessions: number = 0
  @State selectedSoundId: string = 'none'
  @State isBreathing: boolean = false
  @State breathPhase: number = 0
  @State entranceOpacity: number = 0
  @State entranceScale: number = 0.85
  @State orbPulse: number = 0
  @State pressedDuration: number = -1
  private canvasSettings: RenderingContextSettings = new RenderingContextSettings(true)
  private canvasCtx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.canvasSettings)
  private localRefreshId: number = 0
  private dialogController: CustomDialogController | null = null
  private breathAnimId: number = 0
  private orbTimer: number = 0

  aboutToAppear(): void {
    this.localSessions = FocusTimerService.getSessionCount()
    this.localDuration = FocusTimerService.getIsFocusMode() ? FOCUS_DEFAULT_MINUTES : BREAK_DEFAULT_MINUTES
    this.startLocalRefresh()
    // 入场动画
    setTimeout(() => {
      animateTo({ duration: 450, curve: curves.springCurve(0, 1, 200, 10) }, () => {
        this.entranceOpacity = 1
        this.entranceScale = 1
      })
    }, 60)
    // 装饰光晕呼吸
    this.orbTimer = setInterval(() => {
      this.orbPulse += 0.04
      if (this.orbPulse > Math.PI * 2) this.orbPulse -= Math.PI * 2
    }, 50)
  }

  aboutToDisappear(): void {
    this.stopLocalRefresh()
    this.stopBreathing()
    AudioFocusService.stop()
    if (this.orbTimer) { clearInterval(this.orbTimer); this.orbTimer = 0 }
    if (this.dialogController) { this.dialogController.close(); this.dialogController = null }
  }

  build() {
    Stack() {
      // ── 装饰光晕球 ──
      Column()
        .width(DECOR_ORB_SIZE_MD)
        .height(DECOR_ORB_SIZE_MD)
        .borderRadius(DECOR_ORB_SIZE_MD / 2)
        .linearGradient({
          angle: 225,
          colors: ThemeProvider.isDark
            ? [['#312E81', 0], ['#1E1B4B', 1]]
            : [[this.isBreak ? '#34D39920' : '#8B5CF620', 0], [this.isBreak ? '#10B98110' : '#6366F110', 1]]
        })
        .opacity(0.08 + Math.cos(this.orbPulse * 1.3) * 0.03)
        .blur(30)
        .position({ x: '65%', y: '55%' })

      // ── 主内容 ──
      Column() {
        // 标题栏
        Row() {
          Stack() {
            Column()
              .width(38).height(38)
              .borderRadius(19)
              .linearGradient({
                angle: 135,
                colors: !this.isBreak
                  ? [['#6366F1', 0], ['#8B5CF6', 1]]
                  : [['#10B981', 0], ['#34D399', 1]]
              })
          Text(!this.isBreak ? ICON_TARGET : '☕')
            .fontSize(20)
          }
          .margin({ right: 12 })

          Column() {
            Text(!this.isBreak ? '专注模式' : '休息模式')
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_TEXT_PRIMARY)
            if (this.courseTitle || this.currentCourse) {
              Text(this.courseTitle || this.currentCourse)
                .fontSize(12)
                .fontColor(COLOR_TEXT_TERTIARY)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          // 完成次数徽章
          Row() {
            Text(ICON_FIRE)
              .fontSize(12)
              .margin({ right: 4 })
            Text(`${this.localSessions}`)
              .fontSize(13)
              .fontWeight(FontWeight.Bold)
              .fontColor(!this.isBreak ? COLOR_FOCUS : COLOR_BREAK)
          }
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .backgroundColor(ThemeProvider.brandLight)
          .borderRadius(RADIUS_FULL)
          .margin({ right: 10 })

          Stack() {
            Column()
              .width(32).height(32)
              .borderRadius(16)
              .backgroundColor(ThemeProvider.bgAlt)
            Text(ICON_CLOSE)
              .fontSize(14)
              .fontColor(ThemeProvider.textSecondary)
          }
          .onClick(() => { this.handleStop() })
        }
        .width('100%')
        .margin({ bottom: 24 })

        // ── 环形计时器（增强版） ──
        Stack() {
          // 呼吸光晕（专注进行中）
          if (this.focusActive && this.isBreathing) {
            Column()
              .width(240 + Math.sin(this.breathPhase) * 30)
              .height(240 + Math.sin(this.breathPhase) * 30)
              .borderRadius(120 + Math.sin(this.breathPhase) * 15)
              .backgroundColor(!this.isBreak ? '#6366F1' : '#10B981')
              .opacity(0.04 + Math.sin(this.breathPhase) * 0.03)
              .blur(20)
              .position({ x: '50%', y: '50%' })
              .markAnchor({ x: '50%', y: '50%' })
          }

          // 外发光环 (大)
          Column()
            .width(240).height(240)
            .borderRadius(120)
            .border({ width: 1, color: ThemeProvider.isDark ? '#33415530' : '#E2E8F040' })
            .position({ x: '50%', y: '50%' })
            .markAnchor({ x: '50%', y: '50%' })

          Canvas(this.canvasCtx)
            .width(220)
            .height(220)
            .onReady(() => { this.drawProgress() })

          Column() {
            Text(this.formatTime())
              .fontSize(48)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.isPaused ? '#F59E0B' : (this.focusActive ? COLOR_TEXT_PRIMARY : COLOR_TEXT_PRIMARY))
              .fontFamily('monospace')
              .letterSpacing(3)
              .opacity(this.isPaused ? 0.65 : 1)

            Text(this.isPaused ? '已暂停' : (this.focusActive ? (this.isBreak ? '让大脑休息片刻' : '深度专注中...') : '准备开始'))
              .fontSize(13)
              .fontColor(this.isPaused ? '#F59E0B' : COLOR_TEXT_TERTIARY)
              .fontWeight(this.isPaused ? FontWeight.Medium : FontWeight.Normal)
              .margin({ top: 6 })
          }
          .width(220)
          .height(220)
          .justifyContent(FlexAlign.Center)
        }
        .margin({ bottom: 24 })

        // ── 时长选择器（未运行时） ──
        if (!this.focusActive) {
          Column() {
            Text('选择专注时长')
              .fontSize(11)
              .fontColor(COLOR_TEXT_TERTIARY)
              .fontWeight(FontWeight.Medium)
              .margin({ bottom: 10 })
              .alignSelf(ItemAlign.Start)

            Row({ space: 8 }) {
              ForEach(DURATION_OPTIONS, (min: number) => {
                Button() {
                  Text(`${min}分`)
                    .fontSize(13)
                    .fontWeight(this.localDuration === min ? FontWeight.Bold : FontWeight.Medium)
                    .fontColor(this.localDuration === min ? '#FFFFFF' : ThemeProvider.textSecondary)
                }
                .height(36)
                .borderRadius(18)
                .backgroundColor(this.localDuration === min
                  ? (this.isBreak ? COLOR_BREAK : COLOR_FOCUS)
                  : ThemeProvider.glassBgSubtle)
                .border({
                  width: this.localDuration === min ? 0 : 1,
                  color: ThemeProvider.isDark ? '#334155' : '#E2E8F0'
                })
                .shadow(this.localDuration === min
                  ? { radius: 10, color: (this.isBreak ? COLOR_BREAK : COLOR_FOCUS) + '35', offsetX: 0, offsetY: 4 }
                  : { radius: 0, color: '#00000000', offsetX: 0, offsetY: 0 })
                .layoutWeight(1)
                .scale({ x: this.localDuration === min ? 1.04 : 1, y: this.localDuration === min ? 1.04 : 1 })
                .animation({ duration: 200, curve: curves.springCurve(0, 1, 200, 15) })
                .onClick(() => { this.localDuration = min; HapticService.light() })
              })
            }
            .width('100%')
          }
          .width('100%')
          .margin({ bottom: 18 })
        }

        // ── 环境音选择器 ──
        Column() {
          Text('环境音 · 辅助专注')
            .fontSize(11)
            .fontColor(COLOR_TEXT_TERTIARY)
            .fontWeight(FontWeight.Medium)
            .margin({ bottom: 10 })
            .alignSelf(ItemAlign.Start)

          Scroll() {
            Row() {
              ForEach(AMBIENT_SOUNDS, (sound: AmbientSound) => {
                Column() {
                  Text(sound.icon)
                    .fontSize(22)
                    .margin({ bottom: 4 })
                  Text(sound.name)
                    .fontSize(10)
                    .fontWeight(this.selectedSoundId === sound.id ? FontWeight.Bold : FontWeight.Medium)
                    .fontColor(this.selectedSoundId === sound.id
                      ? (this.isBreak ? COLOR_BREAK : COLOR_FOCUS)
                      : COLOR_TEXT_TERTIARY)
                    .maxLines(1)
                }
                .width(58)
                .height(64)
                .justifyContent(FlexAlign.Center)
                .backgroundColor(this.selectedSoundId === sound.id
                  ? (this.isBreak ? COLOR_BREAK_LIGHT : COLOR_FOCUS_LIGHT)
                  : ThemeProvider.glassBgSubtle)
                .borderRadius(RADIUS_LG)
                .border({
                  width: this.selectedSoundId === sound.id ? 1.5 : 0.5,
                  color: this.selectedSoundId === sound.id
                    ? (this.isBreak ? COLOR_BREAK : COLOR_FOCUS) + '50'
                    : ThemeProvider.isDark ? '#334155' : '#E2E8F0'
                })
                .shadow(this.selectedSoundId === sound.id
                  ? { radius: 8, color: (this.isBreak ? COLOR_BREAK : COLOR_FOCUS) + '20', offsetX: 0, offsetY: 3 }
                  : { radius: 0, color: '#00000000', offsetX: 0, offsetY: 0 })
                .margin({ right: 8 })
                .onClick(() => {
                  this.selectedSoundId = sound.id
                  AudioFocusService.playSound(sound)
                  if (sound.id !== 'none' && !this.isBreathing) HapticService.light()
                })
              })
            }
            .padding({ left: 4, right: 4 })
          }
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
          .width('100%')
        }
        .width('100%')
        .margin({ bottom: 20 })

        // ── 主操作按钮 ──
        Column() {
          Button() {
            Row() {
              if (this.isPaused) {
                Text('▶')
                  .fontSize(18).fontColor('#FFFFFF').margin({ right: 8 })
                Text('继续专注')
                  .fontSize(15).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
              } else if (this.focusActive) {
                Text('⏸')
                  .fontSize(18).fontColor('#FFFFFF').margin({ right: 8 })
                Text('暂停')
                  .fontSize(15).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
              } else {
                Text(ICON_LIGHTNING)
                  .fontSize(18).fontColor('#FFFFFF').margin({ right: 8 })
                Text('开始专注')
                  .fontSize(15).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
              }
            }
          }
          .width('100%')
          .height(52)
          .linearGradient({
            angle: 135,
            colors: this.isPaused
              ? [['#F59E0B', 0], ['#D97706', 1]]
              : (!this.isBreak
                ? [['#6366F1', 0], ['#8B5CF6', 1]]
                : [['#10B981', 0], ['#34D399', 1]])
          })
          .borderRadius(26)
          .shadow({
            radius: 20,
            color: this.isPaused ? '#F59E0B35' : (!this.isBreak ? '#6366F140' : '#10B98140'),
            offsetX: 0,
            offsetY: 10
          })
          .onClick(() => {
            if (this.isPaused) { this.handleResume() }
            else if (this.focusActive) { this.handlePause() }
            else { this.handleStart() }
          })

          // 停止按钮（运行中时显示）
          if (this.focusActive) {
            Button() {
              Text('⏹ 结束计时')
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor(ThemeProvider.isDark ? '#FCA5A5' : '#EF4444')
            }
            .width('100%')
            .height(42)
            .backgroundColor(ThemeProvider.isDark ? '#7F1D1D15' : '#FEF2F2')
            .borderRadius(21)
            .border({ width: 1, color: ThemeProvider.isDark ? '#EF444430' : '#FECACA' })
            .margin({ top: 10 })
            .onClick(() => { this.handleStop() })
          }

          // 激励语
          if (this.focusActive && !this.isPaused) {
            Text(this.isBreak
              ? '休息是为了走更远的路，让知识沉淀下来 ☕'
              : '保持专注，你正在构建深层神经连接 🧠')
              .fontSize(11)
              .fontColor(COLOR_TEXT_TERTIARY)
              .textAlign(TextAlign.Center)
              .lineHeight(18)
              .margin({ top: 14 })
              .opacity(this.isBreathing ? 0.6 + Math.sin(this.breathPhase * 0.5) * 0.2 : 0.7)
          }
        }
        .width('100%')
      }
      .width('100%')
      .padding(24)
      .backgroundColor(ThemeProvider.glassBgStrong)
      .backdropBlur(BACKDROP_BLUR_MD)
      .borderRadius(RADIUS_2XL)
      .shadow(SHADOW_CARD_PREMIUM)
      .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
      .opacity(this.entranceOpacity)
      .scale({ x: this.entranceScale, y: this.entranceScale })
    }
    .width('100%')
    .padding({ left: 20, right: 20 })
    .alignContent(Alignment.Center)
  }

  private handleStart(): void {
    HapticService.light()
    const title = this.courseTitle || this.currentCourse || '专注学习'
    FocusTimerService.startTimer(this.localDuration, title, true)
    this.startBreathing()
    if (this.selectedSoundId !== 'none') {
      const sound = AMBIENT_SOUNDS.find(s => s.id === this.selectedSoundId)
      if (sound) AudioFocusService.playSound(sound)
    }
  }

  private handlePause(): void {
    FocusTimerService.pauseTimer()
    this.stopBreathing()
    AudioFocusService.stop()
  }

  private handleResume(): void {
    HapticService.light()
    FocusTimerService.resumeTimer()
    this.startBreathing()
    if (this.selectedSoundId !== 'none') {
      const sound = AMBIENT_SOUNDS.find(s => s.id === this.selectedSoundId)
      if (sound) AudioFocusService.playSound(sound)
    }
  }

  private handleStop(): void {
    FocusTimerService.stopTimer()
    this.localSessions = FocusTimerService.getSessionCount()
    this.stopBreathing()
    AudioFocusService.stop()
  }

  // ═══ 呼吸灯动画 ═══
  private startBreathing(): void {
    this.isBreathing = true
    this.breathPhase = 0
    if (this.breathAnimId) clearInterval(this.breathAnimId)
    this.breathAnimId = setInterval(() => {
      this.breathPhase += 0.08
      if (this.breathPhase > Math.PI * 2) this.breathPhase -= Math.PI * 2
    }, 50)
  }

  private stopBreathing(): void {
    this.isBreathing = false
    if (this.breathAnimId) {
      clearInterval(this.breathAnimId)
      this.breathAnimId = 0
    }
  }

  private startLocalRefresh(): void {
    this.localRefreshId = setInterval(() => {
      this.drawProgress()
      if (FocusTimerService.consumeCompletion()) {
        this.showCompletionDialog()
      }
      const count = FocusTimerService.getSessionCount()
      if (count !== this.localSessions) {
        this.localSessions = count
      }
    }, 500)
  }

  private stopLocalRefresh(): void {
    if (this.localRefreshId) {
      clearInterval(this.localRefreshId)
      this.localRefreshId = 0
    }
  }

  private showCompletionDialog(): void {
    const isFocusDone = FocusTimerService.getIsFocusMode()
    const sessionCount = FocusTimerService.getSessionCount()
    const longestMin = isFocusDone ? this.localDuration : 0
    GamificationService.onFocusSessionCompleted(sessionCount, longestMin)

    this.dialogController = new CustomDialogController({
      builder: FocusCompleteDialog({
        isFocusMode: isFocusDone,
        sessionCount: FocusTimerService.getSessionCount(),
        courseTitle: FocusTimerService.getCourseTitle(),
        onStartBreak: async () => {
          await FocusTimerService.switchToBreak()
          this.localDuration = BREAK_DEFAULT_MINUTES
          this.localSessions = FocusTimerService.getSessionCount()
        },
        onStartNextFocus: async () => {
          await FocusTimerService.switchToFocus()
          this.localDuration = FOCUS_DEFAULT_MINUTES
        },
        onDismiss: () => {
          this.localSessions = FocusTimerService.getSessionCount()
        }
      }),
      autoCancel: false,
      alignment: DialogAlignment.Center,
      customStyle: true
    })
    this.dialogController.open()
  }

  private formatTime(): string {
    const sec = this.focusActive ? this.remainingSec : this.localDuration * 60
    const m = Math.floor(sec / 60)
    const s = sec % 60
    return `${m.toString().padStart(2, '0')}:${s.toString().padStart(2, '0')}`
  }

  private drawProgress(): void {
    const size = 220
    const cx = size / 2
    const cy = size / 2
    const radius = 85
    const lineWidth = 10
    const currentProgress = this.focusActive ? this.progress : 1
    const activeColor = !this.isBreak ? COLOR_FOCUS : COLOR_BREAK

    this.canvasCtx.clearRect(0, 0, size, size)

    // 呼吸灯光晕（专注进行中时）
    if (this.focusActive && !this.isBreak && this.isBreathing) {
      const breathAlpha = 0.06 + Math.sin(this.breathPhase) * 0.05
      const breathRadius = radius + 25 + Math.sin(this.breathPhase) * 12
      const gradient = this.canvasCtx.createRadialGradient(cx, cy, radius - 5, cx, cy, breathRadius)
      gradient.addColorStop(0, activeColor + '00')
      gradient.addColorStop(0.5, activeColor + Math.round(breathAlpha * 255).toString(16).padStart(2, '0'))
      gradient.addColorStop(1, activeColor + '00')
      this.canvasCtx.beginPath()
      this.canvasCtx.arc(cx, cy, breathRadius, 0, 2 * Math.PI)
      this.canvasCtx.fillStyle = gradient
      this.canvasCtx.fill()
    }

    // 装饰虚线外环
    this.canvasCtx.beginPath()
    this.canvasCtx.arc(cx, cy, radius + 20, 0, 2 * Math.PI)
    this.canvasCtx.setLineDash([3, 10])
    this.canvasCtx.strokeStyle = ThemeProvider.isDark ? '#33415560' : '#CBD5E1'
    this.canvasCtx.lineWidth = 1
    this.canvasCtx.stroke()
    this.canvasCtx.setLineDash([])

    // 外发光环
    const glowAlpha = this.isBreathing ? '20' : '14'
    const glowWidth = this.isBreathing ? lineWidth + 10 + Math.sin(this.breathPhase) * 3 : lineWidth + 6
    this.canvasCtx.beginPath()
    this.canvasCtx.arc(cx, cy, radius, 0, 2 * Math.PI)
    this.canvasCtx.strokeStyle = activeColor + glowAlpha
    this.canvasCtx.lineWidth = glowWidth
    this.canvasCtx.lineCap = 'round'
    this.canvasCtx.stroke()

    // 背景环
    this.canvasCtx.beginPath()
    this.canvasCtx.arc(cx, cy, radius, 0, 2 * Math.PI)
    this.canvasCtx.strokeStyle = ThemeProvider.isDark ? '#334155' : '#F1F5F9'
    this.canvasCtx.lineWidth = lineWidth
    this.canvasCtx.lineCap = 'round'
    this.canvasCtx.stroke()

    // 进度弧
    if (currentProgress < 1) {
      this.canvasCtx.beginPath()
      const startAngle = -Math.PI / 2
      const endAngle = startAngle + 2 * Math.PI * (1 - currentProgress)
      this.canvasCtx.arc(cx, cy, radius, startAngle, endAngle)
      this.canvasCtx.strokeStyle = activeColor
      this.canvasCtx.lineWidth = lineWidth
      this.canvasCtx.lineCap = 'round'
      this.canvasCtx.stroke()

      // 前缘发光圆点
      const leadX = cx + radius * Math.cos(endAngle)
      const leadY = cy + radius * Math.sin(endAngle)
      // 外层辉光
      this.canvasCtx.beginPath()
      this.canvasCtx.arc(leadX, leadY, 7, 0, 2 * Math.PI)
      this.canvasCtx.fillStyle = activeColor + '35'
      this.canvasCtx.fill()
      // 内层亮核
      this.canvasCtx.beginPath()
      this.canvasCtx.arc(leadX, leadY, 3.5, 0, 2 * Math.PI)
      this.canvasCtx.fillStyle = activeColor
      this.canvasCtx.fill()
    }

    // 中心圆点（呼吸时脉动）
    const dotRadius = this.isBreathing ? 4 + Math.sin(this.breathPhase) * 1.2 : 3.5
    this.canvasCtx.beginPath()
    this.canvasCtx.arc(cx, cy, dotRadius, 0, 2 * Math.PI)
    this.canvasCtx.fillStyle = activeColor
    this.canvasCtx.fill()
  }
}
