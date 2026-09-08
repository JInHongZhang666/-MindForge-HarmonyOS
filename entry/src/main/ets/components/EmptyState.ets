import { ThemeProvider } from '../common/ThemeProvider'
import {
  COLOR_PRIMARY, RADIUS_XL, SHADOW_LG, SHADOW_BTN_GLOW,
  GRADIENT_DECOR_BRAND, GRADIENT_DECOR_DARK_BRAND,
  DURATION_NORMAL, CURVE_SPRING, STAGGER_DELAY, DECOR_ORB_SIZE_MD
} from '../common/constants'
import { AppIcon } from './AppIcon'

/**
 * EmptyState — premium empty/placeholder view.
 * Features: large decorative gradient orb behind icon, staggered entry animation
 */
@Component
export struct EmptyState {
  @Prop icon: string = 'star'
  @Prop title: string = ''
  @Prop description: string = ''
  @Prop actionLabel: string = ''
  @Prop iconSize: number = 48
  @Prop iconColor: string = '#C7D2FE'
  @Prop decorColor: string = ''
  @State iconOpacity: number = 0
  @State titleOpacity: number = 0
  @State descOpacity: number = 0
  @State btnOpacity: number = 0
  onAction?: () => void

  aboutToAppear(): void {
    // 交错入场动画
    setTimeout(() => {
      animateTo({ duration: DURATION_NORMAL, curve: CURVE_SPRING }, () => { this.iconOpacity = 1 })
    }, 0)
    setTimeout(() => {
      animateTo({ duration: DURATION_NORMAL, curve: CURVE_SPRING }, () => { this.titleOpacity = 1 })
    }, STAGGER_DELAY)
    setTimeout(() => {
      animateTo({ duration: DURATION_NORMAL, curve: CURVE_SPRING }, () => { this.descOpacity = 1 })
    }, STAGGER_DELAY * 2)
    if (this.actionLabel && this.onAction) {
      setTimeout(() => {
        animateTo({ duration: DURATION_NORMAL, curve: CURVE_SPRING }, () => { this.btnOpacity = 1 })
      }, STAGGER_DELAY * 3)
    }
  }

  build() {
    Column() {
      // 装饰性渐变圆背景
      Stack() {
        Column()
          .width(DECOR_ORB_SIZE_MD)
          .height(DECOR_ORB_SIZE_MD)
          .borderRadius(DECOR_ORB_SIZE_MD / 2)
          .linearGradient({
            angle: 135,
            colors: this.resolveDecorGradient()
          })
          .opacity(ThemeProvider.isDark ? 0.15 : 0.08)
          .blur(30)
      }
      .alignContent(Alignment.Center)

      // 图标
      AppIcon({
        name: this.icon,
        iconSize: this.iconSize,
        color: this.iconColor || ThemeProvider.brand,
        iconOpacity: 0.5
      })
        .opacity(this.iconOpacity)
        .margin({ bottom: 16 })

      // 标题
      if (this.title) {
        Text(this.title)
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(ThemeProvider.textPrimary)
          .textAlign(TextAlign.Center)
          .opacity(this.titleOpacity)
      }

      // 描述
      if (this.description) {
        Text(this.description)
          .fontSize(13)
          .fontColor(ThemeProvider.textTertiary)
          .textAlign(TextAlign.Center)
          .lineHeight(20)
          .margin({ top: 8 })
          .padding({ left: 24, right: 24 })
          .opacity(this.descOpacity)
      }

      // CTA 按钮
      if (this.actionLabel && this.onAction) {
        Button() {
          Text(this.actionLabel)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FFFFFF')
        }
        .height(44)
        .linearGradient({
          angle: 135,
          colors: [['#6366F1', 0], ['#8B5CF6', 1]]
        })
        .borderRadius(22)
        .padding({ left: 24, right: 24 })
        .shadow(SHADOW_BTN_GLOW)
        .margin({ top: 24 })
        .opacity(this.btnOpacity)
        .onClick(() => {
          if (this.onAction) this.onAction()
        })
      }
    }
    .width('100%')
    .padding({ top: 40, bottom: 20 })
    .alignItems(HorizontalAlign.Center)
  }

  private resolveDecorGradient(): [string, number][] {
    if (this.decorColor) {
      return [[this.decorColor, 0], [this.decorColor + '99', 1]]
    }
    const g = ThemeProvider.isDark ? GRADIENT_DECOR_DARK_BRAND : GRADIENT_DECOR_BRAND
    return [[g[0], 0], [g[1], 1]]
  }
}
