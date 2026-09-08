import { ThemeProvider } from '../common/ThemeProvider'
import { COLOR_PRIMARY, RADIUS_XL, SHADOW_SM, COLOR_DANGER, BACKDROP_BLUR_MD } from '../common/constants'
import { AppIcon } from './AppIcon'

/**
 * StatBadge — small stat chip used in dashboard / stat bars.
 * Variants: default (brand), warning (amber), danger (red), glass (glassmorphism)
 */
@Component
export struct StatBadge {
  @Prop icon: string = 'book'
  @Prop text: string = ''
  @Prop variant: string = 'default'

  build() {
    Row() {
      AppIcon({ name: this.icon, iconSize: 11, color: this.resolveColor() })
      Text(this.text)
        .fontSize(11)
        .fontColor(this.resolveTextColor())
        .fontWeight(FontWeight.Medium)
        .margin({ left: 4 })
    }
    .padding({ left: 12, right: 12, top: 8, bottom: 8 })
    .backgroundColor(this.resolveBg())
    .borderRadius(RADIUS_XL)
    .shadow(this.variant === 'glass'
      ? { radius: 6, color: '#00000008', offsetX: 0, offsetY: 2 }
      : SHADOW_SM)
    .backdropBlur(this.variant === 'glass' ? BACKDROP_BLUR_MD : 0)
    .border(this.variant === 'glass'
      ? { width: 0.5, color: ThemeProvider.glassBorderStrong }
      : {})
  }

  private resolveColor(): string {
    switch (this.variant) {
      case 'danger': return COLOR_DANGER
      case 'warning': return '#F59E0B'
      case 'glass': return ThemeProvider.textSecondary
      default: return COLOR_PRIMARY
    }
  }

  private resolveTextColor(): string {
    switch (this.variant) {
      case 'danger': return COLOR_DANGER
      case 'warning': return '#D97706'
      case 'glass': return ThemeProvider.textPrimary
      default: return ThemeProvider.textSecondary
    }
  }

  private resolveBg(): string {
    switch (this.variant) {
      case 'danger': return '#FEF2F2'
      case 'warning': return '#FFFBEB'
      case 'glass': return ThemeProvider.glassBgSubtle
      default: return ThemeProvider.surface
    }
  }
}
