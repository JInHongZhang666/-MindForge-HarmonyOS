import { ThemeProvider } from '../common/ThemeProvider'
import { SHADOW_SM, SHADOW_BTN_GLOW, BACKDROP_BLUR_MD, RADIUS_XL,
  DURATION_PRESS, PRESS_SCALE } from '../common/constants'
import { AppIcon } from './AppIcon'

/**
 * IconButton — unified circular icon button.
 * Variants: filled (brand bg), outline (border only), glass (blur bg),
 *           premium (gradient bg + glow)
 * Sizes: sm (36), md (44), lg (52)
 */
@Component
export struct IconButton {
  @Prop icon: string = 'star'
  @Prop variant: string = 'filled'
  @Prop btnSize: string = 'md'
  @Prop iconSize: number = 20
  @State pressed: boolean = false
  onTap?: () => void

  build() {
    Stack() {
      if (this.variant === 'premium') {
        Column()
          .width(this.resolveSize())
          .height(this.resolveSize())
          .borderRadius(RADIUS_XL)
          .linearGradient({
            angle: 135,
            colors: [['#6366F1', 0], ['#8B5CF6', 1]]
          })
          .shadow(SHADOW_BTN_GLOW)
          .scale({ x: this.pressed ? PRESS_SCALE : 1, y: this.pressed ? PRESS_SCALE : 1 })
          .animation({ duration: DURATION_PRESS, curve: Curve.EaseOut })
      } else {
        Column()
          .width(this.resolveSize())
          .height(this.resolveSize())
          .borderRadius(RADIUS_XL)
          .backgroundColor(this.resolveBg())
          .border(this.resolveBorder())
          .shadow(this.resolveShadow())
          .scale({ x: this.pressed ? PRESS_SCALE : 1, y: this.pressed ? PRESS_SCALE : 1 })
          .animation({ duration: DURATION_PRESS, curve: Curve.EaseOut })
      }

      AppIcon({ name: this.icon, iconSize: this.iconSize, color: this.resolveIconColor() })
    }
    .onClick(() => {
      this.pressed = true
      setTimeout(() => { this.pressed = false }, DURATION_PRESS)
      if (this.onTap) this.onTap()
    })
  }

  private resolveSize(): number {
    switch (this.btnSize) {
      case 'sm': return 36
      case 'lg': return 52
      default: return 44
    }
  }

  private resolveBg(): string {
    if (this.variant === 'filled') return ThemeProvider.brand
    if (this.variant === 'glass') return ThemeProvider.glassBg
    if (this.variant === 'premium') return 'transparent'
    return 'transparent'
  }

  private resolveBorder(): BorderOptions | undefined {
    if (this.variant === 'outline') {
      return { width: 1.5, color: ThemeProvider.border }
    }
    if (this.variant === 'glass') {
      return { width: 0.5, color: ThemeProvider.glassBorder }
    }
    return undefined
  }

  private resolveShadow(): ShadowOptions | undefined {
    if (this.variant === 'filled') return SHADOW_SM
    if (this.variant === 'glass') {
      return { radius: 8, color: '#00000008', offsetX: 0, offsetY: 2 }
    }
    return undefined
  }

  private resolveIconColor(): string {
    if (this.variant === 'filled' || this.variant === 'premium') return '#FFFFFF'
    return ThemeProvider.textPrimary
  }
}

interface ShadowOptions {
  radius: number
  color: string
  offsetX: number
  offsetY: number
}

interface BorderOptions {
  width: number
  color: string
}
