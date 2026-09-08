import {
  COLOR_PRIMARY, COLOR_TEXT_PRIMARY, COLOR_TEXT_SECONDARY,
  COLOR_TEXT_TERTIARY, COLOR_HEALTHY, SHADOW_LG, SHADOW_BTN_GLOW,
  RADIUS_2XL, RADIUS_XL, DURATION_NORMAL, BACKDROP_BLUR_MD
} from '../common/constants'
import { ThemeProvider } from '../common/ThemeProvider'
import { ICON_FIRE, ICON_CLOCK, ICON_BOOK, ICON_STAR } from '../common/Icons'

interface SummaryData {
  yesterdayMinutes: number
  pendingCards: number
  streak: number
  todayGoal: number
  onClose: () => void
  onStartReview: () => void
}

@Component
export struct DailySummary {
  @Prop summaryData: SummaryData | null = null
  @State visible: boolean = true

  build() {
    if (this.visible && this.summaryData) {
      Stack() {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor('#00000050')
          .onClick(() => {
            this.visible = false
            this.summaryData!.onClose()
          })

        Column() {
          Text('☀')
            .fontSize(36)
            .margin({ bottom: 10 })

          Text('今日学习小结')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_TEXT_PRIMARY)
            .margin({ bottom: 16 })

          Row({ space: 12 }) {
            this.SummaryStat(`${this.summaryData.yesterdayMinutes}分钟`, '昨日学习', COLOR_PRIMARY, ICON_CLOCK)
            this.SummaryStat(`${this.summaryData.pendingCards}张`, '待复习', '#F97316', ICON_BOOK)
            this.SummaryStat(`${this.summaryData.streak}天`, '连续学习', '#F59E0B', ICON_FIRE)
          }
          .width('100%')
          .margin({ bottom: 16 })

          if (this.summaryData.pendingCards > 0) {
            Button() {
              Row() {
                Text(ICON_STAR).fontSize(14).margin({ right: 8 })
                Text('开始今日复习')
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor('#FFFFFF')
              }
            }
            .width('100%')
            .height(44)
            .backgroundColor(COLOR_PRIMARY)
            .borderRadius(22)
            .shadow(SHADOW_BTN_GLOW)
            .margin({ bottom: 10 })
            .onClick(() => {
              this.visible = false
              this.summaryData!.onStartReview()
            })
          }

          Text('稍后再说')
            .fontSize(13)
            .fontColor(COLOR_TEXT_TERTIARY)
            .onClick(() => {
              this.visible = false
              this.summaryData!.onClose()
            })
        }
        .width('85%')
        .padding(24)
        .backgroundColor(ThemeProvider.glassBgStrong)
        .backdropBlur(BACKDROP_BLUR_MD)
        .borderRadius(RADIUS_2XL)
        .shadow(SHADOW_LG)
        .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
        .animation({ duration: DURATION_NORMAL, curve: Curve.EaseOut })
      }
      .width('100%')
      .height('100%')
      .position({ x: 0, y: 0 })
      .zIndex(100)
    }
  }

  @Builder
  SummaryStat(value: string, label: string, color: string, icon: string) {
    Column() {
      Text(icon)
        .fontSize(16)
        .fontColor(color)
      Text(value)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLOR_TEXT_PRIMARY)
        .fontFamily('monospace')
        .margin({ top: 4 })
      Text(label)
        .fontSize(10)
        .fontColor(COLOR_TEXT_TERTIARY)
    }
    .layoutWeight(1)
    .padding(10)
    .backgroundColor(ThemeProvider.glassBgSubtle)
    .borderRadius(RADIUS_XL)
    .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
  }
}
