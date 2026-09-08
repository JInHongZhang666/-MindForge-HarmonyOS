import { router } from '@kit.ArkUI'
import { CourseModel } from '../model/CourseModel'
import { EvaluationReport } from '../model/EvaluationModel'
import { Flashcard } from '../model/FlashcardModel'
import { SRCard } from '../model/SRSchedule'
import { DashboardModel, DashboardData, DailyGoal } from '../model/DashboardModel'
import { KnowledgeHealthModel, CourseHealth } from '../model/KnowledgeHealth'
import { StorageService } from '../service/StorageService'
import { SRScheduler } from '../service/SRScheduler'
import { HealthRing } from '../components/HealthRing'
import { RadarChart } from '../components/RadarChart'
import { TrendChart } from '../components/TrendChart'
import { OnboardingTip } from '../components/OnboardingTip'
import { GamificationService } from '../service/GamificationService'
import { AIService } from '../service/AIService'
import {
  COLOR_BG, COLOR_SURFACE, COLOR_TEXT_PRIMARY, COLOR_TEXT_SECONDARY,
  COLOR_TEXT_TERTIARY, COLOR_PRIMARY, COLOR_HEALTHY, COLOR_FADING,
  COLOR_CRITICAL, SHADOW_MD, SHADOW_SM, SHADOW_CARD_PREMIUM,
  SHADOW_BTN_GLOW,
  RADIUS_XL, RADIUS_2XL, RADIUS_LG, BLOOM_LEVELS,
  ONBOARDING_KEY_FIRST_DASHBOARD, SPACE_4,
  GRADIENT_DECOR_BRAND, GRADIENT_DECOR_DARK_BRAND,
  DECOR_ORB_SIZE_LG, DECOR_ORB_SIZE_MD,
  GRADIENT_ACCENT_Q1, GRADIENT_ACCENT_Q2, GRADIENT_ACCENT_Q3,
  RADIUS_FULL, DURATION_ENTER, DURATION_NORMAL, STAGGER_BASE_DELAY
} from '../common/constants'
import { ThemeProvider } from '../common/ThemeProvider'
import { IconButton } from '../components/IconButton'
import {
  ICON_BACK, ICON_CHART, ICON_FIRE, ICON_CLOCK, ICON_BOOK, ICON_LIGHTNING,
  ICON_TARGET, ICON_STAR
} from '../common/Icons'
import { formatDate } from '../common/utils'

@Entry
@Component
struct DashboardPage {
  @StorageProp('mindforge_dark_mode') isDark: boolean = false
  @State dashboardData: DashboardData = this.emptyDashboard()
  @State isLoading: boolean = true
  @State showTip: boolean = false
  @State courses: CourseModel[] = []
  @State srCards: SRCard[] = []
  @State aiAdvice: string = ''
  @State aiAdviceLoading: boolean = false
  @State sparks: number = 0
  @State unlockedAchievements: number = 0
  @State totalAchievements: number = 0
  @State displayHealth: number = 0
  @State displayStudyMin: number = 0
  @State displayStreak: number = 0
  @State displayReviewRate: number = 0
  @State dimBarValues: number[] = [0, 0, 0, 0, 0, 0]
  @State section1Opacity: number = 0
  @State section2Opacity: number = 0
  @State section3Opacity: number = 0
  @State section4Opacity: number = 0
  @State section5Opacity: number = 0
  @State section6Opacity: number = 0

