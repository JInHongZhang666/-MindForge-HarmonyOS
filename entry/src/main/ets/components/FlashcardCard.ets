import { SRCard, SRScheduleModel } from '../model/SRSchedule'
import {
  COLOR_SURFACE, COLOR_TEXT_PRIMARY, COLOR_TEXT_SECONDARY,
  COLOR_TEXT_TERTIARY, COLOR_Q1, COLOR_Q2, COLOR_Q3,
  COLOR_PRIMARY, SHADOW_MD, SHADOW_SM, SHADOW_GLOW_Q2,
  SHADOW_CARD_PREMIUM, SHADOW_CARD_RAISED,
  RADIUS_XL, RADIUS_2XL, RADIUS_LG, RADIUS_MD,
  SM2_QUALITY_OPTIONS, QualityOption, PRESS_SCALE, DURATION_FAST,
  GRADIENT_ACCENT_Q2, BACKDROP_BLUR_MD
} from '../common/constants'
import { ThemeProvider } from '../common/ThemeProvider'
import { curves } from '@kit.ArkUI'
import { HapticService } from '../service/HapticService'

@Component
export struct FlashcardCard {
  @Prop card: SRCard | null = null
  @Prop cardIndex: number = 0
  @Prop totalCards: number = 0
  @Prop showAnswer: boolean = false
  @Prop isFlipped: boolean = false
  onFlip: () => void = () => {}
  onRate: (quality: number) => void = () => {}

  build() {
    Column() {
      if (this.card) {
        // 进度条
        Column() {
          Row() {
            Text(`${this.cardIndex + 1} / ${this.totalCards}`)
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(COLOR_PRIMARY)
            Blank()
            Text(SRScheduleModel.getSourceLabel(this.card.sourceType))
              .fontSize(11)
              .fontColor(ThemeProvider.textTertiary)
              .padding({ left: 10, right: 10, top: 4, bottom: 4 })
              .backgroundColor(ThemeProvider.brandLight)
              .borderRadius(10)
          }
          .width('100%')
          .margin({ bottom: 8 })

          Progress({
            value: this.cardIndex,
            total: this.totalCards,
            type: ProgressType.Linear
          })
            .width('100%')
            .height(4)
            .color(COLOR_Q2)
            .backgroundColor(ThemeProvider.isDark ? '#334155' : '#E5E7EB')
        }
        .width('100%')
        .padding({ left: 4, right: 4, bottom: 8 })

        // 闪卡主体 - 3D 翻转
        Stack() {
          // 正面：问题 (不翻转时显示)
          if (!this.isFlipped) {
            Column() {
              Column() {
                Text(this.card.question)
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(ThemeProvider.textPrimary)
                  .textAlign(TextAlign.Center)
                  .lineHeight(28)
                  .width('100%')
                  .layoutWeight(1)

                Divider()
                  .height(0.5)
                  .color(ThemeProvider.isDark ? '#334155' : '#E2E8F0')
                  .margin({ top: 16, bottom: 16 })

                Text('点击卡片查看答案')
                  .fontSize(13)
                  .fontColor(ThemeProvider.textTertiary)
              }
              .width('100%')
              .height('100%')
              .padding(24)
              .justifyContent(FlexAlign.Center)
              .alignItems(HorizontalAlign.Center)
            }
            .width('100%')
            .height(320)
            .backgroundColor(ThemeProvider.glassBgStrong)
            .backdropBlur(BACKDROP_BLUR_MD)
            .borderRadius(RADIUS_2XL)
            .shadow(SHADOW_CARD_PREMIUM)
            .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
            .rotate({ x: 0, y: 1, z: 0, angle: 0, perspective: 800 })
            .animation({ duration: 300, curve: Curve.EaseOut })
            .onClick(() => {
              this.onFlip()
              HapticService.light()
            })
          } else {
            // 背面：答案 (翻转后显示)
            Column() {
              Scroll() {
                Column() {
                  Text(this.card.answer)
                    .fontSize(15)
                    .fontColor(ThemeProvider.textSecondary)
                    .lineHeight(24)
                    .textAlign(TextAlign.Start)
                    .width('100%')
                }
                .padding(24)
              }
              .layoutWeight(1)
              .scrollBar(BarState.Off)
            }
            .width('100%')
            .height(320)
            .backgroundColor(ThemeProvider.glassBgStrong)
            .backdropBlur(BACKDROP_BLUR_MD)
            .borderRadius(RADIUS_2XL)
            .shadow(SHADOW_CARD_PREMIUM)
            .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
            .rotate({ x: 0, y: 1, z: 0, angle: 0, perspective: 800 })
            .animation({ duration: 400, curve: curves.cubicBezierCurve(0.4, 0, 0.2, 1) })
          }

          // 顶部渐变色带
          Row()
            .width('100%')
            .height(3)
            .linearGradient({
              angle: 90,
              colors: [[GRADIENT_ACCENT_Q2[0], 0], [GRADIENT_ACCENT_Q2[1], 1]]
            })
            .borderRadius({ topLeft: RADIUS_2XL, topRight: RADIUS_2XL, bottomLeft: 0, bottomRight: 0 })
            .position({ x: 0, y: 0 })
        }
        .width('100%')
      }

      // 评分按钮
      if (this.isFlipped) {
        Column() {
          Text('你的掌握程度如何？')
            .fontSize(12)
            .fontColor(ThemeProvider.textTertiary)
            .margin({ bottom: 10 })

          Row({ space: 6 }) {
            ForEach(SM2_QUALITY_OPTIONS, (opt: QualityOption) => {
              Column() {
                Text(opt.label)
                  .fontSize(11)
                  .fontWeight(FontWeight.Medium)
                  .fontColor('#FFFFFF')
                  .textAlign(TextAlign.Center)
                Text(opt.description)
                  .fontSize(9)
                  .fontColor('#FFFFFF')
                  .opacity(0.75)
                  .margin({ top: 2 })
                  .textAlign(TextAlign.Center)
              }
              .layoutWeight(1)
              .padding({ top: 10, bottom: 10, left: 4, right: 4 })
              .borderRadius(RADIUS_MD)
              .linearGradient({
                angle: 135,
                colors: [[opt.color, 0], [opt.color + 'DD', 1]]
              })
              .shadow({ radius: 6, color: opt.color + '40', offsetX: 0, offsetY: 3 })
              .scale({ x: PRESS_SCALE, y: PRESS_SCALE })
              .onClick(() => {
                this.onRate(opt.quality)
                HapticService.medium()
              })
            })
          }
          .width('100%')
        }
        .width('100%')
        .margin({ top: 14 })
        .padding({ top: 8 })
        .animation({ duration: DURATION_FAST, curve: Curve.EaseInOut })
      }
    }
    .width('100%')
  }
}
