import {
  GRADIENT_DECOR_BRAND, GRADIENT_DECOR_Q1, GRADIENT_DECOR_Q2, GRADIENT_DECOR_Q3,
  GRADIENT_DECOR_DARK_BRAND, GRADIENT_DECOR_DARK_Q1, GRADIENT_DECOR_DARK_Q2, GRADIENT_DECOR_DARK_Q3,
  GRADIENT_ACCENT_PRIMARY, GRADIENT_ACCENT_Q1, GRADIENT_ACCENT_Q2, GRADIENT_ACCENT_Q3,
  SHADOW_CARD_PREMIUM, SHADOW_CARD_RAISED,
  RADIUS_XL, RADIUS_2XL, RADIUS_LG,
  DECOR_ORB_SIZE_LG, DECOR_ORB_SIZE_MD, DECOR_ORB_SIZE_SM,
  COLOR_TEXT_PRIMARY, COLOR_TEXT_TERTIARY,
  DURATION_NORMAL, CURVE_SPRING, CURVE_SMOOTH
} from './constants'
import { curves } from '@kit.ArkUI'
import { ThemeProvider } from './ThemeProvider'

// ═══════════════════════════════════════════
// PremiumStyles — 共享高级 UI @Builder 工具集
// ═══════════════════════════════════════════

/**
 * PageBackgroundDecor — 页面装饰性渐变光晕球
 * 在每个页面背景中放置 2-3 个大圆渐变球，提供视觉深度
 * @param qIndex: -1(brand), 0(Q1紫), 1(Q2橙), 2(Q3绿)
 */
@Component
export struct PageBackgroundDecor {
  @Prop qIndex: number = -1
  @Prop opacityMultiplier: number = 1.0

  build() {
    Stack() {
      // 左上角大光晕球
      Column()
        .width(DECOR_ORB_SIZE_LG)
        .height(DECOR_ORB_SIZE_LG)
        .borderRadius(DECOR_ORB_SIZE_LG / 2)
        .linearGradient({
          angle: 135,
          colors: this.getDecorGradient(0)
        })
        .opacity(0.12 * this.opacityMultiplier)
        .blur(40)
        .position({ x: '-15%', y: '-8%' })

      // 右下角中等光晕球
      Column()
        .width(DECOR_ORB_SIZE_MD)
        .height(DECOR_ORB_SIZE_MD)
        .borderRadius(DECOR_ORB_SIZE_MD / 2)
        .linearGradient({
          angle: 225,
          colors: this.getDecorGradient(1)
        })
        .opacity(0.08 * this.opacityMultiplier)
        .blur(35)
        .position({ x: '70%', y: '55%' })

      // 中部小光晕球
      Column()
        .width(DECOR_ORB_SIZE_SM)
        .height(DECOR_ORB_SIZE_SM)
        .borderRadius(DECOR_ORB_SIZE_SM / 2)
        .linearGradient({
          angle: 180,
          colors: this.getDecorGradient(2)
        })
        .opacity(0.06 * this.opacityMultiplier)
        .blur(25)
        .position({ x: '55%', y: '20%' })
    }
    .width('100%')
    .height('100%')
    .position({ x: 0, y: 0 })
    .zIndex(-1)
  }

  private getDecorGradient(index: number): [string, number][] {
    if (ThemeProvider.isDark) {
      const darkGradients: string[][] = [
        GRADIENT_DECOR_DARK_BRAND,
        GRADIENT_DECOR_DARK_Q1,
        GRADIENT_DECOR_DARK_Q2,
        GRADIENT_DECOR_DARK_Q3,
      ]
      const g = darkGradients[Math.min(this.qIndex + 1, 3)]
      return [[g[0], 0], [g[1], 1]]
    }
    const gradients: string[][] = [
      GRADIENT_DECOR_BRAND,
      GRADIENT_DECOR_Q1,
      GRADIENT_DECOR_Q2,
      GRADIENT_DECOR_Q3,
    ]
    const g = gradients[Math.min(this.qIndex + 1, 3)]
    return [[g[0], 0], [g[1], 1]]
  }
}