  async aboutToAppear(): Promise<void> {
    const ctx = getContext(this)
    await StorageService.init(ctx)

    this.courses = await StorageService.loadCourses()
    const reports = await StorageService.loadReports()
    const raw = await StorageService.getPreference('review_cards', '[]')
    this.srCards = JSON.parse(raw) as SRCard[]
    const flashcards: Flashcard[] = this.srCards

    const TimeTrackerModule = await import('../service/TimeTracker')
    const TimeTracker = TimeTrackerModule.TimeTracker
    await TimeTracker.init(ctx)
    const todayMinutes = await TimeTracker.getTodayMinutes()
    const dailyData = await TimeTracker.getDailyData(7)

    const dailyGoal: DailyGoal = await StorageService.loadDailyGoal()
    const healths = await this.loadAllHealths()

    this.dashboardData = DashboardModel.buildDashboard(
      this.courses, todayMinutes, flashcards, reports, dailyData,
      dailyGoal.dailyMinutesTarget, healths, this.srCards
    )

    // 加载游戏化数据
    await GamificationService.init()
    this.sparks = GamificationService.getSparks()
    this.unlockedAchievements = GamificationService.getUnlockedCount()
    this.totalAchievements = GamificationService.getTotalCount()

    // 触发成就检查
    await GamificationService.onStreakChange(this.dashboardData.streak)

    // 加载 AI 自适应建议
    this.loadAdaptiveAdvice()

    // 检查首次打开提示
    const rawOnboarding = await StorageService.getPreference('mindforge_onboarding_state', '{}')
    const onboardingState = JSON.parse(rawOnboarding) as Record<string, Object>
    const dismissed = (onboardingState['tipDismissed'] as Record<string, boolean>) ?? {}
    if (!dismissed[ONBOARDING_KEY_FIRST_DASHBOARD]) {
      this.showTip = true
    }

    this.isLoading = false
    // 数字计数动画
    this.animateMetricCounts()
    // 维度条动画
    setTimeout(() => { this.animateDimBars() }, 400)
    // 分区段交错入场
    this.animateSections()
  }

  private animateMetricCounts(): void {
    const healthTarget = this.dashboardData.knowledgeHealth
    const healthStep = Math.max(1, Math.floor(healthTarget / 30))
    const healthTimer = setInterval(() => {
      if (this.displayHealth < healthTarget) {
        this.displayHealth = Math.min(this.displayHealth + healthStep, healthTarget)
      } else {
        clearInterval(healthTimer)
      }
    }, 25)

    const studyMinTarget = this.dashboardData.totalStudyMinutes
    const studyMinStep = Math.max(1, Math.floor(studyMinTarget / 30))
    const studyMinTimer = setInterval(() => {
      if (this.displayStudyMin < studyMinTarget) {
        this.displayStudyMin = Math.min(this.displayStudyMin + studyMinStep, studyMinTarget)
      } else {
        clearInterval(studyMinTimer)
      }
    }, 25)

    const streakTarget = this.dashboardData.streak
    const streakStep = Math.max(1, Math.floor(streakTarget / 30))
    const streakTimer = setInterval(() => {
      if (this.displayStreak < streakTarget) {
        this.displayStreak = Math.min(this.displayStreak + streakStep, streakTarget)
      } else {
        clearInterval(streakTimer)
      }
    }, 25)

    const reviewTarget = this.dashboardData.reviewCompletionRate
    const reviewStep = Math.max(1, Math.floor(reviewTarget / 30))
    const reviewTimer = setInterval(() => {
      if (this.displayReviewRate < reviewTarget) {
        this.displayReviewRate = Math.min(this.displayReviewRate + reviewStep, reviewTarget)
      } else {
        clearInterval(reviewTimer)
      }
    }, 25)
  }

  private animateDimBars(): void {
    const targets: number[] = this.dashboardData.dimensionScores
    for (let i = 0; i < targets.length; i++) {
      const targetIdx = i
      const targetVal = targets[i]
      setTimeout(() => {
        const step: number = Math.max(1, Math.floor(targetVal / 20))
        const timer: number = setInterval(() => {
          if (this.dimBarValues[targetIdx] < targetVal) {
            const newVals: number[] = [...this.dimBarValues]
            newVals[targetIdx] = Math.min(this.dimBarValues[targetIdx] + step, targetVal)
            this.dimBarValues = newVals
          } else {
            clearInterval(timer)
          }
        }, 25)
      }, i * 80)
    }
  }

  private async loadAdaptiveAdvice(): Promise<void> {
    this.aiAdviceLoading = true
    try {
      const reports = await StorageService.loadReports()
      this.aiAdvice = await AIService.generateAdaptivePath(
        this.dashboardData.dimensionScores,
        this.dashboardData.weakDimensions,
        this.dashboardData.knowledgeHealth,
        this.dashboardData.streak,
        reports.length
      )
    } catch (_) {
      this.aiAdvice = this.dashboardData.recommendedAction
    }
    this.aiAdviceLoading = false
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

        Text(`${ICON_CHART} 学习数据中心`)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_TEXT_PRIMARY)
          .margin({ left: 10 })
          .layoutWeight(1)

