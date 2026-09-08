import { router } from '@kit.ArkUI'
import { EvaluationReport, AnswerComparison, DimensionScore } from '../model/EvaluationModel'
import { ChatMessage } from '../model/ChatRecord'
import { RadarChart } from '../components/RadarChart'
import { ReportService } from '../service/ReportService'
import {
  COLOR_Q3, COLOR_TEXT_PRIMARY,
  COLOR_TEXT_SECONDARY, COLOR_TEXT_TERTIARY, COLOR_BORDER, SHADOW_MD, SHADOW_SM,
  COLOR_SUCCESS, COLOR_WARNING, COLOR_DANGER, COLOR_PRIMARY,
  RADIUS_LG, RADIUS_MD, RADIUS_XL,
  SHADOW_CARD_PREMIUM, SHADOW_BTN_GLOW, GRADIENT_ACCENT_Q3,
  BACKDROP_BLUR_MD, GLASS_BORDER_STRONG,
  DURATION_NORMAL, DURATION_ENTER, STAGGER_BASE_DELAY
} from '../common/constants'
import {
  ICON_BACK, ICON_REPORT, ICON_AI, ICON_STAR, ICON_CHART,
  ICON_TARGET, ICON_DOT_FILLED
} from '../common/Icons'
import { formatDate } from '../common/utils'
import { ThemeProvider } from '../common/ThemeProvider'
import { IconButton } from '../components/IconButton'

@Entry
@Component
struct ReportDetailPage {
  @State report: EvaluationReport = new EvaluationReport('', '')
  @State showMarkdown: boolean = false
  @State markdownText: string = ''
  @State displayScore: number = 0
  @State sectionsOpacity: number = 0
  @State sectionsTranslateY: number = 20

  async aboutToAppear(): Promise<void> {
    const params = router.getParams() as Record<string, Object>
    const reportJson = params?.['reportJson'] as string ?? '{}'
    this.report = JSON.parse(reportJson) as EvaluationReport
    this.markdownText = ReportService.exportReportAsMarkdown(this.report)
    // 入场动画
    animateTo({ duration: DURATION_ENTER, curve: Curve.EaseOut }, () => {
      this.sectionsOpacity = 1
      this.sectionsTranslateY = 0
    })
    this.animateScore(this.report.totalScore)
  }

  private animateScore(target: number): void {
    const step = Math.max(1, Math.floor(target / 40))
    const timer = setInterval(() => {
      if (this.displayScore < target) {
        this.displayScore = Math.min(this.displayScore + step, target)
      } else {
        clearInterval(timer)
      }
    }, 25)
  }

