import { DisputePoint, DisputeEvidence } from '../model/ThreeQModel'
import {
  COLOR_Q2, COLOR_Q2_LIGHT, COLOR_SURFACE, COLOR_TEXT_PRIMARY,
  COLOR_TEXT_SECONDARY, COLOR_TEXT_TERTIARY, COLOR_BORDER, SHADOW_MD,
  SHADOW_CARD_PREMIUM, SHADOW_BTN_GLOW, BACKDROP_BLUR_MD
} from '../common/constants'
import { ICON_LIGHTNING, ICON_AI, ICON_STAR } from '../common/Icons'
import { ThemeProvider } from '../common/ThemeProvider'

@Component
export struct DisputePanel {
  @Prop disputePoints: DisputePoint[] = []
  @State currentPointIndex: number = 0
  @State activeSide: number = 0

  build() {
    Column() {
      Row() {
        Text(`${ICON_LIGHTNING} 第二问：学术分歧挖掘`)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_Q2)
        Blank()
        Text('对比分析')
          .fontSize(10)
          .fontColor('#FFFFFF')
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
          .backgroundColor(COLOR_Q2)
          .borderRadius(8)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 14, bottom: 6 })

      if (this.disputePoints.length > 0) {
        if (this.disputePoints.length > 1) {
          Row() {
            Button() {
              Text('‹').fontSize(16).fontColor(COLOR_TEXT_SECONDARY)
            }
            .width(28).height(28)
            .backgroundColor(ThemeProvider.glassBgSubtle)
            .borderRadius(14)
            .enabled(this.currentPointIndex > 0)
            .opacity(this.currentPointIndex > 0 ? 1.0 : 0.3)
            .onClick(() => {
              if (this.currentPointIndex > 0) {
                this.currentPointIndex--
                this.activeSide = 0
              }
            })

            Text(`争议 ${this.currentPointIndex + 1}/${this.disputePoints.length}`)
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(COLOR_Q2)
              .margin({ left: 10, right: 10 })

            Button() {
              Text('›').fontSize(16).fontColor(COLOR_TEXT_SECONDARY)
            }
            .width(28).height(28)
            .backgroundColor(ThemeProvider.glassBgSubtle)
            .borderRadius(14)
            .enabled(this.currentPointIndex < this.disputePoints.length - 1)
            .opacity(this.currentPointIndex < this.disputePoints.length - 1 ? 1.0 : 0.3)
            .onClick(() => {
              if (this.currentPointIndex < this.disputePoints.length - 1) {
                this.currentPointIndex++
                this.activeSide = 0
              }
            })
          }
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .margin({ bottom: 10 })
        }

        Text(this.disputePoints[this.currentPointIndex].topic)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(COLOR_TEXT_PRIMARY)
          .padding({ left: 16, right: 16, bottom: 12 })
          .lineHeight(20)

        Row() {
          Column() {
            Text('正方观点')
              .fontSize(12)
              .fontWeight(this.activeSide === 0 ? FontWeight.Bold : FontWeight.Normal)
              .fontColor(this.activeSide === 0 ? '#FFFFFF' : COLOR_TEXT_SECONDARY)
          }
          .layoutWeight(1)
          .height(36)
          .borderRadius(10)
          .backgroundColor(this.activeSide === 0 ? '#10B981' : 'transparent')
          .shadow(this.activeSide === 0
            ? { radius: 8, color: '#10B98130', offsetX: 0, offsetY: 3 }
            : { radius: 0, color: '#00000000', offsetX: 0, offsetY: 0 })
          .justifyContent(FlexAlign.Center)
          .onClick(() => { this.activeSide = 0 })

          Text('VS')
            .fontSize(12)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_TEXT_TERTIARY)
            .margin({ left: 10, right: 10 })

          Column() {
            Text('反方观点')
              .fontSize(12)
              .fontWeight(this.activeSide === 1 ? FontWeight.Bold : FontWeight.Normal)
              .fontColor(this.activeSide === 1 ? '#FFFFFF' : COLOR_TEXT_SECONDARY)
          }
          .layoutWeight(1)
          .height(36)
          .borderRadius(10)
          .backgroundColor(this.activeSide === 1 ? '#EF4444' : 'transparent')
          .shadow(this.activeSide === 1
            ? { radius: 8, color: '#EF444430', offsetX: 0, offsetY: 3 }
            : { radius: 0, color: '#00000000', offsetX: 0, offsetY: 0 })
          .justifyContent(FlexAlign.Center)
          .onClick(() => { this.activeSide = 1 })
        }
        .width('100%')
        .padding({ left: 16, right: 16, bottom: 10 })

