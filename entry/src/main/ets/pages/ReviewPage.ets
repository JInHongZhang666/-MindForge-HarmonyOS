import { router } from '@kit.ArkUI'
import { SRCard, SRScheduleModel } from '../model/SRSchedule'
import { KnowledgeHealthModel, CourseHealth } from '../model/KnowledgeHealth'
import { EvaluationReport } from '../model/EvaluationModel'
import { CourseModel } from '../model/CourseModel'
import { StorageService } from '../service/StorageService'
import { SRScheduler } from '../service/SRScheduler'
import { HapticService } from '../service/HapticService'
import { FlashcardCard } from '../components/FlashcardCard'
import {
  COLOR_BG, COLOR_SURFACE, COLOR_TEXT_PRIMARY, COLOR_TEXT_SECONDARY,
  COLOR_TEXT_TERTIARY, COLOR_Q1, COLOR_Q2, COLOR_Q3,
  COLOR_PRIMARY, COLOR_HEALTHY, COLOR_FADING, COLOR_CRITICAL,
  SHADOW_MD, SHADOW_SM, SHADOW_GLOW_Q2, SHADOW_CARD_PREMIUM,
  SHADOW_BTN_GLOW,
  RADIUS_XL, RADIUS_2XL, RADIUS_LG, RADIUS_MD,
  DURATION_NORMAL, DURATION_ENTER, BACKDROP_BLUR_MD, GLASS_BORDER_STRONG,
  GRADIENT_ACCENT_Q2, GRADIENT_DECOR_Q2, GRADIENT_DECOR_DARK_Q2,
  DECOR_ORB_SIZE_LG
} from '../common/constants'
import { ThemeProvider } from '../common/ThemeProvider'
import { IconButton } from '../components/IconButton'
import {
  ICON_BACK, ICON_STAR, ICON_TARGET, ICON_CHART, ICON_FIRE
} from '../common/Icons'

@Entry
@Component
struct ReviewPage {
  @StorageProp('mindforge_dark_mode') isDark: boolean = false
  @State cards: SRCard[] = []
  @State currentIndex: number = 0
  @State showAnswer: boolean = false
  @State isFlipped: boolean = false
  @State isComplete: boolean = false
  @State correctCount: number = 0
  @State totalReviewed: number = 0
  @State avgQuality: number = 0
  @State qualitySum: number = 0
  @State sessionStart: number = 0
  @State healthAfterReview: number = 0
  @State noCards: boolean = false
  @State contentOpacity: number = 0
  @State orbPulse: number = 0
  @State completionScale: number = 0.8
  private courseId: string = ''
  private orbAnimTimer: number = 0

  async aboutToAppear(): Promise<void> {
    this.sessionStart = Date.now()
    const params = router.getParams() as Record<string, Object>
    this.courseId = params?.['courseId'] as string ?? ''
    const ctx = getContext(this)
    await StorageService.init(ctx)

    // 加载待复习卡片
    const allCards = await SRScheduler.loadCards(this.courseId)
    if (this.courseId) {
      this.cards = SRScheduleModel.getDueCards(allCards)
    } else {
      // 无 courseId 时加载全部待复习
      const allLoaded = await SRScheduler.loadAllCards()
      this.cards = SRScheduleModel.getDueCards(allLoaded)
    }

    this.noCards = this.cards.length === 0
    HapticService.light()

    // 入场动画
    animateTo({ duration: DURATION_ENTER, curve: Curve.EaseOut }, () => {
      this.contentOpacity = 1
    })
    if (this.noCards) {
      this.startOrbBreathing()
    }
  }

  aboutToDisappear(): void {
    if (this.orbAnimTimer) {
      clearInterval(this.orbAnimTimer)
      this.orbAnimTimer = 0
    }
  }

  private remainingCardsCount(): number {
    return this.cards.filter(c => c.nextReviewAt <= Date.now()).length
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

        Text(`${ICON_STAR} 间隔复习`)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_TEXT_PRIMARY)
          .margin({ left: 10 })
          .layoutWeight(1)

