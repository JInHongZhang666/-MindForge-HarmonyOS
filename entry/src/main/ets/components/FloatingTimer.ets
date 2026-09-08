import {
  APPKV_FOCUS_ACTIVE, APPKV_FOCUS_REMAINING, APPKV_FOCUS_PROGRESS,
  APPKV_FOCUS_IS_BREAK, APPKV_FOCUS_COURSE, APPKV_FOCUS_PAUSED,
  COLOR_FOCUS, COLOR_BREAK,
  COLOR_TEXT_PRIMARY, COLOR_TEXT_SECONDARY,
  COLOR_TEXT_TERTIARY, SHADOW_LG, RADIUS_XL, RADIUS_2XL,
  GLASS_BG_STRONG, GLASS_BG_STRONG_DARK, BACKDROP_BLUR_MD
} from '../common/constants'
import { ThemeProvider } from '../common/ThemeProvider'
import { ICON_CLOSE } from '../common/Icons'
import { FocusTimerService } from '../service/FocusTimerService'

interface Position {
  x: number
  y: number
}

@Component
export struct FloatingTimer {
  @StorageProp(APPKV_FOCUS_ACTIVE) isActive: boolean = false
  @StorageProp(APPKV_FOCUS_REMAINING) remainingSec: number = 0
  @StorageProp(APPKV_FOCUS_PROGRESS) progress: number = 1
  @StorageProp(APPKV_FOCUS_IS_BREAK) isBreak: boolean = false
  @StorageProp(APPKV_FOCUS_COURSE) courseTitle: string = ''
  @StorageProp(APPKV_FOCUS_PAUSED) isPaused: boolean = false
  @State offsetX: number = 16
  @State offsetY: number = 120
  @State showPopup: boolean = false
  private dragStartX: number = 0
  private dragStartY: number = 0
  private canvasSettings: RenderingContextSettings = new RenderingContextSettings(true)
  private canvasCtx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.canvasSettings)
  onTap?: () => void

  build() {
    if (this.isActive) {
      if (!this.showPopup) {
        this.FloatingBubble()
      } else {
        Stack({ alignContent: Alignment.TopStart }) {
          this.FloatingBubble()
          this.PopupPanel()
        }
        .width('100%')
        .height('100%')
        .zIndex(999)
      }
    }
  }

  @Builder
  FloatingBubble() {
    Stack() {
      Canvas(this.canvasCtx)
        .width(56)
        .height(56)
        .onReady(() => { this.drawMiniRing() })

      Column() {
        Text(this.formatMinutes())
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.isBreak ? COLOR_BREAK : COLOR_FOCUS)
          .fontFamily('monospace')
        Text(this.isPaused ? '已暂停' : (this.isBreak ? '休息' : '专注'))
          .fontSize(8)
          .fontColor(this.isPaused ? '#F59E0B' : COLOR_TEXT_TERTIARY)
      }
      .width(56)
      .height(56)
      .justifyContent(FlexAlign.Center)
    }
    .width(56)
    .height(56)
    .borderRadius(28)
    .backgroundColor(ThemeProvider.glassBgStrong)
    .backdropBlur(BACKDROP_BLUR_MD)
    .shadow({ radius: 16, color: this.isBreak ? '#10B98130' : '#6366F130', offsetX: 0, offsetY: 4 })
    .border({ width: 1.5, color: this.isPaused ? '#F59E0B' : (this.isBreak ? '#10B981' : '#6366F1') })
    .position({ x: this.offsetX, y: this.offsetY })
    .zIndex(999)
    .gesture(
      GestureGroup(GestureMode.Exclusive,
        TapGesture()
          .onAction(() => {
            animateTo({ duration: 200, curve: Curve.EaseOut }, () => {
              this.showPopup = !this.showPopup
            })
          }),
        PanGesture({ direction: PanDirection.All, distance: 10 })
          .onActionStart(() => {
            this.dragStartX = this.offsetX
            this.dragStartY = this.offsetY
          })
          .onActionUpdate((event: GestureEvent) => {
            this.offsetX = Math.max(4, Math.min(this.dragStartX + event.offsetX, 320))
            this.offsetY = Math.max(60, Math.min(this.dragStartY + event.offsetY, 700))
          })
      )
    )
  }

  @Builder
  PopupPanel() {
    Column()
      .width('100%')
      .height('100%')
      .backgroundColor('#00000030')
      .onClick(() => {
        animateTo({ duration: 150, curve: Curve.EaseIn }, () => {
          this.showPopup = false
        })
      })

    Column() {
      // ── 头部 ──
      Row() {
        Stack() {
          Column()
            .width(36)
            .height(36)
            .borderRadius(18)
            .linearGradient({
              angle: 135,
              colors: [[this.isBreak ? '#10B981' : '#6366F1', 0], [this.isBreak ? '#059669' : '#4F46E5', 1]]
            })
          Text(this.isBreak ? '☕' : '◷')
            .fontSize(18)
        }
        .margin({ right: 10 })

        Column() {
          Text(this.isPaused ? '计时已暂停' : (this.isBreak ? '休息中' : '专注进行中'))
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_TEXT_PRIMARY)
          if (this.courseTitle) {
            Text(this.courseTitle)
              .fontSize(11)
              .fontColor(COLOR_TEXT_TERTIARY)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Button() {
          Text(ICON_CLOSE)
            .fontSize(13)
            .fontColor(COLOR_TEXT_TERTIARY)
        }
        .type(ButtonType.Circle)
        .width(28)
        .height(28)
        .backgroundColor(ThemeProvider.bgAlt)
        .onClick(() => {
          animateTo({ duration: 150, curve: Curve.EaseIn }, () => {
            this.showPopup = false
          })
        })
      }
      .width('100%')

      Divider().height(0.5).color(ThemeProvider.isDark ? '#334155' : '#E2E8F0').margin({ top: 14, bottom: 14 })

      // ── 计时器大字 ──
      Column() {
        Text(this.formatMinutes())
          .fontSize(36)
          .fontWeight(FontWeight.Bold)
          .fontFamily('monospace')
          .fontColor(this.isPaused ? '#F59E0B' : (this.isBreak ? COLOR_BREAK : COLOR_FOCUS))
          .letterSpacing(2)
          .opacity(this.isPaused ? 0.7 : 1)

        Text(this.isPaused ? '点击继续恢复计时' : `剩余约 ${Math.ceil(this.remainingSec / 60)} 分钟`)
          .fontSize(12)
          .fontColor(COLOR_TEXT_TERTIARY)
          .margin({ top: 4 })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Center)
      .padding({ top: 4, bottom: 4 })

      // ── 迷你进度条 ──
      Progress({
        value: Math.round((1 - this.progress) * 100),
        total: 100,
        type: ProgressType.Linear
      })
        .width('100%')
        .height(4)
        .color(this.isPaused ? '#F59E0B' : (this.isBreak ? COLOR_BREAK : COLOR_FOCUS))
        .backgroundColor(ThemeProvider.isDark ? '#334155' : '#F1F5F9')
        .borderRadius(2)
        .margin({ top: 12, bottom: 4 })

      Row() {
        Text(`${Math.round((1 - this.progress) * 100)}%`)
          .fontSize(10)
          .fontColor(COLOR_TEXT_TERTIARY)
      }
      .width('100%')
      .justifyContent(FlexAlign.End)

      // ── 操作按钮 ──
      Row({ space: 10 }) {
        Button() {
          Row() {
            Text(this.isPaused ? '▶' : '⏸')
              .fontSize(14)
              .margin({ right: 4 })
            Text(this.isPaused ? '继续' : '暂停')
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
          }
        }
        .type(ButtonType.Normal)
        .height(42)
        .borderRadius(RADIUS_XL)
        .backgroundColor(this.isPaused ? '#FEF3C7' : ThemeProvider.bgAlt)
        .fontColor(this.isPaused ? '#D97706' : COLOR_TEXT_SECONDARY)
        .layoutWeight(1)
        .onClick(() => {
          animateTo({ duration: 150, curve: Curve.EaseIn }, () => {
            this.showPopup = false
          })
          if (this.isPaused) {
            FocusTimerService.resumeTimer()
          } else {
            FocusTimerService.pauseTimer()
          }
        })

        Button() {
          Row() {
            Text('⏹')
              .fontSize(14)
              .margin({ right: 4 })
            Text('停止')
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
          }
        }
        .type(ButtonType.Normal)
        .height(42)
        .borderRadius(RADIUS_XL)
        .backgroundColor('#FEF2F2')
        .fontColor('#EF4444')
        .layoutWeight(1)
        .onClick(() => {
          animateTo({ duration: 150, curve: Curve.EaseIn }, () => {
            this.showPopup = false
          })
          FocusTimerService.stopTimer()
        })
      }
      .width('100%')
      .margin({ top: 16 })

      // ── 导航按钮 ──
      Button() {
        Row() {
          Text('→')
            .fontSize(15)
            .margin({ right: 6 })
          Text('进入全屏计时')
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
        }
      }
      .type(ButtonType.Normal)
      .width('100%')
      .height(42)
      .borderRadius(RADIUS_XL)
      .linearGradient({
        angle: 135,
        colors: [[this.isBreak ? '#10B981' : '#6366F1', 0], [this.isBreak ? '#059669' : '#4F46E5', 1]]
      })
      .margin({ top: 10 })
      .onClick(() => {
        animateTo({ duration: 150, curve: Curve.EaseIn }, () => {
          this.showPopup = false
        })
        if (this.onTap) this.onTap()
      })
    }
    .width(280)
    .padding(20)
    .backgroundColor(ThemeProvider.glassBgStrong)
    .backdropBlur(BACKDROP_BLUR_MD)
    .borderRadius(RADIUS_2XL)
    .shadow(SHADOW_LG)
    .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
    .position(this.calcPopupPosition())
    .zIndex(1000)
  }

  private calcPopupPosition(): Position {
    const cardW = 280
    const cardH = 330
    const bubbleSize = 56
    const margin = 8
    const screenW = 360
    const minY = 60

    let cardX = this.offsetX - (cardW - bubbleSize) / 2
    cardX = Math.max(margin, Math.min(cardX, screenW - cardW - margin))

    let cardY = this.offsetY - cardH - 12
    if (cardY < minY) {
      cardY = this.offsetY + bubbleSize + 12
    }

    const pos: Position = { x: cardX, y: cardY }
    return pos
  }

  private formatMinutes(): string {
    const m = Math.floor(this.remainingSec / 60)
    const s = this.remainingSec % 60
    return `${m.toString().padStart(2, '0')}:${s.toString().padStart(2, '0')}`
  }

  private drawMiniRing(): void {
    const size = 56
    const cx = size / 2
    const cy = size / 2
    const radius = 22
    const lineWidth = 4

    this.canvasCtx.clearRect(0, 0, size, size)

    this.canvasCtx.beginPath()
    this.canvasCtx.arc(cx, cy, radius, 0, 2 * Math.PI)
    this.canvasCtx.strokeStyle = ThemeProvider.isDark ? '#334155' : '#F1F5F9'
    this.canvasCtx.lineWidth = lineWidth
    this.canvasCtx.lineCap = 'round'
    this.canvasCtx.stroke()

    this.canvasCtx.beginPath()
    const startAngle = -Math.PI / 2
    const endAngle = startAngle + 2 * Math.PI * (1 - this.progress)
    this.canvasCtx.arc(cx, cy, radius, startAngle, endAngle)
    this.canvasCtx.strokeStyle = this.isPaused ? '#F59E0B' : (this.isBreak ? COLOR_BREAK : COLOR_FOCUS)
    this.canvasCtx.lineWidth = lineWidth
    this.canvasCtx.lineCap = 'round'
    this.canvasCtx.stroke()
  }
}
