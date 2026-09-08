import { router } from '@kit.ArkUI'
import { CourseModel } from '../model/CourseModel'
import { EvaluationReport } from '../model/EvaluationModel'
import { Flashcard } from '../model/FlashcardModel'
import { KnowledgeHealthModel, CourseHealth } from '../model/KnowledgeHealth'
import { LearningGoal, Milestone, LearningPlanModel } from '../model/LearningPlan'
import { UserProfile, UserModel } from '../model/UserModel'
import { StorageService } from '../service/StorageService'
import { TimeTracker, DailyTimeData } from '../service/TimeTracker'
import { RadarChart } from '../components/RadarChart'
import { SkeletonLoader } from '../components/SkeletonLoader'
import { HealthRing } from '../components/HealthRing'
import { GoalCard } from '../components/GoalCard'
import { IconButton } from '../components/IconButton'
import { AppIcon } from '../components/AppIcon'
import {
  COLOR_BG, COLOR_SURFACE, COLOR_PRIMARY, COLOR_PRIMARY_LIGHT,
  COLOR_TEXT_PRIMARY, COLOR_TEXT_SECONDARY, COLOR_TEXT_TERTIARY,
  SHADOW_MD, SHADOW_SM, SHADOW_CARD_PREMIUM, SHADOW_BTN_GLOW,
  COLOR_SUCCESS, ICON_SIZE_XL, COLOR_Q1, COLOR_Q2, COLOR_Q3,
  COLOR_DANGER, COLOR_HEALTHY, COLOR_FADING, COLOR_CRITICAL,
  GRADIENT_ACCENT_PRIMARY, RADIUS_XL, RADIUS_LG, RADIUS_MD,
  DURATION_ENTER, DURATION_NORMAL, STAGGER_BASE_DELAY
} from '../common/constants'
import { ThemeProvider } from '../common/ThemeProvider'
import {
  ICON_BACK, ICON_BOOK, ICON_REPORT, ICON_CLOCK, ICON_CHART,
  ICON_TARGET, ICON_STAR, ICON_AI, ICON_FIRE, ICON_DOT_FILLED,
  ICON_LOCK
} from '../common/Icons'

