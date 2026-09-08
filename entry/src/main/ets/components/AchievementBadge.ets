// ═══════════════════════════════════════════
// AchievementBadge Component — Premium Badge Card
// ═══════════════════════════════════════════
import { Achievement, rarityColor, rarityLabel, AchievementRarity, AchievementCategory } from '../model/AchievementModel'
import {
  COLOR_SURFACE, COLOR_TEXT_PRIMARY, COLOR_TEXT_SECONDARY, COLOR_TEXT_TERTIARY,
  SHADOW_CARD_PREMIUM, SHADOW_SM, RADIUS_XL, RADIUS_LG
} from '../common/constants'
import { ThemeProvider } from '../common/ThemeProvider'
import { curves } from '@kit.ArkUI'

@Component
export struct AchievementBadge {
  @Prop achievement: Achievement = {
    id: '', name: '', description: '', icon: '', category: AchievementCategory.STREAK,
    rarity: AchievementRarity.COMMON, unlockedAt: null, progress: 0, target: 1,
    progressLabel: ''
  }
  @Prop animationDelay: number = 0
  @State isPressed: boolean = false
  @State entranceOpacity: number = 0
  @State entranceScale: number = 0.85

  aboutToAppear(): void {
    setTimeout(() => {
      animateTo({ duration: 350, curve: curves.springCurve(0, 1, 200, 12) }, () => {
        this.entranceOpacity = 1
        this.entranceScale = 1
      })
    }, this.animationDelay)
  }

  build() {
    Column() {
      // 图标区
      Stack() {
        Column()
          .width(56)
          .height(56)
          .borderRadius(28)
          .backgroundColor(
            this.achievement.unlockedAt
              ? rarityColor(this.achievement.rarity) + '18'
              : ThemeProvider.isDark ? '#334155' : '#F1F5F9'
          )
          .border({
            width: 2,
            color: this.achievement.unlockedAt
              ? rarityColor(this.achievement.rarity) + '40'
              : ThemeProvider.isDark ? '#475569' : '#E2E8F0'
          })

        Text(this.achievement.unlockedAt ? this.achievement.icon : '🔒')
          .fontSize(24)
          .opacity(this.achievement.unlockedAt ? 1 : 0.4)
      }
      .margin({ bottom: 10 })

      // 名称
      Text(this.achievement.name)
        .fontSize(13)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.achievement.unlockedAt ? COLOR_TEXT_PRIMARY : COLOR_TEXT_TERTIARY)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      // 描述
      Text(this.achievement.description)
        .fontSize(10)
        .fontColor(COLOR_TEXT_TERTIARY)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ top: 3 })
        .lineHeight(14)

      // 稀有度标签
      if (this.achievement.unlockedAt) {
        Text(rarityLabel(this.achievement.rarity))
          .fontSize(9)
          .fontWeight(FontWeight.Bold)
          .fontColor(rarityColor(this.achievement.rarity))
          .padding({ left: 8, right: 8, top: 2, bottom: 2 })
          .backgroundColor(rarityColor(this.achievement.rarity) + '18')
          .borderRadius(8)
          .margin({ top: 6 })
      } else {
        // 进度条
        Progress({
          value: this.achievement.progress,
          total: this.achievement.target,
          type: ProgressType.Ring
        })
          .width(36)
          .height(36)
          .color(rarityColor(this.achievement.rarity))
          .backgroundColor(ThemeProvider.isDark ? '#334155' : '#E2E8F0')
          .margin({ top: 6 })
      }
    }
    .width('100%')
    .padding(14)
    .backgroundColor(ThemeProvider.cardPremiumBg)
    .borderRadius(RADIUS_XL)
    .shadow(this.isPressed ? SHADOW_SM : SHADOW_CARD_PREMIUM)
    .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
    .alignItems(HorizontalAlign.Center)
    .scale({ x: this.isPressed ? 0.96 : this.entranceScale, y: this.isPressed ? 0.96 : this.entranceScale })
    .opacity(this.entranceOpacity)
    .animation({ duration: 150, curve: Curve.EaseOut })
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) this.isPressed = true
      else this.isPressed = false
    })
  }
}