        List() {
          ForEach(this.activeSide === 0
            ? this.disputePoints[this.currentPointIndex].proArguments
            : this.disputePoints[this.currentPointIndex].conArguments,
            (evidence: DisputeEvidence) => {
            ListItem() {
              Column() {
                Row() {
                  Circle({ width: 6, height: 6 })
                    .fill(this.activeSide === 0 ? '#10B981' : '#EF4444')
                    .margin({ right: 6 })
                  Text(evidence.source)
                    .fontSize(11)
                    .fontColor(COLOR_TEXT_SECONDARY)
                    .layoutWeight(1)
                    .maxLines(1)
                  Text(`${evidence.credibility}%`)
                    .fontSize(9)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(evidence.credibility >= 80 ? '#10B981' : '#F59E0B')
                    .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                    .backgroundColor(
                      evidence.credibility >= 80 ? '#ECFDF5' : '#FFFBEB'
                    )
                    .borderRadius(6)
                }
                .width('100%')
                Text(evidence.content)
                  .fontSize(13)
                  .fontColor(COLOR_TEXT_PRIMARY)
                  .lineHeight(20)
                  .margin({ top: 8 })
                  .maxLines(4)
              }
              .width('100%')
              .padding(14)
              .backgroundColor(ThemeProvider.glassBgSubtle)
              .backdropBlur(BACKDROP_BLUR_MD)
              .borderRadius(12)
              .border({
                width: 0.5,
                color: this.activeSide === 0 ? '#10B98120' : '#EF444420'
              })
            }
            .margin({ bottom: 8 })
          })
        }
        .height(170)
        .padding({ left: 16, right: 16 })
        .scrollBar(BarState.Off)

        Divider().height(1).color(COLOR_BORDER).margin({ left: 16, right: 16, top: 8 })
        Row() {
          Text(`${ICON_AI} AI综合分析`)
            .fontSize(12)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_Q2)
        }
        .padding({ left: 16, right: 16, top: 10, bottom: 6 })
        Text(this.disputePoints[this.currentPointIndex].aiAnalysis)
          .fontSize(13)
          .fontColor(COLOR_TEXT_SECONDARY)
          .lineHeight(20)
          .padding({ left: 16, right: 16, bottom: 6 })
          .maxLines(3)
        Row() {
          Text(`${ICON_STAR} `)
            .fontSize(12)
            .fontColor('#92400E')
          Text(this.disputePoints[this.currentPointIndex].conclusion)
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor('#92400E')
            .layoutWeight(1)
            .maxLines(3)
        }
        .width('100%')
        .padding({ left: 16, right: 16, bottom: 14 })
        .backgroundColor(COLOR_Q2_LIGHT)
        .borderRadius({ bottomLeft: 14, bottomRight: 14 })
      } else {
        Text('暂无争议分析数据，请先生成分析。')
          .fontSize(13)
          .fontColor(COLOR_TEXT_TERTIARY)
          .padding(20)
          .textAlign(TextAlign.Center)
      }
    }
    .width('100%')
    .backgroundColor(ThemeProvider.cardPremiumBg)
    .borderRadius(14)
    .shadow(SHADOW_CARD_PREMIUM)
    .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
    .margin({ left: 16, right: 16, bottom: 12 })
  }
}