@Entry
@Component
struct ProfilePage {
  @StorageProp('mindforge_dark_mode') isDark: boolean = false
  @State courses: CourseModel[] = []
  @State reports: EvaluationReport[] = []
  @State todayMinutes: number = 0
  @State weekMinutes: number = 0
  @State avgScore: number = 0
  @State isLoading: boolean = true
  @State dailyData: DailyTimeData[] = []
  @State userLevel: number = 1
  @State userXP: number = 0
  @State healthData: CourseHealth[] = []
  @State activeGoals: LearningGoal[] = []
  @State user: UserProfile | null = null
  @State contentOpacity: number = 0
  @State contentTranslateY: number = 20
  @State animCourseCount: number = 0
  @State animReportCount: number = 0
  @State animTodayMin: number = 0
  @State animWeekMin: number = 0
  private barSettings: RenderingContextSettings = new RenderingContextSettings(true)
  private barCtx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.barSettings)
  private lineSettings: RenderingContextSettings = new RenderingContextSettings(true)
  private lineCtx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.lineSettings)

  async aboutToAppear(): Promise<void> {
    const ctx = getContext(this)
    await StorageService.init(ctx)
    await TimeTracker.init(ctx)
    this.user = await StorageService.loadUserProfile()
    this.courses = await StorageService.loadCourses()
    this.reports = await StorageService.loadReports()
    this.todayMinutes = await TimeTracker.getTodayMinutes()
    this.weekMinutes = await TimeTracker.getWeekMinutes()
    this.dailyData = await TimeTracker.getDailyData(7)
    if (this.reports.length > 0) {
      this.avgScore = Math.round(
        this.reports.reduce((s: number, r: EvaluationReport): number => s + r.totalScore, 0)
        / this.reports.length
      )
    }
    // 计算等级
    this.userXP = this.courses.length * 20 + this.weekMinutes + this.reports.length * 30
    this.userLevel = Math.floor(this.userXP / 100) + 1

    // 加载知识健康度
    const rawCards = await StorageService.getPreference('review_cards', '[]')
    const allCards: Flashcard[] = JSON.parse(rawCards) as Flashcard[]
    const healthList: CourseHealth[] = []
    for (let i = 0; i < this.courses.length; i++) {
      const c = this.courses[i]
      const courseCards: Flashcard[] = []
      for (let j = 0; j < allCards.length; j++) {
        if (allCards[j].courseId === c.id) {
          courseCards.push(allCards[j])
        }
      }
      const courseReports: EvaluationReport[] = []
      for (let k = 0; k < this.reports.length; k++) {
        if (this.reports[k].courseId === c.id) {
          courseReports.push(this.reports[k])
        }
      }
      const health = KnowledgeHealthModel.computeHealthForCourse(c, courseCards, courseReports)
      healthList.push(health)
    }
    this.healthData = healthList

    // 加载进行中的目标
    const goalsRaw: LearningGoal[] = await StorageService.loadGoals()
    this.activeGoals = LearningPlanModel.getActiveGoals(goalsRaw)

    this.isLoading = false

    // 交错入场动画
    animateTo({ duration: DURATION_ENTER, curve: Curve.EaseOut }, () => {
      this.contentOpacity = 1
      this.contentTranslateY = 0
    })
    this.animateStatCounts()
  }

  build() {
    Column() {
      // 头部
      Row() {
        IconButton({
          icon: 'back',
          variant: 'outline',
          btnSize: 'md',
          iconSize: 20,
          onTap: () => router.back({ url: '' })
        })

        Text('个人中心')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(ThemeProvider.textPrimary)
          .margin({ left: 10 })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 6 })

      // ── 用户信息卡 ──
      if (this.user) {
        Stack() {
          Row() {
            AppIcon({
              name: this.resolveUserEmoji(),
              iconSize: 40,
              color: this.resolveUserAvatarColor(),
              withBackground: true,
              bgVariant: 'glass',
              bgSize: 60,
              withGlow: true
            })
            .margin({ right: 14 })

            Column() {
              Row() {
                Text(this.user!.nickname)
                  .fontSize(15)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(ThemeProvider.textPrimary)
                  .maxLines(1)

                Text(UserModel.getGenderLabel(this.user!.gender))
                  .fontSize(12)
                  .fontColor(ThemeProvider.textTertiary)
                  .margin({ left: 6 })
              }

              if (this.user!.bio) {
                Text(this.user!.bio)
                  .fontSize(11)
                  .fontColor(ThemeProvider.textTertiary)
                  .maxLines(1)
                  .margin({ top: 2 })
              }

              Text(`加入于 ${this.formatJoinDate(this.user!.createdAt)}`)
                .fontSize(10)
                .fontColor(ThemeProvider.textTertiary)
                .margin({ top: 2 })
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            IconButton({
              icon: 'edit_profile',
              variant: 'outline',
              btnSize: 'sm',
              iconSize: 16,
              onTap: () => {
                router.pushUrl({
                  url: 'pages/EditProfilePage',
                  params: { userJson: JSON.stringify(this.user) }
                })
              }
            })
          }
          .width('100%')
          .padding(14)
          .backgroundColor(ThemeProvider.cardPremiumBg)
          .borderRadius(RADIUS_LG)
          .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })

          // 顶部渐变色带
          Column()
            .width('100%')
            .height(3)
            .linearGradient({
              angle: 90,
              colors: [[GRADIENT_ACCENT_PRIMARY[0], 0], [GRADIENT_ACCENT_PRIMARY[1], 1]]
            })
            .borderRadius({ topLeft: RADIUS_LG, topRight: RADIUS_LG })
            .position({ x: 0, y: 0 })
        }
        .width('100%')
        .shadow(SHADOW_CARD_PREMIUM)
        .margin({ left: 16, right: 16, bottom: 8 })
      }

      Scroll() {
        Column() {
          if (this.isLoading) {
            Column() {
              SkeletonLoader({ type: 'card', count: 2 })
            }
            .width('100%')
            .padding({ top: 10 })
          }
          // ── 等级条 ──
          Column() {
            Row() {
              Text(`${ICON_STAR} 等级 ${this.userLevel}`)
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_PRIMARY)
              Blank()
              Text(`${this.userXP} / ${this.userLevel * 100} XP`)
                .fontSize(12)
                .fontColor(COLOR_TEXT_TERTIARY)
            }
            .width('100%')
            .margin({ bottom: 10 })
            Progress({
              value: this.userXP % 100,
              total: 100,
              type: ProgressType.Linear
            })
              .width('100%')
              .height(8)
              .color(COLOR_PRIMARY)
              .backgroundColor(ThemeProvider.brandLight)
              .borderRadius(4)
          }
          .width('100%')
          .padding(18)
          .backgroundColor(ThemeProvider.surface)
          .borderRadius(16)
          .shadow(SHADOW_MD)
          .margin({ left: 16, right: 16, bottom: 12 })

          // ── 统计概览 ──
          Column() {
            Row() {
              Text(`${ICON_CHART} 学习概览`)
                .fontSize(14)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT_PRIMARY)
              Blank()
              Text(`平均分 ${ICON_STAR} ${this.avgScore}`)
                .fontSize(11)
                .fontWeight(FontWeight.Medium)
                .fontColor(COLOR_PRIMARY)
            }
            .width('100%')
            .margin({ bottom: 14 })

            Row() {
              this.StatCard(ICON_BOOK, `${this.animCourseCount}`, '课程总数')
              this.StatCard(ICON_REPORT, `${this.animReportCount}`, '评价报告')
              this.StatCard(ICON_CLOCK, `${this.animTodayMin}`, '今日(分)')
              this.StatCard(ICON_CHART, `${this.animWeekMin}`, '本周(分)')
            }
            .width('100%')
            .justifyContent(FlexAlign.SpaceEvenly)
          }
          .width('100%')
          .padding(18)
          .backgroundColor(COLOR_SURFACE)
          .borderRadius(16)
          .shadow(SHADOW_MD)
          .margin({ left: 16, right: 16, bottom: 12 })

          // ── 雷达图 ──
          if (this.reports.length > 0) {
            Column() {
              Text(`${ICON_TARGET} 综合能力`)
                .fontSize(14)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT_PRIMARY)
                .margin({ bottom: 8 })

              RadarChart({
                scores: this.getLatestReportScores(),
                chartSize: 230,
                title: '最新测评能力雷达图'
              })
            }
            .width('100%')
            .padding(18)
            .backgroundColor(COLOR_SURFACE)
            .borderRadius(16)
            .shadow(SHADOW_MD)
            .alignItems(HorizontalAlign.Center)
            .margin({ left: 16, right: 16, bottom: 12 })
          }

          // ── 知识健康度 ──
          if (this.healthData.length > 0) {
            Column() {
              Text(`${ICON_TARGET} 知识健康度`)
                .fontSize(14)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT_PRIMARY)
                .margin({ bottom: 12 })

              Row() {
                ForEach(this.healthData.slice(0, 4), (h: CourseHealth) => {
                  Column() {
                    HealthRing({
                      score: h.healthScore,
                      label: h.courseTitle.length > 6 ? h.courseTitle.substring(0, 5) + '…' : h.courseTitle,
                      ringSize: 72
                    })
                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Center)
                })
              }
              .width('100%')

              Row() {
                Text('健康 ●').fontSize(10).fontColor(COLOR_HEALTHY)
                Text('关注 ◉').fontSize(10).fontColor(COLOR_FADING).margin({ left: 8 })
                Text('危险 ⊘').fontSize(10).fontColor(COLOR_CRITICAL).margin({ left: 8 })
              }
              .width('100%')
              .margin({ top: 8 })
              .justifyContent(FlexAlign.Center)
            }
            .width('100%')
            .padding(18)
            .backgroundColor(COLOR_SURFACE)
            .borderRadius(16)
            .shadow(SHADOW_MD)
            .margin({ left: 16, right: 16, bottom: 12 })
          }

          // ── 本周趋势折线图 ──
          Column() {
            Text(`${ICON_CLOCK} 本周学习时长趋势`)
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_TEXT_PRIMARY)
              .margin({ bottom: 10 })
            Canvas(this.lineCtx)
              .width('100%')
              .height(140)
              .onReady(() => { this.drawLineChart() })
          }
          .width('100%')
          .padding(18)
          .backgroundColor(ThemeProvider.surface)
          .borderRadius(16)
          .shadow(SHADOW_MD)
          .margin({ left: 16, right: 16, bottom: 12 })

          // ── 学科对比柱状图 ──
          if (this.courses.length > 0) {
            Column() {
              Text(`${ICON_CHART} 学科能力对比`)
                .fontSize(14)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT_PRIMARY)
                .margin({ bottom: 14 })

              // Canvas 柱状图
              Canvas(this.barCtx)
                .width('100%')
                .height(180)
                .onReady(() => { this.drawBarChart() })
            }
            .width('100%')
            .padding(18)
            .backgroundColor(COLOR_SURFACE)
            .borderRadius(16)
            .shadow(SHADOW_MD)
            .margin({ left: 16, right: 16, bottom: 12 })
          }

          // ── 进行中的目标 ──
          if (this.activeGoals.length > 0) {
            Column() {
              ForEach(this.activeGoals.slice(0, 2), (goal: LearningGoal) => {
                GoalCard({
                  goal: goal,
                  onMilestoneToggle: async (ms) => {
                    ms.isCompleted = !ms.isCompleted
                    if (ms.isCompleted) {
                      ms.completedAt = Date.now()
                    } else {
                      ms.completedAt = 0
                    }
                    goal.progress = LearningPlanModel.computeProgress(goal.milestones)
                    const allGoals = await StorageService.loadGoals()
                    const idx = allGoals.findIndex((g: LearningGoal) => g.id === goal.id)
                    if (idx >= 0) {
                      allGoals[idx] = goal
                      await StorageService.saveGoals(allGoals)
                    }
                  }
                })
              })
            }
            .width('100%')
            .margin({ left: 16, right: 16, bottom: 12 })
          }

          // ── 最近课程 ──
          if (this.courses.length > 0) {
            Column() {
              Text(`${ICON_BOOK} 最近课程`)
                .fontSize(14)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT_PRIMARY)
                .margin({ bottom: 10 })

              ForEach(this.courses.slice(0, 5), (course: CourseModel) => {
                Row() {
                  Column() {
                    Text(course.title)
                      .fontSize(13)
                      .fontWeight(FontWeight.Medium)
                      .fontColor(COLOR_TEXT_PRIMARY)
                      .maxLines(1)
                    Text(`进度 ${course.progress}%`)
                      .fontSize(11)
                      .fontColor(COLOR_TEXT_TERTIARY)
                      .margin({ top: 2 })
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                  Text(course.progress >= 100 ? '✓' : course.progress >= 50 ? '↻' : '◆')
                    .fontSize(14)
                    .fontColor(course.progress >= 100 ? COLOR_SUCCESS : course.progress >= 50 ? COLOR_PRIMARY : COLOR_TEXT_TERTIARY)
                }
                .width('100%')
                .padding({ top: 8, bottom: 8 })
              })
            }
            .width('100%')
            .padding(18)
            .backgroundColor(COLOR_SURFACE)
            .borderRadius(16)
            .shadow(SHADOW_MD)
            .margin({ left: 16, right: 16, bottom: 12 })
          }

          // ── 成就 ──
          Column() {
            Text(`${ICON_STAR} 学习成就`)
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_TEXT_PRIMARY)
              .margin({ bottom: 12 })

            Grid() {
              GridItem() { this.Badge(ICON_DOT_FILLED, '初学者', this.courses.length >= 1) }
              GridItem() { this.Badge(ICON_BOOK, '探索者', this.courses.length >= 3) }
              GridItem() { this.Badge(ICON_STAR, '学者', this.courses.length >= 5) }
              GridItem() { this.Badge(ICON_AI, '思考者', this.reports.length >= 1) }
              GridItem() { this.Badge(ICON_TARGET, '创新者', this.avgScore >= 80) }
              GridItem() { this.Badge(ICON_CHART, '大师', this.avgScore >= 90) }
              GridItem() { this.Badge(ICON_CLOCK, '专注者', this.todayMinutes >= 30) }
              GridItem() { this.Badge(ICON_FIRE, '马拉松', this.weekMinutes >= 300) }
              GridItem() { this.Badge(ICON_STAR, '连击王', this.reports.length >= 3) }
              GridItem() { this.Badge(ICON_CHART, '数据达人', this.reports.length >= 5) }
              GridItem() { this.Badge(ICON_TARGET, '百发百中', this.avgScore >= 95) }
              GridItem() { this.Badge(ICON_BOOK, '博学者', this.courses.length >= 10) }
            }
            .columnsTemplate('1fr 1fr 1fr')
            .rowsGap(10)
            .columnsGap(10)
            .width('100%')
          }
          .width('100%')
          .padding(18)
          .backgroundColor(COLOR_SURFACE)
          .borderRadius(16)
          .shadow(SHADOW_MD)
          .margin({ left: 16, right: 16, bottom: 20 })
        }
        .padding({ top: 10 })
      }
      .opacity(this.contentOpacity)
      .translate({ y: this.contentTranslateY })
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ThemeProvider.bg)
  }

  @Builder
  StatCard(icon: string, value: string, label: string) {
    Column() {
      Text(icon)
        .fontSize(22)
        .fontColor(COLOR_PRIMARY)
      Text(value)
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLOR_PRIMARY)
        .fontFamily('monospace')
        .margin({ top: 6 })
      Text(label)
        .fontSize(10)
        .fontColor(COLOR_TEXT_TERTIARY)
        .margin({ top: 4 })
    }
    .padding({ top: 4, bottom: 4 })
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  Badge(icon: string, name: string, unlocked: boolean) {
    Column() {
      Text(icon)
        .fontSize(22)
        .fontColor(unlocked ? COLOR_PRIMARY : ThemeProvider.textTertiary)
      Text(name)
        .fontSize(10)
        .fontWeight(FontWeight.Medium)
        .fontColor(unlocked ? ThemeProvider.textPrimary : ThemeProvider.textTertiary)
        .margin({ top: 4 })
      Text(unlocked ? '已解锁' : `${ICON_LOCK} 未解锁`)
        .fontSize(9)
        .fontColor(unlocked ? COLOR_SUCCESS : ThemeProvider.textTertiary)
        .margin({ top: 2 })
    }
    .width('100%')
    .padding({ top: 12, bottom: 12 })
    .backgroundColor(ThemeProvider.isDark ? (unlocked ? '#1E293B' : '#0F172A') : (unlocked ? '#F9FAFB' : '#F3F4F6'))
    .borderRadius(12)
    .alignItems(HorizontalAlign.Center)
    .border({ width: 1, color: unlocked ? (ThemeProvider.isDark ? '#34D39940' : '#10B98120') : ThemeProvider.border })
    .scale({ x: unlocked ? 1 : 1, y: unlocked ? 1 : 1 })
    .animation({ duration: 150, curve: Curve.EaseOut })
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down && unlocked) {
        animateTo({ duration: 100, curve: Curve.EaseOut }, () => {})
      }
    })
  }

  private resolveUserEmoji(): string {
    if (!this.user) return '🔮'
    const preset = UserModel.getAvatarPreset(this.user.avatar)
    return preset ? preset.emoji : '🔮'
  }

  private resolveUserAvatarColor(): string {
    if (!this.user) return '#6366F1'
    const preset = UserModel.getAvatarPreset(this.user.avatar)
    return preset ? preset.colors[0] : '#6366F1'
  }

  private formatJoinDate(ts: number): string {
    const d = new Date(ts)
    return `${d.getFullYear()}/${d.getMonth() + 1}/${d.getDate()}`
  }

  private animateStatCounts(): void {
    interface AnimTarget {
      key: string
      to: number
    }
    const targets: AnimTarget[] = [
      { key: 'animCourseCount', to: this.courses.length },
      { key: 'animReportCount', to: this.reports.length },
      { key: 'animTodayMin', to: this.todayMinutes },
      { key: 'animWeekMin', to: this.weekMinutes }
    ]
    let delay: number = 100
    const self: ProfilePage = this
    for (const t of targets) {
      const step: number = Math.max(1, Math.floor(t.to / 30))
      const timer: number = setInterval((): void => {
        let current: number = 0
        if (t.key === 'animCourseCount') current = self.animCourseCount
        else if (t.key === 'animReportCount') current = self.animReportCount
        else if (t.key === 'animTodayMin') current = self.animTodayMin
        else current = self.animWeekMin
        if (current < t.to) {
          const next: number = Math.min(current + step, t.to)
          if (t.key === 'animCourseCount') self.animCourseCount = next
          else if (t.key === 'animReportCount') self.animReportCount = next
          else if (t.key === 'animTodayMin') self.animTodayMin = next
          else self.animWeekMin = next
        } else {
          clearInterval(timer)
        }
      }, 30)
      delay += 150
    }
  }

  private getLatestReportScores(): number[] {
    const latestReport: EvaluationReport | undefined = this.reports[0]
    if (!latestReport) return []
    return latestReport.dimensionScores.map((dimension): number => dimension.score)
  }

  private drawLineChart(): void {
    const w = 340
    const h = 140
    const padL = 38
    const padR = 16
    const padT = 16
    const padB = 28
    const chartW = w - padL - padR
    const chartH = h - padT - padB
    const data = this.dailyData

    this.lineCtx.clearRect(0, 0, w, h)

    if (data.length === 0) return
    const maxVal = Math.max(...data.map(d => d.minutes), 10)

    // 网格线
    for (let v = 0; v <= maxVal; v += Math.ceil(maxVal / 4)) {
      const y = padT + chartH - (v / maxVal) * chartH
      this.lineCtx.beginPath()
      this.lineCtx.moveTo(padL, y)
      this.lineCtx.lineTo(w - padR, y)
      this.lineCtx.strokeStyle = ThemeProvider.isDark ? '#334155' : '#F1F5F9'
      this.lineCtx.lineWidth = 1
      this.lineCtx.stroke()

      this.lineCtx.fillStyle = ThemeProvider.isDark ? '#64748B' : '#9CA3AF'
      this.lineCtx.font = '9px sans-serif'
      this.lineCtx.textAlign = 'right'
      this.lineCtx.fillText(`${v}`, padL - 6, y + 3)
    }

    // 折线
    this.lineCtx.beginPath()
    const stepX = chartW / Math.max(data.length - 1, 1)
    for (let i = 0; i < data.length; i++) {
      const x = padL + i * stepX
      const y = padT + chartH - (data[i].minutes / maxVal) * chartH
      i === 0 ? this.lineCtx.moveTo(x, y) : this.lineCtx.lineTo(x, y)
    }
    this.lineCtx.strokeStyle = '#6366F1'
    this.lineCtx.lineWidth = 2.5
    this.lineCtx.stroke()

    // 数据点
    for (let i = 0; i < data.length; i++) {
      const x = padL + i * stepX
      const y = padT + chartH - (data[i].minutes / maxVal) * chartH

      this.lineCtx.beginPath()
      this.lineCtx.arc(x, y, 5, 0, 2 * Math.PI)
      this.lineCtx.fillStyle = ThemeProvider.isDark ? '#1E293B' : '#FFFFFF'
      this.lineCtx.fill()
      this.lineCtx.strokeStyle = '#6366F1'
      this.lineCtx.lineWidth = 2
      this.lineCtx.stroke()

      // X 轴日期
      this.lineCtx.fillStyle = ThemeProvider.isDark ? '#94A3B8' : '#6B7280'
      this.lineCtx.font = '9px sans-serif'
      this.lineCtx.textAlign = 'center'
      this.lineCtx.fillText(data[i].date, x, h - 6)
    }
  }

  private drawBarChart(): void {
    const barColors = ['#4F6EF7', '#F59E0B', '#10B981', '#EF4444', '#8B5CF6', '#EC4899']
    const barLabels = this.courses.slice(0, 6).map(c => {
      const title = c.title.length > 4 ? c.title.substring(0, 4) + '..' : c.title
      return title
    })
    const barValues = this.courses.slice(0, 6).map(c => c.progress)
    const n = barValues.length
    if (n === 0) return

    const w = 340
    const h = 180
    const padL = 40
    const padR = 20
    const padT = 24
    const padB = 32
    const chartW = w - padL - padR
    const chartH = h - padT - padB
    const barW = Math.min(chartW / n * 0.6, 44)

    this.barCtx.clearRect(0, 0, w, h)

    // Y轴标签
    this.barCtx.fillStyle = ThemeProvider.isDark ? '#64748B' : '#9CA3AF'
    this.barCtx.font = '9px sans-serif'
    this.barCtx.textAlign = 'right'
    for (let v = 0; v <= 100; v += 25) {
      const y = padT + chartH - (v / 100) * chartH
      this.barCtx.fillText(`${v}`, padL - 6, y + 3)
      // 参考线
      this.barCtx.beginPath()
      this.barCtx.moveTo(padL, y)
      this.barCtx.lineTo(w - padR, y)
      this.barCtx.strokeStyle = ThemeProvider.isDark ? '#334155' : '#F3F4F6'
      this.barCtx.lineWidth = 1
      this.barCtx.stroke()
    }

    // 绘制柱状
    for (let i = 0; i < n; i++) {
      const bw = barW
      const bx = padL + (chartW / n) * i + (chartW / n - bw) / 2
      const bh = (barValues[i] / 100) * chartH
      const by = padT + chartH - bh

      // 柱体(渐变)
      this.barCtx.fillStyle = barColors[i % barColors.length] + 'C0'
      this.barCtx.fillRect(bx, by, bw, bh)

      // 顶部值
      this.barCtx.fillStyle = ThemeProvider.isDark ? '#CBD5E1' : '#374151'
      this.barCtx.font = 'bold 9px sans-serif'
      this.barCtx.textAlign = 'center'
      this.barCtx.fillText(`${barValues[i]}`, bx + bw / 2, by - 5)

      // X轴标签
      this.barCtx.fillStyle = ThemeProvider.isDark ? '#94A3B8' : '#6B7280'
      this.barCtx.font = '9px sans-serif'
      this.barCtx.fillText(barLabels[i], bx + bw / 2, h - 8)
    }
  }
}