  build() {
    Column() {
      // 玻璃态导航
      Row() {
        IconButton({
          icon: 'back',
          variant: 'outline',
          btnSize: 'md',
          iconSize: 20,
          onTap: () => router.back({ url: '' })
        })

        Text('评价报告')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_TEXT_PRIMARY)
          .margin({ left: 10 })
          .layoutWeight(1)

        Text(this.showMarkdown ? '图表' : 'MD')
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(ThemeProvider.isDark ? '#34D399' : '#10B981')
          .padding({ left: 14, right: 14, top: 8, bottom: 8 })
          .backgroundColor(ThemeProvider.isDark ? 'rgba(2,44,34,0.6)' : '#ECFDF5')
          .borderRadius(RADIUS_MD)
          .border({ width: 1, color: ThemeProvider.isDark ? '#34D39920' : '#10B98120' })
          .shadow(SHADOW_BTN_GLOW)
          .onClick(() => { this.showMarkdown = !this.showMarkdown })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 8 })
      .backgroundColor(ThemeProvider.glassBgStrong)
      .backdropBlur(BACKDROP_BLUR_MD)
      .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })

      if (this.showMarkdown) {
        Scroll() {
          Text(this.markdownText)
            .fontSize(12)
            .fontFamily('monospace')
            .fontColor(COLOR_TEXT_PRIMARY)
            .padding(16)
            .backgroundColor(ThemeProvider.surface)
            .borderRadius(14)
            .margin(16)
        }
        .layoutWeight(1)
        .backgroundColor(ThemeProvider.bg)
      } else {
        Scroll() {
          Column() {
            // ── 评分头（增强发光环） ──
            Column() {
              Text(this.report.courseTitle)
                .fontSize(14)
                .fontColor(COLOR_TEXT_SECONDARY)
                .maxLines(2)
                .textAlign(TextAlign.Center)
              Stack() {
                // 外发光层
                Column()
                  .width(120).height(120)
                  .borderRadius(60)
                  .linearGradient({
                    angle: 135,
                    colors: [[this.scoreColor(this.report.totalScore) + '30', 0], [this.scoreColor(this.report.totalScore) + '10', 1]]
                  })
                  .blur(16)
                // 渐变底色环
                Column()
                  .width(100).height(100)
                  .borderRadius(50)
                  .linearGradient({
                    angle: 135,
                    colors: [[this.scoreColor(this.report.totalScore) + '20', 0], [this.scoreColor(this.report.totalScore) + '50', 1]]
                  })
                Text(`${this.displayScore}`)
                  .fontSize(56)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.scoreColor(this.displayScore))
                  .fontFamily('monospace')
              }
              .margin({ top: 16, bottom: 12 })
              Text('综合评分')
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor(COLOR_TEXT_TERTIARY)
              Text(formatDate(this.report.generatedAt))
                .fontSize(11)
                .fontColor(COLOR_TEXT_TERTIARY)
                .margin({ top: 6 })
            }
            .width('100%')
            .padding(24)
            .backgroundColor(ThemeProvider.cardPremiumBg)
            .borderRadius(RADIUS_XL)
            .shadow(SHADOW_CARD_PREMIUM)
            .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
            .alignItems(HorizontalAlign.Center)
            .margin({ left: 16, right: 16, bottom: 14 })

            // ── 雷达图 ──
            Column() {
              RadarChart({
                scores: this.report.dimensionScores.map((d: DimensionScore): number => d.score),
                chartSize: 230,
                title: '布鲁姆认知能力'
              })
            }
            .width('100%')
            .padding(18)
            .backgroundColor(ThemeProvider.cardPremiumBg)
            .borderRadius(RADIUS_XL)
            .shadow(SHADOW_CARD_PREMIUM)
            .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
            .alignItems(HorizontalAlign.Center)
            .margin({ left: 16, right: 16, bottom: 14 })

            // ── 综合评价 ──
            Column() {
              Text(`${ICON_REPORT} 综合评价`)
                .fontSize(14)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT_PRIMARY)
                .margin({ bottom: 10 })
              Text(this.report.summary)
                .fontSize(13)
                .fontColor(COLOR_TEXT_SECONDARY)
                .lineHeight(22)
            }
            .width('100%')
            .padding(18)
            .backgroundColor(ThemeProvider.cardPremiumBg)
            .borderRadius(RADIUS_XL)
            .shadow(SHADOW_CARD_PREMIUM)
            .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
            .alignItems(HorizontalAlign.Start)
            .margin({ left: 16, right: 16, bottom: 14 })

            // ── 答案对比 ──
            Column() {
              Text(`${ICON_CHART} 答案对比（原始记录）`)
                .fontSize(14)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT_PRIMARY)
                .margin({ bottom: 12 })

              ForEach(this.report.comparisons, (comp: AnswerComparison, idx: number) => {
                Column() {
                  // 题号 + 分数
                  Row() {
                    Row() {
                      Text(`${idx + 1}`)
                        .fontSize(13)
                        .fontWeight(FontWeight.Bold)
                        .fontColor('#FFFFFF')
                    }
                    .width(26).height(26)
                    .borderRadius(13)
                    .linearGradient({
                      angle: 135,
                      colors: [[GRADIENT_ACCENT_Q3[0], 0], [GRADIENT_ACCENT_Q3[1], 1]]
                    })
                    .shadow(SHADOW_BTN_GLOW)

                    Text(`第 ${idx + 1} 题`)
                      .fontSize(12)
                      .fontColor(COLOR_TEXT_TERTIARY)
                      .margin({ left: 10 })
                      .layoutWeight(1)

                    Text(`${comp.score}/100`)
                      .fontSize(15)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(this.scoreColor(comp.score))
                  }
                  .width('100%')
                  .margin({ bottom: 12 })

                  Text(comp.questionText)
                    .fontSize(13)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(COLOR_TEXT_PRIMARY)
                    .maxLines(3)
                    .lineHeight(20)
                    .margin({ bottom: 14 })

                  // 学生答案
                  Row() {
                    Column() {
                      Text('学生回答')
                        .fontSize(10)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(COLOR_WARNING)
                        .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                        .backgroundColor(ThemeProvider.warningLight)
                        .borderRadius(6)
                    }
                    .margin({ right: 10 })
                    Text(comp.studentAnswer)
                      .fontSize(12)
                      .fontColor(COLOR_TEXT_PRIMARY)
                      .layoutWeight(1)
                      .maxLines(4)
                      .lineHeight(18)
                  }
                  .width('100%')
                  .padding({ top: 8, bottom: 8 })
                  .alignItems(VerticalAlign.Top)

                  Divider().color(ThemeProvider.divider).margin({ top: 4, bottom: 4 })

                  // AI参考
                  Row() {
                    Column() {
                      Text('AI 参考')
                        .fontSize(10)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(COLOR_PRIMARY)
                        .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                        .backgroundColor(ThemeProvider.brandLight)
                        .borderRadius(6)
                    }
                    .margin({ right: 10 })
                    .alignSelf(ItemAlign.Start)
                    Text(comp.aiReferenceAnswer)
                      .fontSize(12)
                      .fontColor(ThemeProvider.isDark ? '#A5B4FC' : '#4F6EF7')
                      .layoutWeight(1)
                      .maxLines(4)
                      .lineHeight(18)
                  }
                  .width('100%')
                  .padding({ top: 8, bottom: 8 })
                  .alignItems(VerticalAlign.Top)

                  Divider().color(ThemeProvider.divider).margin({ top: 4, bottom: 4 })

                  // 差距
                  Row() {
                    Column() {
                      Text('差距分析')
                        .fontSize(10)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(ThemeProvider.warning)
                        .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                        .backgroundColor(ThemeProvider.warningLight)
                        .borderRadius(6)
                    }
                    .margin({ right: 10 })
                    .alignSelf(ItemAlign.Start)
                    Text(comp.gapAnalysis)
                      .fontSize(12)
                      .fontColor(ThemeProvider.isDark ? '#FCD34D' : '#92400E')
                      .layoutWeight(1)
                      .maxLines(4)
                      .lineHeight(18)
                  }
                  .width('100%')
                  .padding({ top: 8, bottom: 8 })
                  .alignItems(VerticalAlign.Top)
                }
                .width('100%')
                .padding(16)
                .backgroundColor(ThemeProvider.glassBgSubtle)
                .backdropBlur(BACKDROP_BLUR_MD)
                .borderRadius(RADIUS_LG)
                .margin({ bottom: 10 })
                .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
              })
            }
            .width('100%')
            .padding(18)
            .backgroundColor(ThemeProvider.cardPremiumBg)
            .borderRadius(RADIUS_XL)
            .shadow(SHADOW_CARD_PREMIUM)
            .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
            .alignItems(HorizontalAlign.Start)
            .margin({ left: 16, right: 16, bottom: 14 })

            // ── 改进建议 ──
            Column() {
              Text(`${ICON_TARGET} 改进建议`)
                .fontSize(14)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT_PRIMARY)
                .margin({ bottom: 10 })
              ForEach(this.report.improvementSuggestions, (s: string) => {
                Row() {
                  Column() {
                    Text('•')
                      .fontSize(18)
                      .fontColor(COLOR_Q3)
                  }
                  .width(24)
                  .alignItems(HorizontalAlign.Center)
                  Text(s)
                    .fontSize(13)
                    .fontColor(COLOR_TEXT_SECONDARY)
                    .layoutWeight(1)
                    .lineHeight(22)
                }
                .width('100%')
                .padding({ top: 6, bottom: 6 })
                .alignItems(VerticalAlign.Top)
              })
            }
            .width('100%')
            .padding(18)
            .backgroundColor(ThemeProvider.cardPremiumBg)
            .borderRadius(RADIUS_XL)
            .shadow(SHADOW_CARD_PREMIUM)
            .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
            .alignItems(HorizontalAlign.Start)
            .margin({ left: 16, right: 16, bottom: 14 })

            // ── 原始对话记录 ──
            if (this.report.chatHistory.length > 0) {
              Column() {
                Text(`${ICON_CHART} 原始对话记录`)
                  .fontSize(14)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(COLOR_TEXT_PRIMARY)
                  .margin({ bottom: 12 })

                ForEach(this.report.chatHistory, (msg: ChatMessage) => {
                  Row() {
                    Stack() {
                      Column()
                        .width(36).height(36)
                        .borderRadius(18)
                        .linearGradient({
                          angle: 135,
                          colors: msg.role === 'student'
                            ? [[COLOR_WARNING, 0], ['#FBBF24', 1]]
                            : [[COLOR_PRIMARY, 0], ['#818CF8', 1]]
                        })
                      Text(msg.role === 'student' ? ICON_DOT_FILLED : ICON_AI)
                        .fontSize(18)
                        .fontColor('#FFFFFF')
                    }
                    .margin({ right: 10 })
                    Column() {
                      Text(msg.role === 'student' ? '学生回答' : 'AI反馈')
                        .fontSize(11)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(msg.role === 'student' ? ThemeProvider.warning : (ThemeProvider.isDark ? '#A5B4FC' : '#4F6EF7'))
                      Text(msg.content)
                        .fontSize(12)
                        .fontColor(COLOR_TEXT_PRIMARY)
                        .lineHeight(18)
                        .maxLines(5)
                        .margin({ top: 4 })
                      Text(formatDate(msg.timestamp))
                        .fontSize(10)
                        .fontColor(COLOR_TEXT_TERTIARY)
                        .margin({ top: 6 })
                    }
                    .alignItems(HorizontalAlign.Start)
                    .layoutWeight(1)
                  }
                  .width('100%')
                  .padding(14)
                  .backgroundColor(msg.role === 'student' ? ThemeProvider.warningLight : ThemeProvider.brandLight)
                  .borderRadius(RADIUS_LG)
                  .margin({ bottom: 8 })
                  .alignItems(VerticalAlign.Top)
                })
              }
              .width('100%')
              .padding(18)
              .backgroundColor(ThemeProvider.cardPremiumBg)
              .borderRadius(RADIUS_XL)
              .shadow(SHADOW_CARD_PREMIUM)
              .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
              .alignItems(HorizontalAlign.Start)
              .margin({ left: 16, right: 16, bottom: 20 })
            }

            // 导出按钮
            Button() {
              Row() {
                Text(ICON_REPORT)
                  .fontSize(16)
                  .fontColor('#FFFFFF')
                  .margin({ right: 8 })
                Text('导出 Markdown 格式报告')
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor('#FFFFFF')
              }
            }
            .width('88%')
            .height(48)
            .linearGradient({
              angle: 135,
              colors: [['#10B981', 0], ['#34D399', 1]]
            })
            .borderRadius(24)
            .shadow(SHADOW_BTN_GLOW)
            .margin({ bottom: 30 })
            .onClick(() => { this.showMarkdown = true })
          }
          .padding({ top: 12 })
        }
        .opacity(this.sectionsOpacity)
        .translate({ y: this.sectionsTranslateY })
        .animation({ duration: DURATION_ENTER, curve: Curve.EaseOut })
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ThemeProvider.bg)
  }

  scoreColor(s: number): string {
    if (s >= 80) return ThemeProvider.success
    if (s >= 60) return ThemeProvider.warning
    return ThemeProvider.danger
  }
}