        if (!this.isComplete && !this.noCards) {
          Row() {
            Text(`${ICON_FIRE} ${this.correctCount}`)
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(COLOR_HEALTHY)
              .margin({ right: 12 })
            Text(`${this.totalReviewed}/${this.cards.length}`)
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(COLOR_TEXT_TERTIARY)
          }
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 8 })
      .backgroundColor(ThemeProvider.glassBgStrong)
      .backdropBlur(BACKDROP_BLUR_MD)
      .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })

      if (this.noCards) {
        // 空状态
        Stack() {
          Column() {
            // 装饰光晕球
            Column()
              .width(DECOR_ORB_SIZE_LG)
              .height(DECOR_ORB_SIZE_LG)
              .borderRadius(DECOR_ORB_SIZE_LG / 2)
              .linearGradient({
                angle: 135,
                colors: ThemeProvider.isDark
                  ? [['#431407', 0], ['#7C2D12', 1]]
                  : [['#F97316', 0], ['#FED7AA', 1]]
              })
              .opacity(0.12 + Math.sin(this.orbPulse) * 0.05)
              .blur(40)
              .position({ x: '50%', y: 180 })
              .markAnchor({ x: '50%', y: '50%' })

            Text(ICON_TARGET)
              .fontSize(56)
              .fontColor(ThemeProvider.isDark ? '#FB923C' : '#FDBA74')
              .margin({ top: 80, bottom: 16 })
            Text('暂无待复习卡片')
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_TEXT_PRIMARY)
            Text('完成第一问后AI自动从知识图谱生成闪卡\n完成第三问后错题自动转为闪卡')
              .fontSize(13)
              .fontColor(COLOR_TEXT_TERTIARY)
              .textAlign(TextAlign.Center)
              .lineHeight(20)
              .margin({ top: 6, bottom: 24 })

            if (this.courseId) {
              Button() {
                Text('返回学习空间')
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor('#FFFFFF')
              }
              .height(44)
              .backgroundColor(COLOR_PRIMARY)
              .borderRadius(22)
              .padding({ left: 24, right: 24 })
              .onClick(() => router.back({ url: '' }))
            }
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
        }
      } else if (this.isComplete) {
        // 完成页面
        Scroll() {
          Column() {
            Stack() {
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
                .position({ x: '50%', y: 60 })
                .markAnchor({ x: '50%', y: '50%' })

              // 发光外环
              Column()
                .width(100)
                .height(100)
                .borderRadius(50)
                .linearGradient({
                  angle: 135,
                  colors: [['#10B98150', 0], ['#34D39920', 1]]
                })
                .blur(12)
                .position({ x: '50%', y: 42 })
                .markAnchor({ x: '50%', y: '50%' })

              Column()
                .width(80).height(80)
                .borderRadius(40)
                .linearGradient({
                  angle: 135,
                  colors: [['#10B981', 0], ['#34D399', 1]]
                })
                .shadow(SHADOW_BTN_GLOW)
              Text(ICON_STAR)
                .fontSize(36)
            }
            .margin({ top: 36, bottom: 18 })

            Text('复习完成')
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_TEXT_PRIMARY)
            Text(`正确 ${this.correctCount} / ${this.totalReviewed}`)
              .fontSize(15)
              .fontColor(COLOR_TEXT_SECONDARY)
              .margin({ top: 6, bottom: 24 })

            // 统计卡片
            Row({ space: 12 }) {
              this.StatItem(
                `${Math.round(this.correctCount / Math.max(1, this.totalReviewed) * 100)}%`,
                '正确率', COLOR_HEALTHY
              )
              this.StatItem(
                `${this.avgQuality.toFixed(1)}`,
                '平均评分', COLOR_PRIMARY
              )
              this.StatItem(
                `${this.getElapsedMinutes()}`,
                '分钟', COLOR_Q2
              )
            }
            .width('100%')
            .padding({ left: 16, right: 16 })
            .margin({ bottom: 20 })

            // 知识健康度
            if (this.healthAfterReview > 0) {
              Column() {
                Row() {
                  Text(ICON_CHART)
                    .fontSize(16)
                    .fontColor(COLOR_PRIMARY)
                    .margin({ right: 8 })
                  Text('知识健康度')
                    .fontSize(14)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(COLOR_TEXT_PRIMARY)
                  Blank()
                  Text(`${this.healthAfterReview}%`)
                    .fontSize(18)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(this.healthAfterReview >= 80 ? COLOR_HEALTHY :
                      this.healthAfterReview >= 50 ? COLOR_FADING : COLOR_CRITICAL)
                    .fontFamily('monospace')
                }
                .width('100%')
                .margin({ bottom: 8 })

                Progress({
                  value: this.healthAfterReview,
                  total: 100,
                  type: ProgressType.Linear
                })
                  .width('100%')
                  .height(6)
                  .color(this.healthAfterReview >= 80 ? COLOR_HEALTHY :
                    this.healthAfterReview >= 50 ? COLOR_FADING : COLOR_CRITICAL)
                  .backgroundColor(ThemeProvider.isDark ? '#334155' : '#F1F5F9')
                  .borderRadius(3)
              }
              .width('100%')
              .padding(16)
              .backgroundColor(ThemeProvider.glassBgSubtle)
              .backdropBlur(BACKDROP_BLUR_MD)
              .borderRadius(RADIUS_XL)
              .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
              .margin({ left: 16, right: 16, bottom: 16 })
            }

            // 剩余待复习
            if (this.remainingCardsCount() > 0) {
              Text(`还有 ${this.remainingCardsCount()} 张卡片待复习，下次继续加油`)
                .fontSize(12)
                .fontColor(COLOR_TEXT_TERTIARY)
                .margin({ bottom: 18 })
            }

            Button() {
              Text('返回学习空间')
                .fontSize(15)
                .fontWeight(FontWeight.Medium)
                .fontColor('#FFFFFF')
            }
            .width('86%')
            .height(48)
            .linearGradient({
              angle: 135,
              colors: [['#F59E0B', 0], ['#FBBF24', 1]]
            })
            .borderRadius(24)
            .shadow(SHADOW_BTN_GLOW)
            .onClick(() => router.back({ url: '' }))

            Text('系统已自动更新下次复习时间')
              .fontSize(12)
              .fontColor(COLOR_TEXT_TERTIARY)
              .margin({ top: 14, bottom: 30 })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Center)
        }
        .opacity(this.contentOpacity)
        .scale({ x: this.completionScale, y: this.completionScale })
        .animation({ duration: DURATION_ENTER, curve: Curve.EaseOut })
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      } else {
        // 闪卡复习区
        Column() {
          FlashcardCard({
            card: this.cards[this.currentIndex],
            cardIndex: this.currentIndex,
            totalCards: this.cards.length,
            isFlipped: this.isFlipped,
            showAnswer: this.showAnswer,
            onFlip: () => {
              this.isFlipped = true
              this.showAnswer = true
            },
            onRate: (quality: number) => { this.rateCard(quality) }
          })
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 16, right: 16, top: 10, bottom: 16 })
        .justifyContent(FlexAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ThemeProvider.bg)
  }

  @Builder
  StatItem(value: string, label: string, color: string) {
    Column() {
      Text(value)
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .fontColor(color)
        .fontFamily('monospace')
      Text(label)
        .fontSize(11)
        .fontColor(COLOR_TEXT_TERTIARY)
        .margin({ top: 4 })
    }
    .layoutWeight(1)
    .padding(14)
    .backgroundColor(ThemeProvider.glassBgSubtle)
    .backdropBlur(BACKDROP_BLUR_MD)
    .borderRadius(RADIUS_LG)
    .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
  }

  private startOrbBreathing(): void {
    this.orbAnimTimer = setInterval(() => {
      this.orbPulse += 0.05
      if (this.orbPulse > Math.PI * 2) this.orbPulse -= Math.PI * 2
    }, 50)
  }

  private getElapsedMinutes(): number {
    return Math.round((Date.now() - this.sessionStart) / 60000)
  }

  private async refreshHealthData(): Promise<void> {
    const courseId = this.courseId
    const course = await StorageService.getCourseById(courseId)
    if (course === null) {
      return
    }

    const courseCards: SRCard[] = await SRScheduler.loadCards(courseId)
    const reports: EvaluationReport[] = await StorageService.loadReports()
    const courseReports: EvaluationReport[] = []
    for (let i = 0; i < reports.length; i++) {
      if (reports[i].courseId === courseId) {
        courseReports.push(reports[i])
      }
    }

    // 用最新卡片数据计算健康度
    const health = KnowledgeHealthModel.computeHealthForCourse(course, courseCards, courseReports)
    this.healthAfterReview = health.healthScore

    const healthRecord: Record<string, Object> = {
      'courseId': health.courseId,
      'courseTitle': health.courseTitle,
      'healthScore': health.healthScore,
      'lastReviewedAt': health.lastReviewedAt,
      'decayRate': health.decayRate,
      'warningLevel': health.warningLevel
    }
    const existingRaw: Record<string, Object>[] = await StorageService.loadHealthData()
    let found: boolean = false
    for (let i = 0; i < existingRaw.length; i++) {
      if (existingRaw[i].courseId === health.courseId) {
        existingRaw[i] = healthRecord as Record<string, Object>
        found = true
        break
      }
    }
    if (!found) {
      existingRaw.push(healthRecord as Record<string, Object>)
    }
    await StorageService.saveHealthData(existingRaw)
  }

  private getReviewCard(): SRCard {
    return this.cards[this.currentIndex]
  }

  private applyReviewResult(idx: number, updated: SRCard, quality: number): boolean {
    this.cards[idx] = updated
    if (quality >= 3) this.correctCount++
    this.totalReviewed++
    this.qualitySum += quality
    if (idx < this.cards.length - 1) {
      this.currentIndex = idx + 1
      this.isFlipped = false
      this.showAnswer = false
      return false
    }
    this.isComplete = true
    this.avgQuality = this.totalReviewed > 0 ? this.qualitySum / this.totalReviewed : 0
    HapticService.success()
    this.contentOpacity = 1
    this.completionScale = 1
    return true
  }

  private async rateCard(quality: number): Promise<void> {
    const idx = this.currentIndex
    const card = this.getReviewCard()
    const updated = await SRScheduler.submitReview(card, quality)
    if (this.applyReviewResult(idx, updated, quality)) {
      await this.refreshHealthData()
    }
  }
}