/**
 * PremiumCard — 高级卡片
 * Stack 叠加：内容 + 顶部 3px 渐变色带 + 高级阴影
 * @param accentGradient: 顶部色带渐变
 * @param withGlow: 是否添加发光效果
 */
@Component
export struct PremiumCard {
  @Prop accentGradient: string = 'q1'
  @Prop cardPadding: number = 16
  @Prop withGlow: boolean = false
  @BuilderParam content?: () => void

  build() {
    Stack() {
      // 基础卡片
      Column() {
        if (this.content) {
          this.content()
        }
      }
      .width('100%')
      .padding(this.cardPadding)
      .backgroundColor(ThemeProvider.cardPremiumBg)
      .borderRadius(RADIUS_2XL)
      .shadow(this.withGlow ? this.resolveGlowShadow() : SHADOW_CARD_PREMIUM)
      .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })

      // 顶部 3px 渐变色带
      Column()
        .width('100%')
        .height(3)
        .linearGradient({
          angle: 90,
          colors: this.resolveAccentGradient()
        })
        .borderRadius({ topLeft: RADIUS_2XL, topRight: RADIUS_2XL, bottomLeft: 0, bottomRight: 0 })
        .position({ x: 0, y: 0 })
    }
    .width('100%')
  }

  private resolveAccentGradient(): [string, number][] {
    switch (this.accentGradient) {
      case 'q1': return [[GRADIENT_ACCENT_Q1[0], 0], [GRADIENT_ACCENT_Q1[1], 1]]
      case 'q2': return [[GRADIENT_ACCENT_Q2[0], 0], [GRADIENT_ACCENT_Q2[1], 1]]
      case 'q3': return [[GRADIENT_ACCENT_Q3[0], 0], [GRADIENT_ACCENT_Q3[1], 1]]
      default: return [[GRADIENT_ACCENT_PRIMARY[0], 0], [GRADIENT_ACCENT_PRIMARY[1], 1]]
    }
  }

  private resolveGlowShadow(): ShadowOptions {
    switch (this.accentGradient) {
      case 'q1': return { radius: 20, color: '#6366F120', offsetX: 0, offsetY: 8 }
      case 'q2': return { radius: 20, color: '#F9731620', offsetX: 0, offsetY: 8 }
      case 'q3': return { radius: 20, color: '#10B98120', offsetX: 0, offsetY: 8 }
      default: return { radius: 20, color: '#6366F115', offsetX: 0, offsetY: 8 }
    }
  }
}

/**
 * SectionHeader — 分区标题
 * 图标 + 标题 + 可选计数徽章 + 左侧 2px 渐变色条
 */
@Component
export struct SectionHeader {
  @Prop icon: string = ''
  @Prop title: string = ''
  @Prop count: number = -1
  @Prop accentColor: string = '#6366F1'
  @Prop showAccent: boolean = true

  build() {
    Row() {
      // 左侧 2px 渐变色条
      if (this.showAccent) {
        Column()
          .width(2)
          .height(18)
          .borderRadius(1)
          .backgroundColor(this.accentColor)
          .margin({ right: 10 })
      }

      if (this.icon) {
        Text(this.icon)
          .fontSize(16)
          .fontColor(this.accentColor)
          .margin({ right: 8 })
      }

      Text(this.title)
        .fontSize(14)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLOR_TEXT_PRIMARY)

      if (this.count >= 0) {
        Text(`${this.count}`)
          .fontSize(11)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .padding({ left: 7, right: 7, top: 2, bottom: 2 })
          .backgroundColor(this.accentColor)
          .borderRadius(10)
          .margin({ left: 8 })
      }

      Blank()
    }
    .width('100%')
    .margin({ bottom: 12 })
  }
}

