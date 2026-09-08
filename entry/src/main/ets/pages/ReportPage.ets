import { router } from '@kit.ArkUI'
import { EvaluationReport, DimensionScore } from '../model/EvaluationModel'
import { StorageService } from '../service/StorageService'
import {
  COLOR_SURFACE, COLOR_Q3, COLOR_TEXT_PRIMARY,
  COLOR_TEXT_SECONDARY, COLOR_TEXT_TERTIARY, SHADOW_MD, SHADOW_SM,
  COLOR_SUCCESS, COLOR_WARNING, COLOR_DANGER, COLOR_PRIMARY,
  SHADOW_CARD_PREMIUM, SHADOW_BTN_GLOW, GRADIENT_ACCENT_Q3,
  GRADIENT_DECOR_Q3, GRADIENT_DECOR_DARK_Q3, DECOR_ORB_SIZE_LG,
  BACKDROP_BLUR_MD, GLASS_BORDER_STRONG,
  DURATION_NORMAL, DURATION_ENTER, CURVE_SPRING, STAGGER_BASE_DELAY
} from '../common/constants'
import { ThemeProvider } from '../common/ThemeProvider'
import { IconButton } from '../components/IconButton'
import { formatDate } from '../common/utils'
import { ICON_BACK, ICON_CHART, ICON_BOOK, ICON_STAR, ICON_DOT_FILLED } from '../common/Icons'

@Entry
@Component
struct ReportPage {
  @State reports: EvaluationReport[] = []
  @State courseTitle: string = ''
  @State contentOpacity: number = 0
  @State listTranslateY: number = 20
  private courseId: string = ''

  async aboutToAppear(): Promise<void> {
    const params = router.getParams() as Record<string, Object>
    this.courseId = params?.['courseId'] as string ?? ''
    const ctx = getContext(this)
    await StorageService.init(ctx)
    const allReports = await StorageService.loadReports()
    this.reports = allReports.filter(r => r.courseId === this.courseId)
    const course = await StorageService.getCourseById(this.courseId)
    if (course) this.courseTitle = course.title
    setTimeout(() => {
      animateTo({ duration: DURATION_NORMAL, curve: CURVE_SPRING }, () => { this.contentOpacity = 1 })
      setTimeout(() => {
        animateTo({ duration: DURATION_ENTER, curve: Curve.EaseOut }, () => { this.listTranslateY = 0 })
      }, 150)
    }, 100)
  }

  build() {
    Stack() {
      Column() {
        // 玻璃态头部
        Column() {
          Row() {
            IconButton({
              icon: 'back',
              variant: 'outline',
              btnSize: 'md',
              iconSize: 20,
              onTap: () => router.back({ url: '' })
            })

            Text(`${ICON_CHART} 学习评价报告`)
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(ThemeProvider.textPrimary)
              .margin({ left: 10 })
          }
          .width('100%')

          if (this.courseTitle) {
            Text(`课程：${this.courseTitle}`)
              .fontSize(12)
              .fontColor(ThemeProvider.textTertiary)
              .margin({ top: 4 })
          }
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8, bottom: 10 })
        .backgroundColor(ThemeProvider.glassBgStrong)
        .backdropBlur(BACKDROP_BLUR_MD)
        .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })

        if (this.reports.length === 0) {
          Column() {
            // 装饰光晕球
            Column()
              .width(DECOR_ORB_SIZE_LG)
              .height(DECOR_ORB_SIZE_LG)
              .borderRadius(DECOR_ORB_SIZE_LG / 2)
              .linearGradient({
                angle: 135,
                colors: ThemeProvider.isDark
                  ? [['#022C22', 0], ['#064E3B', 1]]
                  : [['#10B981', 0], ['#A7F3D0', 1]]
              })
              .opacity(0.15)
              .blur(40)
              .position({ x: '50%', y: 160 })
              .markAnchor({ x: '50%', y: '50%' })

            Text(ICON_BOOK)
              .fontSize(56)
              .fontColor(ThemeProvider.isDark ? '#34D399' : '#A7F3D0')
              .margin({ top: 80, bottom: 16 })
            Text('暂无评价报告')
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor(COLOR_TEXT_PRIMARY)
            Text('完成第三问「深度测评」后将自动生成')
              .fontSize(13)
              .fontColor(COLOR_TEXT_TERTIARY)
              .margin({ top: 6 })
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
        } else {
          List({ space: 12 }) {
            ForEach(this.reports, (report: EvaluationReport) => {
              ListItem() {
                Stack() {
                  // 内容
                  Column() {
                    Row() {
                      Column() {
                        Text(`综合评价`)
                          .fontSize(11)
                          .fontColor(COLOR_TEXT_TERTIARY)
                        Text(`${report.totalScore} / 100`)
                          .fontSize(20)
                          .fontWeight(FontWeight.Bold)
                          .fontColor(this.scoreColor(report.totalScore))
                          .margin({ top: 2 })
                      }
                      .alignItems(HorizontalAlign.Start)
                      .layoutWeight(1)

                      Text(this.scoreEmoji(report.totalScore))
                        .fontSize(32)
                        .fontColor(this.scoreEmojiColor(report.totalScore))
                    }
                    .width('100%')

                    Divider()
                      .height(1)
                      .color(ThemeProvider.divider)
                      .margin({ top: 12, bottom: 10 })

                    Row() {
                      ForEach(report.dimensionScores.slice(0, 4), (dim: DimensionScore) => {
                        Column() {
                          Text(`${dim.score}`)
                            .fontSize(12)
                            .fontWeight(FontWeight.Bold)
                            .fontColor(this.scoreColor(dim.score))
                          Text(dim.dimension)
                            .fontSize(9)
                            .fontColor(COLOR_TEXT_TERTIARY)
                            .margin({ top: 2 })
                        }
                        .width('25%')
                        .alignItems(HorizontalAlign.Center)
                      })
                    }
                    .width('100%')

                    Text(`生成于 ${formatDate(report.generatedAt)}`)
                      .fontSize(10)
                      .fontColor(COLOR_TEXT_TERTIARY)
                      .margin({ top: 10 })
                  }
                  .width('100%')
                  .padding(16)
                  .backgroundColor(ThemeProvider.cardPremiumBg)
                  .borderRadius(16)
                  .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })

                  // 顶部渐变色带
                  Column()
                    .width('100%')
                    .height(3)
                    .linearGradient({
                      angle: 90,
                      colors: [[GRADIENT_ACCENT_Q3[0], 0], [GRADIENT_ACCENT_Q3[1], 1]]
                    })
                    .borderRadius({ topLeft: 16, topRight: 16 })
                    .position({ x: 0, y: 0 })
                }
                .width('100%')
                .shadow(SHADOW_CARD_PREMIUM)
                .onClick(() => {
                  router.pushUrl({
                    url: 'pages/ReportDetailPage',
                    params: { reportJson: JSON.stringify(report) }
                  })
                })
              }
              .margin({ left: 16, right: 16 })
            })
          }
          .layoutWeight(1)
          .padding({ top: 6, bottom: 20 })
          .scrollBar(BarState.Off)
          .opacity(this.contentOpacity)
          .translate({ y: this.listTranslateY })
          .animation({ duration: DURATION_ENTER, curve: Curve.EaseOut })
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor(ThemeProvider.bg)
    }
  }

  scoreColor(s: number): string {
    if (s >= 80) return '#10B981'
    if (s >= 60) return '#F59E0B'
    return '#EF4444'
  }

  scoreEmoji(score: number): string {
    if (score >= 85) return ICON_STAR
    if (score >= 70) return ICON_DOT_FILLED
    if (score >= 60) return ICON_BOOK
    return ICON_CHART
  }

  scoreEmojiColor(score: number): string {
    if (score >= 85) return COLOR_SUCCESS
    if (score >= 70) return COLOR_PRIMARY
    if (score >= 60) return COLOR_WARNING
    return COLOR_DANGER
  }
}
