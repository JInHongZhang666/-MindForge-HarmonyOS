import {
  COLOR_Q1, COLOR_Q2, COLOR_Q3, COLOR_PRIMARY,
  SHADOW_GLOW_Q1, SHADOW_GLOW_Q2, SHADOW_GLOW_Q3, SHADOW_LG, SHADOW_BTN_GLOW,
  RADIUS_3XL, DURATION_PRESS, PRESS_SCALE
} from '../common/constants'
import { ThemeProvider } from '../common/ThemeProvider'
import { curves } from '@kit.ArkUI'

/**
 * GradientButton — themed CTA button with gradient background.
 * Themes: q1 (purple), q2 (orange), q3 (green), primary (brand)
 * Variants: filled (default), outline (gradient border)
 * Sizes: sm (40h), md (48h), lg (54h)
 */
@Component
export struct GradientButton {
  @Prop label: string = '按钮'
  @Prop theme: string = 'primary'
  @Prop btnSize: string = 'md'
  @Prop variant: string = 'filled'
  @Prop iconLeft: string = ''
  @Prop isEnabled: boolean = true
  @State pressed: boolean = false
  onTap?: () => void

  build() {
    if (this.variant === 'outline') {
      Button() {
        Row() {
          if (this.iconLeft) {
            Text(this.iconLeft)
              .fontSize(this.resolveFontSize())
              .margin({ right: 6 })
          }
          Text(this.label)
            .fontSize(this.resolveFontSize())
            .fontWeight(FontWeight.Medium)
        }
      }
      .width(this.btnSize === 'sm' ? 'auto' : this.btnSize === 'lg' ? '92%' : '88%')
      .height(this.resolveHeight())
      .borderRadius(this.resolveHeight() / 2)
      .backgroundColor(ThemeProvider.isDark ? 'transparent' : '#FFFFFF')
      .border({ width: 1.5, color: this.resolveOutlineColor() })
      .fontColor(this.resolveOutlineColor())
      .enabled(this.isEnabled)
      .opacity(this.isEnabled ? 1.0 : 0.5)
      .scale({ x: this.pressed ? PRESS_SCALE : 1, y: this.pressed ? PRESS_SCALE : 1 })
      .animation({ duration: this.pressed ? DURATION_PRESS : 200, curve: this.pressed ? Curve.EaseIn : curves.springCurve(0, 1, 300, 20) })
      .shadow(SHADOW_BTN_GLOW)
      .onClick(() => {
        if (this.isEnabled && this.onTap) {
          this.pressed = true
          setTimeout(() => { this.pressed = false }, DURATION_PRESS)
          this.onTap()
        }
      })
    } else {
      Button() {
        Row() {
          if (this.iconLeft) {
            Text(this.iconLeft)
              .fontSize(this.resolveFontSize())
              .margin({ right: 6 })
          }
          Text(this.label)
            .fontSize(this.resolveFontSize())
            .fontWeight(FontWeight.Medium)
            .fontColor('#FFFFFF')
        }
      }
      .width(this.btnSize === 'sm' ? 'auto' : this.btnSize === 'lg' ? '92%' : '88%')
      .height(this.resolveHeight())
      .borderRadius(this.resolveHeight() / 2)
      .linearGradient({
        angle: 135,
        colors: this.resolveGradient()
      })
      .shadow(this.resolveShadow())
      .enabled(this.isEnabled)
      .opacity(this.isEnabled ? 1.0 : 0.5)
      .scale({ x: this.pressed ? PRESS_SCALE : 1, y: this.pressed ? PRESS_SCALE : 1 })
      .animation({ duration: this.pressed ? DURATION_PRESS : 200, curve: this.pressed ? Curve.EaseIn : curves.springCurve(0, 1, 300, 20) })
      .onClick(() => {
        if (this.isEnabled && this.onTap) {
          this.pressed = true
          setTimeout(() => { this.pressed = false }, DURATION_PRESS)
          this.onTap()
        }
      })
    }
  }

  private resolveOutlineColor(): string {
    switch (this.theme) {
      case 'q1': return COLOR_Q1
      case 'q2': return COLOR_Q2
      case 'q3': return COLOR_Q3
      default: return COLOR_PRIMARY
    }
  }

  private resolveHeight(): number {
    switch (this.btnSize) {
      case 'sm': return 40
      case 'lg': return 54
      default: return 48
    }
  }

  private resolveFontSize(): number {
    switch (this.btnSize) {
      case 'sm': return 13
      case 'lg': return 16
      default: return 15
    }
  }

  private resolveGradient(): [string, number][] {
    switch (this.theme) {
      case 'q1': return [[COLOR_Q1, 0], [ThemeProvider.isDark ? '#A78BFA' : '#8B5CF6', 1]]
      case 'q2': return [[COLOR_Q2, 0], [ThemeProvider.isDark ? '#FBBF24' : '#FB923C', 1]]
      case 'q3': return [[COLOR_Q3, 0], [ThemeProvider.isDark ? '#6EE7B7' : '#34D399', 1]]
      default: return [[COLOR_PRIMARY, 0], [ThemeProvider.isDark ? '#A78BFA' : '#8B5CF6', 1]]
    }
  }

  private resolveShadow(): ShadowOptions {
    switch (this.theme) {
      case 'q1': return SHADOW_GLOW_Q1
      case 'q2': return SHADOW_GLOW_Q2
      case 'q3': return SHADOW_GLOW_Q3
      default: return {
        radius: 16,
        color: ThemeProvider.isDark ? '#6366F120' : '#6366F140',
        offsetX: 0,
        offsetY: 8
      }
    }
  }
}

interface ShadowOptions {
  radius: number
  color: string
  offsetX: number
  offsetY: number
}
