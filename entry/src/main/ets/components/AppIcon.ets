import { ICON_MAP } from '../common/Icons'
import { ThemeProvider } from '../common/ThemeProvider'
import { SHADOW_BTN_GLOW, RADIUS_FULL } from '../common/constants'

@Component
export struct AppIcon {
  @Prop name: string = 'star'
  @Prop iconSize: number | string = 20
  @Prop color: ResourceColor = ''
  @Prop iconOpacity: number = 1.0
  @Prop withBackground: boolean = false
  @Prop bgVariant: string = 'solid'  // 'solid' | 'gradient' | 'glass'
  @Prop bgSize: number = 0
  @Prop withGlow: boolean = false

  build() {
    if (this.withBackground) {
      Stack() {
        Column()
          .width(this.bgSize > 0 ? this.bgSize : (typeof this.iconSize === 'number' ? (this.iconSize as number) + 20 : 44))
          .height(this.bgSize > 0 ? this.bgSize : (typeof this.iconSize === 'number' ? (this.iconSize as number) + 20 : 44))
          .borderRadius(RADIUS_FULL)
          .backgroundColor(this.resolveBgColor())
          .backdropBlur(this.bgVariant === 'glass' ? 15 : 0)
          .shadow(this.withGlow ? SHADOW_BTN_GLOW :
            { radius: 0, color: '#00000000', offsetX: 0, offsetY: 0 })
          .border({
            width: this.bgVariant === 'glass' ? 0.5 : 0,
            color: this.bgVariant === 'glass' ? ThemeProvider.glassBorderStrong : 'transparent'
          })

        Text(this.resolveIcon())
          .fontSize(this.iconSize)
          .fontColor((this.color as string) || ThemeProvider.textPrimary)
          .opacity(this.iconOpacity)
      }
      .alignContent(Alignment.Center)
    } else {
      Text(this.resolveIcon())
        .fontSize(this.iconSize)
        .fontColor((this.color as string) || ThemeProvider.textPrimary)
        .opacity(this.iconOpacity)
    }
  }

  private resolveIcon(): string {
    const icon = ICON_MAP[this.name]
    if (icon) return icon
    return this.name
  }

  private resolveBgColor(): string {
    const c = (this.color as string) || ThemeProvider.brand
    switch (this.bgVariant) {
      case 'gradient': return 'transparent'
      case 'glass': return ThemeProvider.glassBgSubtle
      default: return c + '18'
    }
  }

  private resolveBgGradient(): [string, number][] | undefined {
    if (this.bgVariant !== 'gradient') return undefined
    const c = (this.color as string) || ThemeProvider.brand
    return [[c, 0], [c + 'CC', 1]]
  }
}
