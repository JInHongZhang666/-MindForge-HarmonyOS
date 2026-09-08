// ═══════════════════════════════════════════
// AchievementsPage — 成就墙 & 游戏化中心
// ═══════════════════════════════════════════
import { router } from '@kit.ArkUI'
import {
  Achievement, AchievementCategory, AchievementRarity,
  ALL_ACHIEVEMENTS, rarityColor, rarityLabel, categoryIcon
} from '../model/AchievementModel'
import { GamificationService } from '../service/GamificationService'
import { AchievementBadge } from '../components/AchievementBadge'
import {
  COLOR_BG, COLOR_TEXT_PRIMARY, COLOR_TEXT_SECONDARY, COLOR_TEXT_TERTIARY,
  COLOR_PRIMARY, SHADOW_MD, RADIUS_XL, RADIUS_FULL, SPACE_4,
  DURATION_ENTER, DURATION_NORMAL, STAGGER_BASE_DELAY
} from '../common/constants'
import { ThemeProvider } from '../common/ThemeProvider'
import { IconButton } from '../components/IconButton'

@Entry
@Component
struct AchievementsPage {
  @State achievements: Achievement[] = []
  @State sparks: number = 0
  @State unlockedCount: number = 0
  @State totalCount: number = 0
  @State selectedCategory: string = 'all'
  @State contentOpacity: number = 0
  @State displaySparks: number = 0
  @State gridTranslateY: number = 20
  @State progressAnim: number = 0

  async aboutToAppear(): Promise<void> {
    await GamificationService.init()
    this.achievements = GamificationService.getAchievements()
    this.sparks = GamificationService.getSparks()
    this.unlockedCount = GamificationService.getUnlockedCount()
    this.totalCount = GamificationService.getTotalCount()
    setTimeout(() => {
      animateTo({ duration: DURATION_NORMAL, curve: Curve.EaseOut }, () => { this.contentOpacity = 1 })
      this.animateSparksCount()
      setTimeout(() => {
        animateTo({ duration: DURATION_ENTER, curve: Curve.EaseOut }, () => {
          this.gridTranslateY = 0
          this.progressAnim = this.unlockedCount
        })
      }, 200)
    }, 100)
  }

  build() {
    Column() {
      // 导航
      Row() {
        IconButton({
          icon: 'back',
          variant: 'outline',
          btnSize: 'md',
          iconSize: 20,
          onTap: () => router.back({ url: '' })
        })
        Text('🏆 成就殿堂')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_TEXT_PRIMARY)
          .margin({ left: 10 })
          .layoutWeight(1)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 4 })

      Scroll() {
        Column() {
          // 火花积分卡
          Row() {
            Column() {
              Text('⚡ 思维火花')
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor(COLOR_TEXT_PRIMARY)
              Text(`${this.displaySparks} 积分`)
                .fontSize(28)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_PRIMARY)
                .fontFamily('monospace')
                .margin({ top: 2 })
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            Column() {
              Text(`${this.unlockedCount}/${this.totalCount}`)
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_PRIMARY)
                .fontFamily('monospace')
              Text('已解锁成就')
                .fontSize(10)
                .fontColor(COLOR_TEXT_TERTIARY)
            }
            .alignItems(HorizontalAlign.Center)
            .margin({ right: 16 })

            Progress({
              value: this.progressAnim,
              total: this.totalCount,
              type: ProgressType.Ring
            })
              .width(52)
              .height(52)
              .color(COLOR_PRIMARY)
              .backgroundColor(ThemeProvider.bgAlt)
              .animation({ duration: 600, curve: Curve.EaseOut })
          }
          .width('100%')
          .padding(18)
          .backgroundColor(ThemeProvider.cardPremiumBg)
          .borderRadius(RADIUS_XL)
          .shadow(SHADOW_MD)
          .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
          .margin({ left: 16, right: 16, bottom: 14 })

          // 分类筛选
          Row() {
            ForEach(['all', 'streak', 'mastery', 'integrity', 'exploration', 'focus', 'social'], (cat: string) => {
              Text(cat === 'all' ? '全部' :
                cat === 'streak' ? '🔥 坚持' :
                cat === 'mastery' ? '📊 精通' :
                cat === 'integrity' ? '🛡️ 诚信' :
                cat === 'exploration' ? '🗺️ 探索' :
                cat === 'focus' ? '🎯 专注' :
                '💬 社交'
              )
                .fontSize(11)
                .fontWeight(this.selectedCategory === cat ? FontWeight.Bold : FontWeight.Medium)
                .fontColor(this.selectedCategory === cat ? '#FFFFFF' : COLOR_TEXT_SECONDARY)
                .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                .backgroundColor(this.selectedCategory === cat ? COLOR_PRIMARY : ThemeProvider.bgAlt)
                .borderRadius(RADIUS_FULL)
                .margin({ right: 6 })
                .onClick(() => { this.selectedCategory = cat })
            })
          }
          .width('100%')
          .padding({ left: 16, right: 16 })
          .margin({ bottom: 14 })

          // 成就网格
          Grid() {
            ForEach(this.filteredAchievements(), (ach: Achievement, i: number) => {
              GridItem() {
                AchievementBadge({ achievement: ach, animationDelay: i * 50 })
              }
              .margin({ left: 4, right: 4, bottom: 8 })
            })
          }
          .columnsTemplate('1fr 1fr 1fr')
          .columnsGap(6)
          .rowsGap(4)
          .padding({ left: 12, right: 12 })
          .width('100%')
          .translate({ y: this.gridTranslateY })
          .opacity(this.contentOpacity)
          .animation({ duration: DURATION_ENTER, curve: Curve.EaseOut })

          Column().height(30)
        }
        .padding({ top: 12 })
        .opacity(this.contentOpacity)
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ThemeProvider.bg)
  }

  private animateSparksCount(): void {
    const step = Math.max(1, Math.floor(this.sparks / 30))
    const timer = setInterval(() => {
      if (this.displaySparks < this.sparks) {
        this.displaySparks = Math.min(this.displaySparks + step, this.sparks)
      } else {
        clearInterval(timer)
      }
    }, 30)
  }

  private filteredAchievements(): Achievement[] {
    if (this.selectedCategory === 'all') return this.achievements
    return this.achievements.filter(a => a.category === this.selectedCategory)
  }
}