        // 火花积分
        Row() {
          Text('⚡')
            .fontSize(14)
          Text(`${this.sparks}`)
            .fontSize(12)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_PRIMARY)
            .fontFamily('monospace')
            .margin({ left: 2 })
        }
        .padding({ left: 10, right: 10, top: 5, bottom: 5 })
        .backgroundColor(ThemeProvider.brandLight)
        .borderRadius(RADIUS_FULL)
        .margin({ right: 8 })

        // 成就入口
        Button() {
          Row() {
            Text('🏆')
              .fontSize(13)
            Text(`${this.unlockedAchievements}/${this.totalAchievements}`)
              .fontSize(10)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_TEXT_SECONDARY)
              .margin({ left: 3 })
          }
        }
        .height(32)
        .padding({ left: 10, right: 10 })
        .backgroundColor(ThemeProvider.cardPremiumBg)
        .borderRadius(RADIUS_FULL)
        .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
        .onClick(() => {
          router.pushUrl({ url: 'pages/AchievementsPage' })
        })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 4 })

      // 装饰光晕球
      Stack() {
        Column()
          .width(DECOR_ORB_SIZE_LG)
          .height(DECOR_ORB_SIZE_LG)
          .borderRadius(DECOR_ORB_SIZE_LG / 2)
          .linearGradient({
            angle: 135,
            colors: ThemeProvider.isDark
              ? [['#1E1B4B', 0], ['#312E81', 1]]
              : [['#6366F1', 0], ['#A78BFA', 1]]
          })
          .opacity(0.06)
          .blur(40)
          .position({ x: '-10%', y: '5%' })
          .zIndex(-1)
        Column()
          .width(DECOR_ORB_SIZE_MD)
          .height(DECOR_ORB_SIZE_MD)
          .borderRadius(DECOR_ORB_SIZE_MD / 2)
          .linearGradient({
            angle: 225,
            colors: ThemeProvider.isDark
              ? [['#312E81', 0], ['#1E1B4B', 1]]
              : [['#8B5CF6', 0], ['#6366F1', 1]]
          })
          .opacity(0.04)
          .blur(30)
          .position({ x: '75%', y: '55%' })
          .zIndex(-1)
      }
      .width('100%')
      .position({ x: 0, y: 0 })

      if (this.isLoading) {
        Column() {
          LoadingProgress().width(40).height(40).color(COLOR_PRIMARY).margin({ top: 80 })
          Text('加载中...').fontSize(14).fontColor(COLOR_TEXT_TERTIARY).margin({ top: 12 })
        }
        .width('100%')
        .layoutWeight(1)
      } else {
        Scroll() {
          Column() {
            // 引导提示
            if (this.showTip) {
              OnboardingTip({
                message: '这里追踪你的学习数据：时长、掌握度、趋势一目了然',
                autoDismissMs: 4000,
                onDismiss: async () => {
                  this.showTip = false
                  await this.dismissTip(ONBOARDING_KEY_FIRST_DASHBOARD)
                }
              })
              .margin({ left: 16, right: 16, bottom: 8 })
            }

            // 顶部指标卡
            Row({ space: 10 }) {
              this.MetricCard(ICON_CHART, `${this.displayHealth}%`, '知识健康度',
                this.displayHealth >= 80 ? COLOR_HEALTHY :
                this.displayHealth >= 50 ? COLOR_FADING : COLOR_CRITICAL
              )
              this.MetricCard(ICON_CLOCK, `${this.displayStudyMin}`, '总学习(分)',
                COLOR_PRIMARY
              )
            }
            .width('100%')
            .padding({ left: 16, right: 16 })
            .margin({ bottom: 8 })
            .opacity(this.section1Opacity)
            .translate({ y: (1 - this.section1Opacity) * 15 })

            Row({ space: 10 }) {
              this.MetricCard(ICON_FIRE, `${this.displayStreak}天`, '连续学习',
                '#F97316'
              )
              this.MetricCard(ICON_BOOK, `${this.displayReviewRate}%`, '复习完成率',
                this.displayReviewRate >= 70 ? COLOR_HEALTHY :
                this.displayReviewRate >= 40 ? COLOR_FADING : COLOR_CRITICAL
              )
            }
            .width('100%')
            .padding({ left: 16, right: 16 })
            .margin({ bottom: 14 })
            .opacity(this.section2Opacity)
            .translate({ y: (1 - this.section2Opacity) * 15 })

            // 雷达图
            RadarChart({
              scores: this.dashboardData.dimensionScores.length === 6
                ? this.dashboardData.dimensionScores : [0, 0, 0, 0, 0, 0],
              chartSize: 240,
              title: '布鲁姆6维掌握度'
            })
            .margin({ bottom: 12 })
            .opacity(this.section3Opacity)
            .translate({ y: (1 - this.section3Opacity) * 15 })

            // 趋势图
            TrendChart({
              data: this.dashboardData.weekTrend,
              chartWidth: 340,
              chartHeight: 160
            })
            .margin({ left: 16, right: 16, bottom: 14 })
            .opacity(this.section4Opacity)
            .translate({ y: (1 - this.section4Opacity) * 15 })

            // 各维度进度
            Column() {
              Text('各维度详情')
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor(COLOR_TEXT_SECONDARY)
                .margin({ bottom: 10 })
                .alignSelf(ItemAlign.Start)

              ForEach(BLOOM_LEVELS, (dimName: string, i: number) => {
                Row() {
                  Text(dimName)
                    .fontSize(13)
                    .width(60)
                    .fontColor(COLOR_TEXT_PRIMARY)
                  Progress({
                    value: this.dimBarValues[i] ?? 0,
                    total: 100,
                    type: ProgressType.Linear
                  })
                    .layoutWeight(1)
                    .height(6)
                    .color((this.dimBarValues[i] ?? 0) >= 80 ? COLOR_HEALTHY :
                      (this.dimBarValues[i] ?? 0) >= 50 ? COLOR_FADING : COLOR_CRITICAL)
                    .backgroundColor(ThemeProvider.isDark ? '#334155' : '#F1F5F9')
                    .borderRadius(3)
                    .margin({ left: 12, right: 10 })
                  Text(`${this.dimBarValues[i] ?? 0}%`)
                    .fontSize(12)
                    .fontWeight(FontWeight.Bold)
                    .fontColor((this.dimBarValues[i] ?? 0) >= 80 ? COLOR_HEALTHY :
                      (this.dimBarValues[i] ?? 0) >= 50 ? COLOR_FADING : COLOR_CRITICAL)
                    .fontFamily('monospace')
                    .width(40)
                    .textAlign(TextAlign.End)
                }
                .width('100%')
                .padding({ top: 6, bottom: 6 })
              })
            }
            .width('100%')
            .padding(16)
            .backgroundColor(ThemeProvider.surface)
            .borderRadius(RADIUS_XL)
            .shadow(SHADOW_MD)
            .margin({ left: 16, right: 16, bottom: 14 })
            .opacity(this.section5Opacity)
            .translate({ y: (1 - this.section5Opacity) * 15 })

            // AI 自适应建议卡片
            Column() {
              Row() {
                Text('🤖')
                  .fontSize(16)
                  .margin({ right: 8 })
                Text('AI 学习教练')
                  .fontSize(14)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(COLOR_TEXT_PRIMARY)
                Blank()
                if (this.aiAdviceLoading) {
                  LoadingProgress()
                    .width(14)
                    .height(14)
                    .color(COLOR_PRIMARY)
                } else {
                  Text('✨ 新')
                    .fontSize(9)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#FFFFFF')
                    .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                    .backgroundColor(COLOR_PRIMARY)
                    .borderRadius(RADIUS_FULL)
                }
              }
              .width('100%')
              .margin({ bottom: 10 })

              Text(this.aiAdvice || this.dashboardData.recommendedAction || '完成首次测评后，AI将为你生成个性化学习建议')
                .fontSize(13)
                .fontColor(COLOR_TEXT_SECONDARY)
                .lineHeight(20)
                .margin({ bottom: 8 })

              if (this.dashboardData.weakDimensions.length > 0) {
                Row() {
                  Text('🎯 薄弱维度：')
                    .fontSize(11)
                    .fontColor(COLOR_TEXT_TERTIARY)
                  Text(this.dashboardData.weakDimensions.join(' · '))
                    .fontSize(11)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(COLOR_FADING)
                }
                .margin({ bottom: 8 })
              }

              if (this.dashboardData.pendingReviews > 0 && this.courses.length > 0) {
                Button() {
                  Row() {
                    Text('📝 去复习')
                      .fontSize(12)
                      .fontWeight(FontWeight.Medium)
                      .fontColor('#FFFFFF')
                    Text(` (${this.dashboardData.pendingReviews}项待复习)`)
                      .fontSize(11)
                      .fontColor('#FFFFFF')
                      .opacity(0.8)
                  }
                }
                .height(34)
                .padding({ left: 16, right: 16 })
                .backgroundColor(COLOR_PRIMARY)
                .borderRadius(RADIUS_FULL)
                .shadow({ radius: 8, color: COLOR_PRIMARY + '30', offsetX: 0, offsetY: 4 })
                .onClick(() => {
                  router.pushUrl({
                    url: 'pages/ReviewPage',
                    params: { courseId: this.courses[0].id }
                  })
                })
              }
            }
            .width('100%')
            .padding(16)
            .backgroundColor(ThemeProvider.cardPremiumBg)
            .borderRadius(RADIUS_XL)
            .shadow(SHADOW_CARD_PREMIUM)
            .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
            .margin({ left: 16, right: 16, bottom: 20 })
            .opacity(this.section6Opacity)
            .translate({ y: (1 - this.section6Opacity) * 15 })

            Column().height(30)
          }
          .padding({ top: 8 })
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ThemeProvider.bg)
  }

  @Builder
  MetricCard(icon: string, value: string, label: string, color: string) {
    Stack() {
      Column() {
        Text(icon)
          .fontSize(16)
          .fontColor(color)
          .margin({ bottom: 6 })
        Text(value)
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(color)
          .fontFamily('monospace')
        Text(label)
          .fontSize(10)
          .fontColor(COLOR_TEXT_TERTIARY)
          .margin({ top: 2 })
      }
      .layoutWeight(1)
      .padding(14)
      .backgroundColor(ThemeProvider.cardPremiumBg)
      .borderRadius(RADIUS_XL)
      .shadow(SHADOW_CARD_PREMIUM)
      .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
      .alignItems(HorizontalAlign.Center)

      // 顶部渐变色带
      Column()
        .width('100%')
        .height(3)
        .linearGradient({
          angle: 90,
          colors: [[color, 0], [color + '99', 1]]
        })
        .borderRadius({ topLeft: RADIUS_XL, topRight: RADIUS_XL, bottomLeft: 0, bottomRight: 0 })
        .position({ x: 0, y: 0 })
    }
    .layoutWeight(1)
  }

  private async loadAllHealths(): Promise<CourseHealth[]> {
    const healthData = await StorageService.loadHealthData()
    const healths: CourseHealth[] = []
    for (let i = 0; i < healthData.length; i++) {
      const h = healthData[i]
      const courseHealth: CourseHealth = {
        courseId: h['courseId'] as string ?? '',
        courseTitle: h['courseTitle'] as string ?? '',
        healthScore: (h['healthScore'] as number) ?? 0,
        lastReviewedAt: (h['lastReviewedAt'] as number) ?? 0,
        decayRate: (h['decayRate'] as number) ?? 1.5,
        warningLevel: (h['warningLevel'] as string) ?? 'healthy',
        dimensionHealth: (h['dimensionHealth'] as number[]) ?? [0, 0, 0, 0, 0, 0]
      }
      healths.push(courseHealth)
    }
    return healths
  }

  private async dismissTip(tipKey: string): Promise<void> {
    const raw = await StorageService.getPreference('mindforge_onboarding_state', '{}')
    const state = JSON.parse(raw) as Record<string, Object>
    const dismissed = (state['tipDismissed'] as Record<string, boolean>) ?? {}
    dismissed[tipKey] = true
    state['tipDismissed'] = dismissed
    await StorageService.setPreference('mindforge_onboarding_state', JSON.stringify(state))
  }

  private animateSections(): void {
    const sections = [
      () => { this.section1Opacity = 1 },
      () => { this.section2Opacity = 1 },
      () => { this.section3Opacity = 1 },
      () => { this.section4Opacity = 1 },
      () => { this.section5Opacity = 1 },
      () => { this.section6Opacity = 1 }
    ]
    sections.forEach((setter, i) => {
      setTimeout(() => {
        animateTo({ duration: 350, curve: Curve.EaseOut }, setter)
      }, 100 + i * 70)
    })
  }

  private emptyDashboard(): DashboardData {
    const data: DashboardData = {
      todayMinutes: 0, pendingReviews: 0, streak: 0, goalProgress: 0,
      activeCourseCount: 0, lastActiveCourse: null, recommendedTask: '',
      weekCompletedCourses: 0, knowledgeHealth: 0, dimensionScores: [0, 0, 0, 0, 0, 0],
      weekTrend: [0, 0, 0, 0, 0, 0, 0], reviewCompletionRate: 0,
      totalStudyMinutes: 0, weakDimensions: [], recommendedAction: ''
    }
    return data
  }
}