/**
 * AnimatedCounter — 带动画的数字递增
 * 在 build 中显示目标值，通过 aboutToAppear 触发动画
 */
@Component
export struct AnimatedCounter {
  @Prop targetValue: number = 0
  @Prop fontSize: number = 20
  @Prop fontColor: string = COLOR_TEXT_PRIMARY
  @Prop suffix: string = ''
  @Prop prefix: string = ''
  @State displayValue: number = 0
  private animTimer: number = 0

  aboutToAppear(): void {
    this.animateToTarget()
  }

  build() {
    Text(`${this.prefix}${this.displayValue}${this.suffix}`)
      .fontSize(this.fontSize)
      .fontWeight(FontWeight.Bold)
      .fontColor(this.fontColor)
      .fontFamily('monospace')
  }

  aboutToDisappear(): void {
    if (this.animTimer) {
      clearInterval(this.animTimer)
      this.animTimer = 0
    }
  }

  private animateToTarget(): void {
    if (this.displayValue >= this.targetValue) {
      this.displayValue = this.targetValue
      return
    }
    const step = Math.max(1, Math.floor((this.targetValue - this.displayValue) / 20))
    this.animTimer = setInterval(() => {
      if (this.displayValue < this.targetValue) {
        this.displayValue = Math.min(this.displayValue + step, this.targetValue)
      } else {
        clearInterval(this.animTimer)
        this.animTimer = 0
      }
    }, 30)
  }
}

/**
 * PressScale — 按压缩放容器
 * 包裹任何可点击元素，提供缩放反馈
 */
@Component
export struct PressScale {
  @Prop scaleTo: number = 0.96
  @Prop duration: number = 100
  @BuilderParam content?: () => void
  @State currentScale: number = 1

  build() {
    Column() {
      if (this.content) {
        this.content()
      }
    }
    .scale({ x: this.currentScale, y: this.currentScale })
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) {
        animateTo({ duration: this.duration, curve: Curve.EaseIn }, () => {
          this.currentScale = this.scaleTo
        })
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        animateTo({ duration: 200, curve: curves.springCurve(0, 1, 300, 20) }, () => {
          this.currentScale = 1
        })
      }
    })
  }
}

/**
 * FadeSlideIn — 淡入+滑入容器
 * 用于包裹需要入场动画的内容
 */
@Component
export struct FadeSlideIn {
  @Prop delay: number = 0
  @Prop duration: number = 400
  @Prop slideFrom: number = 20
  @BuilderParam content?: () => void
  @State opacity: number = 0
  @State translateY: number = 20

  aboutToAppear(): void {
    setTimeout(() => {
      animateTo({ duration: this.duration, curve: curves.cubicBezierCurve(0.16, 1, 0.3, 1) }, () => {
        this.opacity = 1
        this.translateY = 0
      })
    }, this.delay)
  }

  build() {
    Column() {
      if (this.content) {
        this.content()
      }
    }
    .opacity(this.opacity)
    .translate({ y: this.translateY })
  }
}

/**
 * PulseDecor — 呼吸脉冲装饰元素
 * 用于光晕球等背景装饰
 */
@Component
export struct PulseDecor {
  @BuilderParam content?: () => void
  @State pulsePhase: number = 0
  private timer: number = 0

  aboutToAppear(): void {
    this.timer = setInterval(() => {
      this.pulsePhase = (this.pulsePhase + 0.05) % (2 * Math.PI)
    }, 50)
  }

  aboutToDisappear(): void {
    if (this.timer) {
      clearInterval(this.timer)
      this.timer = 0
    }
  }

  build() {
    Column() {
      if (this.content) {
        this.content()
      }
    }
    .opacity(1 + Math.sin(this.pulsePhase) * 0.15)
    .scale({ x: 1 + Math.sin(this.pulsePhase) * 0.03, y: 1 + Math.sin(this.pulsePhase) * 0.03 })
  }
}

interface ShadowOptions {
  radius: number
  color: string
  offsetX: number
  offsetY: number
}
