import { router, curves } from '@kit.ArkUI'
import { CourseModel } from '../model/CourseModel'
import { EvaluationReport } from '../model/EvaluationModel'
import { Flashcard } from '../model/FlashcardModel'
import { DashboardModel, DashboardData, DailyGoal } from '../model/DashboardModel'
import { LearningGoal, Milestone, LearningPlanModel } from '../model/LearningPlan'
import { UserProfile, UserModel } from '../model/UserModel'
import { StorageService } from '../service/StorageService'
import { CrawlerService } from '../service/CrawlerService'
import { CourseCard } from '../components/CourseCard'
import { GoalCard } from '../components/GoalCard'
import { AppIcon } from '../components/AppIcon'
import { StatBadge } from '../components/StatBadge'
import { EmptyState } from '../components/EmptyState'
import { FloatingTimer } from '../components/FloatingTimer'
import { FocusTimer } from '../components/FocusTimer'
import { FocusCompleteDialog } from '../components/FocusCompleteDialog'
import { IconButton } from '../components/IconButton'
import { FocusTimerService } from '../service/FocusTimerService'
import {
  COLOR_PRIMARY, COLOR_SURFACE, COLOR_TEXT_PRIMARY,
  COLOR_TEXT_SECONDARY, COLOR_TEXT_TERTIARY,
  SHADOW_MD, SHADOW_SM, SHADOW_CARD_PREMIUM,
  COURSE_STATUS, RADIUS_XL, RADIUS_2XL, RADIUS_3XL,
  Q_ICONS, Q_NUMBERS, Q_LABELS,
  COLOR_HEALTHY, COLOR_FADING, COLOR_CRITICAL,
  GLASS_BACKGROUND, GLASS_BACKGROUND_DARK, GLASS_BORDER, GLASS_BORDER_DARK,
  GLASS_BG_STRONG, GLASS_BG_STRONG_DARK,
  CHAT_BUBBLE_USER, CHAT_BUBBLE_AI_LIGHT, CHAT_BUBBLE_AI_DARK,
  TAB_FADE_DURATION, BACKDROP_BLUR_MD, STAGGER_DELAY,
  DURATION_NORMAL, CURVE_SPRING, SHADOW_BTN_GLOW,
  GRADIENT_DECOR_BRAND, GRADIENT_DECOR_DARK_BRAND,
  DECOR_ORB_SIZE_LG, DECOR_ORB_SIZE_MD
} from '../common/constants'
import { ThemeProvider } from '../common/ThemeProvider'
import {
  ICON_SEARCH, ICON_STAR, ICON_BOOK, ICON_CHART, ICON_DOT_FILLED, ICON_TARGET,
  ICON_FIRE, ICON_CLOCK, ICON_LIGHTNING,
  ICON_CROWN, ICON_BULB, ICON_Q1, ICON_Q2, ICON_TROPHY, ICON_SPARKLE
} from '../common/Icons'
import {
  APPKV_FOCUS_COMPLETED
} from '../common/constants'
import { formatDate } from '../common/utils'

// ── Tab 配置 ──
interface TabItem {
  icon: string
  activeIcon: string
  label: string
}

// ── LLM消息接口 ──
interface LLMMessage {
  role: string
  content: string
}

// ── 阴影选项接口 ──
interface ShadowOptions {
  radius: number
  color: string
  offsetX: number
  offsetY: number
}

const TABS: TabItem[] = [
  { icon: '◇', activeIcon: '◆', label: '学习' },
  { icon: '⬡', activeIcon: '⬡', label: 'AI对话' },
  { icon: '▣', activeIcon: '▣', label: '笔记' },
  { icon: '◷', activeIcon: '◷', label: '复习' },
  { icon: '◉', activeIcon: '◉', label: '我的' }
]

@Entry
@Component
struct MainPage {
  @StorageProp('mindforge_dark_mode') isDark: boolean = false
  @State currentTab: number = 0
  @State courses: CourseModel[] = []
  @State searchText: string = ''
  @State isRefreshing: boolean = false
  @State searchFocused: boolean = false
  @State dashboardData: DashboardData = DashboardModel.buildDashboard([], 0, [], [], [], 30)
  @State dailyGoal: DailyGoal = DashboardModel.createDefaultGoal()
  @State activeGoals: LearningGoal[] = []
  @State headerCollapsed: boolean = false
  @State headerDragOffset: number = 0
  @StorageProp(APPKV_FOCUS_COMPLETED) focusCompleted: number = 0
  @State showTimer: boolean = false
  // 动画状态
  @State previousTab: number = 0
  @State tabSlideDirection: number = 0
  @State tabContentOpacity: number = 1
  @State tabContentTranslateX: number = 0
  @State courseListEntrance: number = 0
  private headerDragStartY: number = 0
  private completionDialogController: CustomDialogController | null = null
  private completionCheckTimerId: number = 0
  private static readonly HEADER_EXPANDED_HEIGHT: number = 420
  private static readonly HEADER_COLLAPSED_HEIGHT: number = 80
  private static readonly COLLAPSE_THRESHOLD: number = 60
  private context: Context = getContext(this)
  private goalRingSettings: RenderingContextSettings = new RenderingContextSettings(true)
  private goalRingCtx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.goalRingSettings)

  async aboutToAppear(): Promise<void> {
    await StorageService.init(this.context)
    this.courses = await StorageService.loadCourses()
    await this.loadDashboardData()
    this.startCompletionCheck()
  }

  async onPageShow(): Promise<void> {
    const user = await StorageService.loadUserProfile()
    if (user) {
      AppStorage.setOrCreate('mindforge_profile_json', JSON.stringify(user))
    }
  }

  aboutToDisappear(): void {
    this.stopCompletionCheck()
  }

  async loadDashboardData(): Promise<void> {
    this.dailyGoal = await StorageService.loadDailyGoal()

    const TimeTrackerModule = await import('../service/TimeTracker')
    const TimeTracker = TimeTrackerModule.TimeTracker
    await TimeTracker.init(this.context)
    const todayMinutes = await TimeTracker.getTodayMinutes()
    const dailyData = await TimeTracker.getDailyData(7)

    const raw = await StorageService.getPreference('review_cards', '[]')
    const allCards: Flashcard[] = JSON.parse(raw) as Flashcard[]
    const now = Date.now()
    const pendingCards: Flashcard[] = []
    for (let i = 0; i < allCards.length; i++) {
      if (allCards[i].nextReviewAt <= now) {
        pendingCards.push(allCards[i])
      }
    }

    const reports = await StorageService.loadReports()

    this.dashboardData = DashboardModel.buildDashboard(
      this.courses, todayMinutes, pendingCards, reports, dailyData,
      this.dailyGoal.dailyMinutesTarget
    )

    const goalsRaw: LearningGoal[] = await StorageService.loadGoals()
    this.activeGoals = LearningPlanModel.getActiveGoals(goalsRaw)
  }

  async refreshCourses(): Promise<void> {
    this.courses = await StorageService.loadCourses()
  }

  build() {
    Stack() {
      Column() {
        // ── 内容区 (含 Tab 切换动画) ──
        Stack() {
          if (this.currentTab === 0) { this.HomeTab() }
          else if (this.currentTab === 1) { this.AITab() }
          else if (this.currentTab === 2) { this.NotesTab() }
          else if (this.currentTab === 3) { this.ReviewTab() }
          else { this.ProfileTab() }
        }
        .layoutWeight(1)
        .width('100%')
        .opacity(this.tabContentOpacity)
        .translate({ x: this.tabContentTranslateX })
        .animation({ duration: 250, curve: curves.cubicBezierCurve(0.4, 0, 0.2, 1) })

        // ── 底部导航栏 ──
        this.BottomTabBar()
      }
      .width('100%')
      .height('100%')
      .backgroundColor(ThemeProvider.bg)

      // FocusTimer 全屏覆盖层
      if (this.showTimer) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(ThemeProvider.overlayColor)
          .onClick(() => { this.showTimer = false })

        Column() {
          FocusTimer({
            courseTitle: ''
          })
        }
        .width('100%')
        .position({ x: 0, y: '50%' })
        .translate({ x: 0, y: '-50%' })
        .zIndex(1001)
      }

      // Floating timer widget (shown when timer active but not in full-screen)
      if (!this.showTimer) {
        FloatingTimer({
          onTap: () => {
            this.showTimer = true
          }
        })
      }
    }
    .width('100%')
    .height('100%')
  }

  // ═══ 底部导航栏 ═══
  @Builder
  BottomTabBar() {
    Row() {
      ForEach(TABS, (tab: TabItem, index: number) => {
        Stack() {
          // 激活指示器发光背景
          if (index === this.currentTab) {
            Column()
              .width(36)
              .height(3)
              .borderRadius(1.5)
              .backgroundColor(ThemeProvider.brand)
              .shadow({ radius: 6, color: ThemeProvider.brand + '40', offsetX: 0, offsetY: 0 })
              .position({ x: '50%', y: 3 })
              .translate({ x: -18 })
              .animation({ duration: TAB_FADE_DURATION, curve: CURVE_SPRING })
          }

          Column() {
            Text(index === this.currentTab ? tab.activeIcon : tab.icon)
              .fontSize(index === this.currentTab ? 22 : 20)
              .fontColor(index === this.currentTab ? ThemeProvider.brand : ThemeProvider.tabInactive)
              .fontWeight(index === this.currentTab ? FontWeight.Bold : FontWeight.Normal)
              .scale({ x: index === this.currentTab ? 1.15 : 1, y: index === this.currentTab ? 1.15 : 1 })
              .animation({ duration: TAB_FADE_DURATION, curve: CURVE_SPRING })
            Text(tab.label)
              .fontSize(10)
              .fontWeight(index === this.currentTab ? FontWeight.Bold : FontWeight.Normal)
              .fontColor(index === this.currentTab ? ThemeProvider.brand : ThemeProvider.tabInactive)
              .margin({ top: 2 })
          }
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
        }
        .layoutWeight(1)
        .height(56)
        .onClick(() => {
          if (index !== this.currentTab) {
            this.previousTab = this.currentTab
            this.tabSlideDirection = index > this.currentTab ? 1 : -1
            this.tabContentOpacity = 0
            this.tabContentTranslateX = this.tabSlideDirection * 25
            setTimeout(() => {
              this.currentTab = index
              this.tabContentTranslateX = this.tabSlideDirection * -25
              animateTo({ duration: 250, curve: curves.cubicBezierCurve(0.4, 0, 0.2, 1) }, () => {
                this.tabContentOpacity = 1
                this.tabContentTranslateX = 0
              })
            }, 180)
          }
        })
      })
    }
    .width('100%')
    .height(56)
    .backgroundColor(ThemeProvider.glassBgStrong)
    .backdropBlur(BACKDROP_BLUR_MD)
    .padding({ bottom: 4 })
    .shadow({ radius: 20, color: ThemeProvider.isDark ? '#00000030' : '#00000010', offsetX: 0, offsetY: -4 })
    .border({ width: { top: 0.5 }, color: ThemeProvider.glassBorderStrong })
  }

  // ═══ Tab 0: 首页（课程列表） ═══
  @Builder
  HomeTab() {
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
              ? [['#1E1B4B', 0], ['#312E81', 1]]
              : [['#6366F1', 0], ['#A78BFA', 1]]
          })
          .opacity(0.1)
          .blur(35)
          .position({ x: '55%', y: '15%' })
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
          .opacity(0.07)
          .blur(25)
          .position({ x: '-10%', y: '60%' })
          .zIndex(-1)
        Column() {
          Column()
            .width('100%')
            .height(280)
            .linearGradient({
              direction: GradientDirection.Bottom,
              colors: ThemeProvider.isDark
                ? [['#1E1B4B', 0], ['#312E81', 0.5], [ThemeProvider.bg, 1]]
                : [['#6366F1', 0], ['#8B5CF6', 0.5], ['#F8FAFC', 1]]
            })
            .position({ x: 0, y: 0 })
            .zIndex(-1)

          Row() {
            Column() {
              Text('MindForge')
                .fontSize(30)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FFFFFF')
              Text('AI时代 · 三问高效学习')
                .fontSize(12)
                .fontColor('#FFFFFF')
                .opacity(0.85)
                .margin({ top: 4 })
            }
            .alignItems(HorizontalAlign.Start)

            Blank()

            IconButton({
              icon: 'settings',
              variant: 'glass',
              btnSize: 'md',
              iconSize: 20,
              onTap: () => router.pushUrl({ url: 'pages/SettingsPage' })
            })
          }
          .width('100%')
          .alignItems(VerticalAlign.Top)
          .padding({ left: 24, right: 24, top: 16, bottom: 4 })

          Column() {
            Row() {
              Text(ICON_SEARCH)
                .fontSize(18)
                .fontColor(COLOR_TEXT_TERTIARY)
                .margin({ left: 8 })
              TextInput({
                placeholder: '探索任何领域，如：量子计算、心理学...',
                text: this.searchText
              })
                .fontSize(15)
                .layoutWeight(1)
                .height(52)
                .backgroundColor('transparent')
                .border({ width: 0 })
                .padding({ left: 8, right: 8 })
                .placeholderColor('#94A3B8')
                .onChange((value: string) => { this.searchText = value })
                .onSubmit(() => { this.createCourse() })
              if (this.searchText.length > 0) {
                Button({ type: ButtonType.Circle }) {
                  Text('→')
                    .fontSize(18)
                    .fontColor('#FFFFFF')
                }
                .width(38).height(38)
                .backgroundColor('#6366F1')
                .margin({ right: 8 })
                .onClick(() => { this.createCourse() })
              }
            }
            .width('100%')
            .height(52)
            .backgroundColor(ThemeProvider.isDark ? GLASS_BACKGROUND_DARK : GLASS_BACKGROUND)
            .backdropBlur(20)
            .borderRadius(RADIUS_3XL)
            .shadow(SHADOW_MD)
            .border({ width: 1, color: ThemeProvider.isDark ? GLASS_BORDER_DARK : '#E2E8F0' })

            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(['高等数学', '机器学习', '鸿蒙开发', '经济学原理', '哲学导论', '人工智能'], (tag: string) => {
                Text(tag)
                  .fontSize(12)
                  .fontColor(ThemeProvider.textSecondary)
                  .padding({ left: 14, right: 14, top: 8, bottom: 8 })
                  .backgroundColor(ThemeProvider.isDark ? '#1E293BB8' : '#FFFFFFCC')
                  .borderRadius(RADIUS_XL)
                  .margin({ right: 8, bottom: 8 })
                  .shadow(SHADOW_SM)
                  .onClick(() => {
                    this.searchText = tag
                    this.createCourse()
                  })
              })
            }
            .width('100%')
            .margin({ top: 12 })
          }
          .padding({ left: 24, right: 24, top: 12, bottom: 8 })

          this.DashboardSection()
        }
        .width('100%')
        .height(MainPage.HEADER_EXPANDED_HEIGHT)
        .translate({ y: this.headerDragOffset })

        Column() {
          Row()
            .width(36)
            .height(4)
            .borderRadius(2)
            .backgroundColor('#CBD5E1')
        }
        .width('100%')
        .height(28)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .position({ x: 0, y: this.headerCollapsed ? MainPage.HEADER_COLLAPSED_HEIGHT - 28 : MainPage.HEADER_EXPANDED_HEIGHT - 28 })
        .backgroundColor(this.headerCollapsed ? ThemeProvider.bg : Color.Transparent)
        .gesture(
          PanGesture({ direction: PanDirection.Vertical })
            .onActionStart(() => {
              this.headerDragStartY = this.headerDragOffset
            })
            .onActionUpdate((event: GestureEvent) => {
              const maxDrag = -(MainPage.HEADER_EXPANDED_HEIGHT - MainPage.HEADER_COLLAPSED_HEIGHT)
              const target = this.headerDragStartY + event.offsetY
              this.headerDragOffset = Math.max(maxDrag, Math.min(0, target))
            })
            .onActionEnd(() => {
              const maxDrag = -(MainPage.HEADER_EXPANDED_HEIGHT - MainPage.HEADER_COLLAPSED_HEIGHT)
              const midPoint = maxDrag / 2
              if (this.headerDragOffset < midPoint) {
                animateTo({ duration: 250, curve: Curve.EaseOut }, () => {
                  this.headerDragOffset = maxDrag
                  this.headerCollapsed = true
                })
              } else {
                animateTo({ duration: 250, curve: Curve.EaseOut }, () => {
                  this.headerDragOffset = 0
                  this.headerCollapsed = false
                })
              }
            })
        )
      }
      .width('100%')
      .height(this.headerCollapsed ? MainPage.HEADER_COLLAPSED_HEIGHT : MainPage.HEADER_EXPANDED_HEIGHT)
      .clip(true)
      .gesture(
        TapGesture()
          .onAction(() => {
            if (this.headerCollapsed) {
              animateTo({ duration: 300, curve: Curve.EaseOut }, () => {
                this.headerDragOffset = 0
                this.headerCollapsed = false
              })
            }
          })
      )

      if (this.courses.length === 0) {
        Scroll() {
          Column() {
            Text(`${ICON_STAR} 三问学习法 · 三步解锁任何领域`)
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor(ThemeProvider.textPrimary)
              .margin({ top: 16, bottom: 20 })

            Row() {
              ForEach([0, 1, 2], (i: number) => {
                Column() {
                  Stack() {
                    Column()
                      .width(56)
                      .height(56)
                      .borderRadius(28)
                      .linearGradient({
                        direction: GradientDirection.Bottom,
                        colors: i === 0 ? [['#6366F1', 0], ['#8B5CF6', 1]] :
                          i === 1 ? [['#F97316', 0], ['#FB923C', 1]] : [['#10B981', 0], ['#34D399', 1]]
                      })
                    Text(Q_ICONS[i]).fontSize(24)
                  }
                  .margin({ bottom: 10 })

                  Text(Q_NUMBERS[i]).fontSize(10).fontColor(ThemeProvider.textTertiary)
                  Text(Q_LABELS[i]).fontSize(12).fontWeight(FontWeight.Medium).fontColor(ThemeProvider.textPrimary)
                  Text(i === 0 ? '构建知识框架' : i === 1 ? '辨析多元观点' : '检验学习成果')
                    .fontSize(10).fontColor(ThemeProvider.textTertiary).margin({ top: 4 })
                }
                .width('30%')
                .alignItems(HorizontalAlign.Center)
                .padding({ top: 16, bottom: 16 })
                .backgroundColor(i === 0 ? ThemeProvider.q1Light : i === 1 ? ThemeProvider.q2Light : ThemeProvider.q3Light)
                .borderRadius(RADIUS_2XL)
              })
            }
            .width('100%')
            .justifyContent(FlexAlign.SpaceBetween)
            .margin({ bottom: 20 })

            Column() {
              Text(`${ICON_TARGET} 输入学习主题，即刻开始探索`)
                .fontSize(13).fontColor(ThemeProvider.brand).fontWeight(FontWeight.Medium)
            }
            .padding({ left: 20, right: 20, top: 10, bottom: 10 })
            .backgroundColor(ThemeProvider.brandLight)
            .borderRadius(RADIUS_XL)
          }
          .width('100%')
          .alignItems(HorizontalAlign.Center)
          .padding({ left: 24, right: 24, bottom: 40 })
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      } else {
        Column() {
          // 统计条
          Row() {
            StatBadge({ icon: 'book', text: `${this.courses.length} 门课程` })
            StatBadge({ icon: 'chart', text: `${this.completedCount()} 已完成` })
            StatBadge({ icon: 'dot_filled', text: `${this.averageProgress()}% 平均进度` })
          }
          .width('100%')
          .padding({ left: 24, right: 24, top: 4, bottom: 8 })
          .justifyContent(FlexAlign.SpaceBetween)

          Refresh({ refreshing: $$this.isRefreshing }) {
            List({ space: 14 }) {
              ForEach(this.courses, (course: CourseModel, index: number) => {
                ListItem() {
                  CourseCard({
                    title: course.title,
                    keywords: course.keywords,
                    progress: course.progress,
                    status: course.status,
                    currentQ: course.currentQ,
                    lastAccessedAt: course.lastAccessedAt,
                    animationDelay: index * 60,
                    onCardClick: () => {
                      course.lastAccessedAt = Date.now()
                      course.status = COURSE_STATUS.ACTIVE
                      StorageService.updateCourse(course)
                      router.pushUrl({
                        url: 'pages/LearningSpace',
                        params: { courseId: course.id }
                      })
                    },
                    onDelete: async () => {
                      await StorageService.deleteCourse(course.id)
                      this.courses = await StorageService.loadCourses()
                    },
                    onArchive: async () => {
                      course.status = course.status === COURSE_STATUS.ARCHIVED
                        ? COURSE_STATUS.ACTIVE : COURSE_STATUS.ARCHIVED
                      await StorageService.updateCourse(course)
                      this.courses = await StorageService.loadCourses()
                    },
                    onUpload: () => {
                      router.pushUrl({
                        url: 'pages/LearningSpace',
                        params: { courseId: course.id, showUpload: true }
                      })
                    }
                  })
                }
              })
            }
            .layoutWeight(1)
            .padding({ left: 20, right: 20, top: 4, bottom: 20 })
            .scrollBar(BarState.Off)
            .edgeEffect(EdgeEffect.Spring)
          }
          .onRefreshing(async () => {
            this.isRefreshing = true
            await this.refreshCourses()
            this.isRefreshing = false
          })
        }
        .layoutWeight(1)
      }
    }
    .width('100%')
    .height('100%')
  }

  // ═══ 仪表盘区域 ═══
  @Builder
  DashboardSection() {
    Column() {
      // Row 1: Goal ring + Stats
      Row() {
        // 目标进度环
        Stack() {
          Canvas(this.goalRingCtx)
            .width(68)
            .height(68)
            .onReady(() => { this.drawGoalRing() })
          Column() {
            Text(`${Math.round(this.dashboardData.goalProgress * 100)}%`)
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_PRIMARY)
              .fontFamily('monospace')
            Text('今日目标')
              .fontSize(9)
              .fontColor(COLOR_TEXT_TERTIARY)
          }
          .width(68)
          .height(68)
          .justifyContent(FlexAlign.Center)
        }

        // 中间统计
        Column() {
          Row() {
            Text(`${ICON_FIRE} ${this.dashboardData.streak}天`)
              .fontSize(13)
              .fontWeight(FontWeight.Bold)
              .fontColor('#F97316')
            Blank()
            Text(`${ICON_CLOCK} ${this.dashboardData.todayMinutes}分钟`)
              .fontSize(12)
              .fontColor(COLOR_TEXT_SECONDARY)
          }
          .width('100%')
          .margin({ bottom: 6 })

          Row() {
            Text(`${ICON_BOOK} ${this.dashboardData.pendingReviews}张待复习`)
              .fontSize(12)
              .fontColor(this.dashboardData.pendingReviews > 0 ? '#EF4444' : COLOR_TEXT_TERTIARY)
            Blank()
            Text(`${this.dashboardData.activeCourseCount}门课程`)
              .fontSize(12)
              .fontColor(COLOR_TEXT_TERTIARY)
          }
          .width('100%')
        }
        .layoutWeight(1)
        .margin({ left: 14 })
      }
      .width('100%')

      // AI 推荐任务
      if (this.dashboardData.recommendedTask) {
        Row() {
          Text(ICON_LIGHTNING)
            .fontSize(13)
            .fontColor('#F59E0B')
            .margin({ right: 8 })
          Text(this.dashboardData.recommendedTask)
            .fontSize(12)
            .fontColor(COLOR_TEXT_SECONDARY)
            .layoutWeight(1)
            .maxLines(2)
        }
        .width('100%')
        .padding(12)
        .backgroundColor(ThemeProvider.warningLight)
        .borderRadius(10)
        .margin({ top: 12 })
      }

      // 进行中的目标
      if (this.activeGoals.length > 0) {
        Column() {
          ForEach(this.activeGoals.slice(0, 1), (goal: LearningGoal) => {
            GoalCard({
              goal: goal,
              onMilestoneToggle: async (ms: Milestone) => {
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
        .margin({ top: 12 })
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 4, bottom: 4 })
  }

  private drawGoalRing(): void {
    const size = 68
    const cx = size / 2
    const cy = size / 2
    const radius = 26
    const lineWidth = 6
    const progress = Math.max(0, Math.min(1, this.dashboardData.goalProgress))

    this.goalRingCtx.clearRect(0, 0, size, size)

    // 背景环
    this.goalRingCtx.beginPath()
    this.goalRingCtx.arc(cx, cy, radius, 0, 2 * Math.PI)
    this.goalRingCtx.strokeStyle = ThemeProvider.isDark ? '#334155' : '#F1F5F9'
    this.goalRingCtx.lineWidth = lineWidth
    this.goalRingCtx.lineCap = 'round'
    this.goalRingCtx.stroke()

    // 进度弧
    if (progress > 0) {
      this.goalRingCtx.beginPath()
      const startAngle = -Math.PI / 2
      const endAngle = startAngle + 2 * Math.PI * progress
      this.goalRingCtx.arc(cx, cy, radius, startAngle, endAngle)
      this.goalRingCtx.strokeStyle = progress >= 1 ? COLOR_HEALTHY : COLOR_PRIMARY
      this.goalRingCtx.lineWidth = lineWidth
      this.goalRingCtx.lineCap = 'round'
      this.goalRingCtx.stroke()
    }
  }

  // ═══ Tab 1: AI导师对话 ═══
  @Builder
  AITab() {
    AITutorContent()
  }

  // ═══ Tab 2: 学习笔记 ═══
  @Builder
  NotesTab() {
    NotesContent()
  }

  // ═══ Tab 3: 复习入口 ═══
  @Builder
  ReviewTab() {
    Column() {
      Row() {
        Text('◷ 复习中心')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_TEXT_PRIMARY)
        Blank()
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 8 })

      Column() {
        // 闪卡复习入口
        Row() {
          Stack() {
            Column()
              .width(56).height(56)
              .borderRadius(28)
              .linearGradient({ angle: 135, colors: [['#F59E0B', 0], ['#FBBF24', 1]] })
              .shadow({ radius: 12, color: '#F59E0B30', offsetX: 0, offsetY: 4 })
            Text('◷').fontSize(24)
          }
          .margin({ right: 14 })

          Column() {
            Text('间隔复习')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_TEXT_PRIMARY)
            Text('SM-2 科学记忆算法')
              .fontSize(12)
              .fontColor(COLOR_TEXT_TERTIARY)
              .margin({ top: 2 })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Text('›')
            .fontSize(22)
            .fontColor(COLOR_TEXT_TERTIARY)
        }
        .width('100%')
        .padding(16)
        .backgroundColor(ThemeProvider.glassBgStrong)
        .backdropBlur(BACKDROP_BLUR_MD)
        .borderRadius(RADIUS_XL)
        .shadow(SHADOW_CARD_PREMIUM)
        .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
        .margin({ bottom: 10 })
        .onClick(() => {
          router.pushUrl({ url: 'pages/ReviewPage' })
        })

        // 数据中心入口
        Row() {
          Stack() {
            Column()
              .width(56).height(56)
              .borderRadius(28)
              .linearGradient({ angle: 135, colors: [['#6366F1', 0], ['#8B5CF6', 1]] })
              .shadow({ radius: 12, color: '#6366F130', offsetX: 0, offsetY: 4 })
            Text('▤').fontSize(24)
          }
          .margin({ right: 14 })

          Column() {
            Text('学习数据中心')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_TEXT_PRIMARY)
            Text('知识健康度 · 趋势分析')
              .fontSize(12)
              .fontColor(COLOR_TEXT_TERTIARY)
              .margin({ top: 2 })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Text('›')
            .fontSize(22)
            .fontColor(COLOR_TEXT_TERTIARY)
        }
        .width('100%')
        .padding(16)
        .backgroundColor(ThemeProvider.glassBgStrong)
        .backdropBlur(BACKDROP_BLUR_MD)
        .borderRadius(RADIUS_XL)
        .shadow(SHADOW_CARD_PREMIUM)
        .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
        .onClick(() => {
          router.pushUrl({ url: 'pages/DashboardPage' })
        })
      }
      .padding({ left: 16, right: 16, top: 8 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ThemeProvider.bg)
  }

  // ═══ Tab 4: 个人中心 ═══
  @Builder
  ProfileTab() {
    ProfileContent()
  }

  private completedCount(): number {
    return this.courses.filter(c => c.progress >= 100).length
  }

  private averageProgress(): number {
    if (this.courses.length === 0) return 0
    return Math.round(this.courses.reduce((s, c) => s + c.progress, 0) / this.courses.length)
  }

  private startCompletionCheck(): void {
    this.completionCheckTimerId = setInterval(() => {
      if (FocusTimerService.consumeCompletion()) {
        this.showFocusCompleteDialog()
      }
    }, 500)
  }

  private stopCompletionCheck(): void {
    if (this.completionCheckTimerId) {
      clearInterval(this.completionCheckTimerId)
      this.completionCheckTimerId = 0
    }
  }

  private showFocusCompleteDialog(): void {
    const isFocusDone = FocusTimerService.getIsFocusMode()
    this.completionDialogController = new CustomDialogController({
      builder: FocusCompleteDialog({
        isFocusMode: isFocusDone,
        sessionCount: FocusTimerService.getSessionCount(),
        courseTitle: FocusTimerService.getCourseTitle(),
        onStartBreak: async () => {
          await FocusTimerService.switchToBreak()
        },
        onStartNextFocus: async () => {
          await FocusTimerService.switchToFocus()
        },
        onDismiss: () => {}
      }),
      autoCancel: false,
      alignment: DialogAlignment.Center,
      customStyle: true
    })
    this.completionDialogController.open()
  }

  async createCourse(): Promise<void> {
    const text = this.searchText.trim()
    if (!text) return
    const keywords = text
      .replace(/[？?？，,。.！!/\\-]/g, ' ')
      .split(' ')
      .filter(k => k.length > 1)
      .slice(0, 5)

    const course = new CourseModel(text, keywords.length > 0 ? keywords : [text])
    course.status = COURSE_STATUS.ACTIVE
    const materials = await CrawlerService.searchMaterials(keywords)
    course.materials = materials
    await StorageService.addCourse(course)
    this.courses = await StorageService.loadCourses()
    this.searchText = ''
    router.pushUrl({
      url: 'pages/LearningSpace',
      params: { courseId: course.id }
    })
  }
}

// ═══ AI导师对话内容组件 ═══
@Component
struct AITutorContent {
  @State courses: CourseModel[] = []
  @State selectedCourseId: string = ''
  @State messages: ConversationMessageUI[] = []
  @State inputText: string = ''
  @State isLoading: boolean = false
  @State quickPrompts: string[] = ['举个例子', '为什么重要', '实际应用场景', '有哪些不同观点']
  private scroller: Scroller = new Scroller()

  async aboutToAppear(): Promise<void> {
    this.courses = await StorageService.loadCourses()
    if (this.courses.length > 0) {
      this.selectedCourseId = this.courses[0].id
    }
  }

  async onCourseChange(courseId: string): Promise<void> {
    this.selectedCourseId = courseId
    const key = `chat_history_${courseId}`
    const raw = await StorageService.getPreference(key, '[]')
    this.messages = JSON.parse(raw) as ConversationMessageUI[]
  }

  build() {
    Column() {
      // 顶部
      Row() {
        Text('⬡ AI导师对话')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_TEXT_PRIMARY)
        Blank()
        if (this.messages.length > 0) {
          Text('清空')
            .fontSize(12)
            .fontColor('#EF4444')
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .backgroundColor('#FEF2F2')
            .borderRadius(14)
            .onClick(async () => {
              this.messages = []
              await this.saveHistory()
            })
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 8 })

      // 课程选择器
      if (this.courses.length > 0) {
        Scroll() {
          Row({ space: 8 }) {
            ForEach(this.courses.slice(0, 8), (course: CourseModel) => {
              Text(course.title.length > 8 ? course.title.substring(0, 7) + '…' : course.title)
                .fontSize(12)
                .fontWeight(this.selectedCourseId === course.id ? FontWeight.Bold : FontWeight.Normal)
                .fontColor(this.selectedCourseId === course.id ? '#FFFFFF' : COLOR_TEXT_SECONDARY)
                .padding({ left: 14, right: 14, top: 7, bottom: 7 })
                .backgroundColor(this.selectedCourseId === course.id ? ThemeProvider.brand : ThemeProvider.bgAlt)
                .borderRadius(16)
                .onClick(() => { this.onCourseChange(course.id) })
            })
          }
          .padding({ left: 16, right: 16 })
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .height(42)
        .margin({ bottom: 6 })
      }

      // 消息列表
      Scroll(this.scroller) {
        Column() {
          if (this.messages.length === 0) {
            Column() {
              Text('⬡')
                .fontSize(48)
                .fontColor(ThemeProvider.isDark ? '#312E81' : '#C7D2FE')
                .margin({ top: 60, bottom: 16 })
              Text('开始与AI导师对话')
                .fontSize(17)
                .fontWeight(FontWeight.Bold)
                .fontColor(ThemeProvider.textPrimary)
              Text('选择课程后，AI将基于相关知识背景\n为你答疑解惑')
                .fontSize(13)
                .fontColor(ThemeProvider.textTertiary)
                .textAlign(TextAlign.Center)
                .lineHeight(20)
                .margin({ top: 8, bottom: 30 })
            }
            .width('100%')
            .alignItems(HorizontalAlign.Center)
          }

          ForEach(this.messages, (msg: ConversationMessageUI, msgIndex: number) => {
            Column() {
              if (msg.role === 'user') {
                Row() {
                  Blank()
                  Column() {
                    Text(msg.content)
                      .fontSize(14)
                      .fontColor('#FFFFFF')
                      .lineHeight(22)
                      .padding(14)
                      .backgroundColor(COLOR_PRIMARY)
                      .borderRadius({ topLeft: 18, topRight: 18, bottomLeft: 18, bottomRight: 4 })
                      .constraintSize({ maxWidth: '78%' })
                  }
                }
                .width('100%')
                .margin({ bottom: 10 })
              } else {
                Row() {
                  Column() {
                    Row() {
                      Text('⬡').fontSize(14).fontColor(COLOR_PRIMARY).margin({ right: 6 })
                      Text('AI导师')
                        .fontSize(10)
                        .fontColor(COLOR_PRIMARY)
                        .fontWeight(FontWeight.Bold)
                    }
                    .margin({ bottom: 6 })

                    Text(msg.content)
                      .fontSize(14)
                      .fontColor(COLOR_TEXT_PRIMARY)
                      .lineHeight(22)
                      .padding(14)
                      .backgroundColor(ThemeProvider.chatBubbleAi)
                      .borderRadius({ topLeft: 18, topRight: 18, bottomLeft: 4, bottomRight: 18 })
                      .constraintSize({ maxWidth: '85%' })
                  }
                  .alignItems(HorizontalAlign.Start)
                  Blank()
                }
                .width('100%')
                .margin({ bottom: 10 })
              }
            }
            .width('100%')
            .padding({ left: 12, right: 12 })
          })

          // Loading indicator
          if (this.isLoading) {
            Row() {
              Text('⬡').fontSize(14).fontColor(COLOR_PRIMARY).margin({ right: 6 })
              Text('AI正在思考...')
                .fontSize(12)
                .fontColor(COLOR_TEXT_TERTIARY)
            }
            .padding({ left: 16, top: 8, bottom: 8 })
            .width('100%')
          }
        }
        .padding({ top: 10, bottom: 8 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .onTouch(() => {
        // Scroll to bottom on new messages handled in sendMessage
      })

      // 快捷提问
      if (this.messages.length > 0) {
        Scroll() {
          Row({ space: 8 }) {
            ForEach(this.quickPrompts, (prompt: string) => {
              Text(prompt)
                .fontSize(11)
                .fontColor(ThemeProvider.brand)
                .padding({ left: 12, right: 12, top: 7, bottom: 7 })
                .backgroundColor(ThemeProvider.brandLight)
                .borderRadius(14)
                .onClick(() => { this.sendMessage(prompt) })
            })
          }
          .padding({ left: 16, right: 16 })
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .height(38)
        .margin({ bottom: 4 })
      }

      // 输入区
      Row() {
        TextArea({
          text: this.inputText,
          placeholder: '输入你的问题...'
        })
          .fontSize(14)
          .layoutWeight(1)
          .height(44)
          .maxLength(2000)
          .backgroundColor(ThemeProvider.bgAlt)
          .borderRadius(22)
          .padding({ left: 16, right: 16, top: 10, bottom: 10 })
          .placeholderColor(COLOR_TEXT_TERTIARY)
          .border({ width: 0 })
          .onChange((value: string) => { this.inputText = value })

        Button({ type: ButtonType.Circle }) {
          Text('↑')
            .fontSize(20)
            .fontColor('#FFFFFF')
        }
        .width(44)
        .height(44)
        .backgroundColor(this.inputText.trim().length > 0 ? COLOR_PRIMARY : '#D1D5DB')
        .margin({ left: 10 })
        .enabled(this.inputText.trim().length > 0)
        .shadow(this.inputText.trim().length > 0
          ? SHADOW_SM as ShadowOptions
          : { radius: 0, color: 'transparent', offsetX: 0, offsetY: 0 } as ShadowOptions)
        .onClick(() => { this.sendMessage() })
      }
      .width('100%')
      .padding({ left: 14, right: 14, top: 8, bottom: 8 })
      .backgroundColor(ThemeProvider.surface)
      .border({ width: { top: 0.5 }, color: ThemeProvider.divider })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ThemeProvider.bg)
  }

  async sendMessage(promptText?: string): Promise<void> {
    const text = (promptText ?? this.inputText).trim()
    if (!text || this.isLoading) return

    const userMsg: ConversationMessageUI = {
      role: 'user',
      content: text,
      timestamp: Date.now()
    }
    this.messages.push(userMsg)
    if (!promptText) {
      this.inputText = ''
    }
    this.isLoading = true

    // 调用 AI 对话
    try {
      const course = this.courses.find(c => c.id === this.selectedCourseId)
      const topic = course?.title ?? '通用知识'

      const aiReply = await this.callAI(topic, text)

      const aiMsg: ConversationMessageUI = {
        role: 'assistant',
        content: aiReply,
        timestamp: Date.now()
      }
      this.messages.push(aiMsg)
    } catch (_) {
      const aiMsg: ConversationMessageUI = {
        role: 'assistant',
        content: '抱歉，AI服务暂时不可用。请检查网络连接和API配置。',
        timestamp: Date.now()
      }
      this.messages.push(aiMsg)
    }

    this.isLoading = false
    await this.saveHistory()
  }

  async callAI(topic: string, userMessage: string): Promise<string> {
    const AIServiceModule = await import('../service/AIService')
    const AIService = AIServiceModule.AIService

    // 构建上下文消息列表
    const chatMessages: LLMMessage[] = [
      {
        role: 'system',
        content: `你是MindForge AI学习导师，专注于"${topic}"领域。请基于以下原则回答：1. 准确、深入、有条理 2. 使用通俗易懂的语言 3. 鼓励批判性思维 4. 引导用户深入思考。请用中文回答，回答控制在300字以内。`
      } as LLMMessage
    ]

    // 添加最近10条历史消息
    const recentHistory = this.messages.slice(-10)
    for (const msg of recentHistory) {
      const newMsg: LLMMessage = { role: msg.role, content: msg.content }
      chatMessages.push(newMsg)
    }
    const userMsg: LLMMessage = { role: 'user', content: userMessage }
    chatMessages.push(userMsg)

    // 调用LLM
    try {
      const result = await AIService.callLLMWithMessagesForChat(chatMessages)
      return result
    } catch (_) {
      // Fallback: 生成有意义的模拟回复
      return this.generateSmartReply(topic, userMessage)
    }
  }

  generateSmartReply(topic: string, question: string): string {
    const q = question.toLowerCase()
    if (q.includes('例子') || q.includes('举例')) {
      return `关于"${topic}"的经典例子：\n\n以量子计算为例，传统计算机用0和1表示信息，而量子计算机利用叠加态原理，可以同时表示0和1的叠加。这就像一枚旋转的硬币——在停下来之前，它同时处于正面和反面的"可能性"中。\n\n这种特性使得量子计算机在特定问题上（如大数分解、药物分子模拟）有指数级的速度优势。`
    }
    if (q.includes('重要') || q.includes('为什么')) {
      return `"${topic}"之所以重要，主要有三个原因：\n\n1. **理论基础**：它构成了后续学习的认知框架，没有扎实的基础很难深入\n2. **实践价值**：掌握核心概念后，你可以更快地理解和应用相关技术\n3. **思维能力**：学习过程本身就是对逻辑思维和分析能力的训练\n\n建议通过第一问的知识图谱来建立系统化的理解。`
    }
    if (q.includes('应用') || q.includes('场景')) {
      return `"${topic}"在现实中有丰富的应用场景：\n\n- **科研领域**：用于理论建模和实验设计\n- **工业应用**：优化生产流程、提升效率\n- **日常生活**：帮助我们做出更理性的决策\n\n你可以尝试思考一下，在你的工作或学习中，"${topic}"的知识可以如何应用？`
    }
    if (q.includes('观点') || q.includes('不同')) {
      return `关于"${topic}"，学术界和实践领域存在几种不同的观点：\n\n**理论派**强调概念体系的完整性和严谨性，认为掌握理论基础是最重要的\n\n**实践派**主张通过实际项目来驱动学习，在实践中发现问题再回归理论\n\n**整合派**认为两者应该交替进行——先快速建立直观理解，再通过理论学习深化\n\n你更倾向于哪种观点呢？这没有标准答案，取决于你的学习目标和风格。`
    }
    return `关于"${topic}"中你提到的这个问题，让我从几个角度来分析：\n\n首先，核心概念需要理解透彻。建议回顾一下知识图谱中相关的节点和关系。\n\n其次，可以尝试用自己的话将这个概念解释给别人听——这是检验理解的很好的方法。\n\n如果你有更具体的问题，或者想深入某个方面，请随时告诉我！`
  }

  async saveHistory(): Promise<void> {
    if (!this.selectedCourseId) return
    const key = `chat_history_${this.selectedCourseId}`
    await StorageService.setPreference(key, JSON.stringify(this.messages.slice(-50)))
  }
}

// ═══ 学习笔记内容组件 ═══
@Component
struct NotesContent {
  @State courses: CourseModel[] = []
  @State notesByCourse: Map<string, LearningNoteUI[]> = new Map()
  @State selectedCourseId: string = ''
  @State showEditor: boolean = false
  @State editingNote: LearningNoteUI | null = null
  @State editTitle: string = ''
  @State editContent: string = ''
  @State isPreview: boolean = false

  async aboutToAppear(): Promise<void> {
    this.courses = await StorageService.loadCourses()
    await this.loadAllNotes()
  }

  async loadAllNotes(): Promise<void> {
    const allNotes = await StorageService.loadNotes()
    const map = new Map<string, LearningNoteUI[]>()
    for (const note of allNotes) {
      const list = map.get(note.courseId) ?? []
      list.push({
        id: note.id,
        courseId: note.courseId,
        title: note.title,
        content: note.content,
        preview: note.content.replace(/[#*`>\-]/g, '').substring(0, 60),
        createdAt: note.createdAt,
        updatedAt: note.updatedAt
      })
      map.set(note.courseId, list)
    }
    // 按时间排序
    const mapKeys = map.keys()
    let keyResult = mapKeys.next()
    while (!keyResult.done) {
      const notes = map.get(keyResult.value)
      if (notes) {
        notes.sort((a, b) => b.updatedAt - a.updatedAt)
      }
      keyResult = mapKeys.next()
    }
    this.notesByCourse = map
  }

  getCourseNotes(): LearningNoteUI[] {
    return this.notesByCourse.get(this.selectedCourseId) ?? []
  }

  getTotalNoteCount(): number {
    let total = 0
    const noteValues = this.notesByCourse.values()
    let valResult = noteValues.next()
    while (!valResult.done) {
      total += valResult.value.length
      valResult = noteValues.next()
    }
    return total
  }

  build() {
    Column() {
      // 头部
      Row() {
        Text('▣ 学习笔记')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_TEXT_PRIMARY)
        Blank()
        Text(`${this.getTotalNoteCount()} 条笔记`)
          .fontSize(12)
          .fontColor(COLOR_TEXT_TERTIARY)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 8 })

      if (this.showEditor) {
        // ── 编辑器视图 ──
        Column() {
          Row() {
            Button({ type: ButtonType.Circle }) {
              Text('‹').fontSize(22).fontColor(COLOR_TEXT_PRIMARY)
            }
            .width(36).height(36)
            .backgroundColor(COLOR_SURFACE)
            .shadow(SHADOW_SM)
            .onClick(() => {
              this.showEditor = false
              this.editingNote = null
            })

            Text(this.editingNote ? '编辑笔记' : '新建笔记')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_TEXT_PRIMARY)
              .layoutWeight(1)
              .margin({ left: 10 })

            Text(this.isPreview ? '编辑' : '预览')
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(COLOR_PRIMARY)
              .padding({ left: 12, right: 12, top: 6, bottom: 6 })
              .backgroundColor(ThemeProvider.brandLight)
              .borderRadius(14)
              .onClick(() => { this.isPreview = !this.isPreview })
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 8, bottom: 8 })

          // 标题输入
          TextInput({
            placeholder: '笔记标题',
            text: this.editTitle
          })
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .width('100%')
            .height(48)
            .backgroundColor('transparent')
            .border({ width: 0 })
            .padding({ left: 16, right: 16 })
            .onChange((value: string) => { this.editTitle = value })

          Divider().height(1).color('#F1F5F9').margin({ left: 16, right: 16 })

          if (this.isPreview) {
            // Markdown 预览
            Scroll() {
              Text(this.renderMarkdown(this.editContent))
                .fontSize(14)
                .fontColor(COLOR_TEXT_PRIMARY)
                .lineHeight(24)
                .padding(16)
                .width('100%')
            }
            .layoutWeight(1)
          } else {
            // 编辑区
            TextArea({
              text: this.editContent,
              placeholder: '开始写笔记...\n\n支持 Markdown 格式：\n# 标题\n- 列表\n**粗体**\n`代码`'
            })
              .fontSize(14)
              .layoutWeight(1)
              .width('100%')
              .padding(16)
              .backgroundColor('transparent')
              .border({ width: 0 })
              .placeholderColor(COLOR_TEXT_TERTIARY)
              .onChange((value: string) => { this.editContent = value })
          }

          // 操作栏
          Row() {
            if (this.editingNote) {
              Button() {
                Text('删除')
                  .fontSize(14)
                  .fontColor('#EF4444')
              }
              .height(44)
              .backgroundColor('#FEF2F2')
              .borderRadius(22)
              .padding({ left: 20, right: 20 })
              .onClick(async () => {
                if (this.editingNote) {
                  await StorageService.deleteNote(this.editingNote.id)
                  this.showEditor = false
                  this.editingNote = null
                  await this.loadAllNotes()
                }
              })
            }
            Blank()
            Button() {
              Text('保存')
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor('#FFFFFF')
            }
            .height(44)
            .backgroundColor(this.editTitle.trim().length > 0 ? COLOR_PRIMARY : '#D1D5DB')
            .borderRadius(22)
            .padding({ left: 28, right: 28 })
            .enabled(this.editTitle.trim().length > 0)
            .shadow(this.editTitle.trim().length > 0
              ? SHADOW_SM as ShadowOptions
              : { radius: 0, color: 'transparent', offsetX: 0, offsetY: 0 } as ShadowOptions)
            .onClick(async () => { await this.saveNote() })
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 8, bottom: 8 })
          .backgroundColor(COLOR_SURFACE)
        }
        .width('100%')
        .height('100%')
        .backgroundColor(COLOR_SURFACE)
      } else {
        // ── 笔记列表视图 ──
        // 课程筛选
        if (this.courses.length > 0) {
          Scroll() {
            Row({ space: 8 }) {
              ForEach(this.courses.slice(0, 8), (course: CourseModel) => {
                Text(course.title.length > 8 ? course.title.substring(0, 7) + '…' : course.title)
                  .fontSize(12)
                  .fontWeight(this.selectedCourseId === course.id ? FontWeight.Bold : FontWeight.Normal)
                  .fontColor(this.selectedCourseId === course.id ? '#FFFFFF' : COLOR_TEXT_SECONDARY)
                  .padding({ left: 14, right: 14, top: 7, bottom: 7 })
                  .backgroundColor(this.selectedCourseId === course.id ? ThemeProvider.brand : ThemeProvider.bgAlt)
                  .borderRadius(16)
                  .onClick(() => { this.selectedCourseId = course.id })
              })
            }
            .padding({ left: 16, right: 16 })
          }
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
          .height(42)
          .margin({ bottom: 10 })
        }

        // 笔记列表
        if (this.getTotalNoteCount() === 0) {
          Column() {
            Text('▣')
              .fontSize(48)
              .fontColor('#C7D2FE')
              .margin({ top: 60, bottom: 16 })
            Text('还没有笔记')
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_TEXT_PRIMARY)
            Text('记录你的学习心得和思考\n支持 Markdown 格式')
              .fontSize(13)
              .fontColor(COLOR_TEXT_TERTIARY)
              .textAlign(TextAlign.Center)
              .lineHeight(20)
              .margin({ top: 8, bottom: 24 })
            Button() {
              Text('+ 新建笔记')
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor('#FFFFFF')
            }
            .height(44)
            .backgroundColor(COLOR_PRIMARY)
            .borderRadius(22)
            .padding({ left: 24, right: 24 })
            .shadow({ radius: 8, color: COLOR_PRIMARY + '40', offsetX: 0, offsetY: 4 })
            .onClick(() => { this.openEditor() })
          }
          .width('100%')
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Center)
        } else {
          Scroll() {
            Column() {
              ForEach(this.getCourseNotes(), (note: LearningNoteUI) => {
                Column() {
                  Row() {
                    Column() {
                      Text(note.title)
                        .fontSize(15)
                        .fontWeight(FontWeight.Medium)
                        .fontColor(COLOR_TEXT_PRIMARY)
                        .maxLines(1)
                      Text(note.preview)
                        .fontSize(12)
                        .fontColor(COLOR_TEXT_TERTIARY)
                        .maxLines(1)
                        .margin({ top: 4 })
                    }
                    .alignItems(HorizontalAlign.Start)
                    .layoutWeight(1)

                    Text(this.formatNoteDate(note.updatedAt))
                      .fontSize(10)
                      .fontColor(COLOR_TEXT_TERTIARY)
                  }
                  .width('100%')
                }
                .width('100%')
                .padding(16)
                .backgroundColor(ThemeProvider.surface)
                .borderRadius(14)
                .shadow(SHADOW_SM)
                .margin({ bottom: 10 })
                .onClick(() => { this.openEditor(note) })
              })
            }
            .padding({ left: 16, right: 16, top: 4, bottom: 20 })
          }
          .layoutWeight(1)
          .scrollBar(BarState.Off)
        }

        // 新建按钮 (浮动)
        if (this.getTotalNoteCount() > 0) {
          Button() {
            Text('+ 新建笔记')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor('#FFFFFF')
          }
          .height(44)
          .backgroundColor(COLOR_PRIMARY)
          .borderRadius(22)
          .padding({ left: 20, right: 20 })
          .shadow({ radius: 8, color: COLOR_PRIMARY + '40', offsetX: 0, offsetY: 4 })
          .margin({ bottom: 12 })
          .onClick(() => { this.openEditor() })
        }
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ThemeProvider.bg)
  }

  openEditor(note?: LearningNoteUI): void {
    this.editingNote = note ?? null
    this.editTitle = note?.title ?? ''
    this.editContent = note?.content ?? ''
    this.isPreview = false
    this.showEditor = true
  }

  async saveNote(): Promise<void> {
    if (!this.editTitle.trim()) return
    const now = Date.now()

    if (this.editingNote) {
      const notes = await StorageService.loadNotes()
      const idx = notes.findIndex(n => n.id === this.editingNote!.id)
      if (idx >= 0) {
        notes[idx].title = this.editTitle.trim()
        notes[idx].content = this.editContent
        notes[idx].updatedAt = now
        await StorageService.saveNotes(notes)
      }
    } else {
      const NoteModelModule = await import('../model/NoteModel')
      const NoteModel = NoteModelModule.NoteModel
      const note = NoteModel.create(
        this.selectedCourseId || (this.courses.length > 0 ? this.courses[0].id : ''),
        this.editTitle.trim(),
        this.editContent
      )
      await StorageService.addNote(note)
      if (!this.selectedCourseId && this.courses.length > 0) {
        this.selectedCourseId = this.courses[0].id
      }
    }

    this.showEditor = false
    this.editingNote = null
    await this.loadAllNotes()
  }

  formatNoteDate(ts: number): string {
    const d = new Date(ts)
    const now = new Date()
    const diffDays = Math.floor((now.getTime() - ts) / 86400000)
    if (diffDays === 0) {
      return `${String(d.getHours()).padStart(2, '0')}:${String(d.getMinutes()).padStart(2, '0')}`
    }
    if (diffDays === 1) return '昨天'
    if (diffDays < 7) return `${diffDays}天前`
    return `${d.getMonth() + 1}/${d.getDate()}`
  }

  renderMarkdown(text: string): string {
    if (!text) return ''
    // 简单 Markdown 渲染预览文本
    return text
      .replace(/^### (.+)$/gm, '══ $1 ══')
      .replace(/^## (.+)$/gm, '━━ $1 ━━')
      .replace(/^# (.+)$/gm, '━━━ $1 ━━━')
      .replace(/\*\*(.+?)\*\*/g, '《$1》')
      .replace(/`(.+?)`/g, '[$1]')
      .replace(/^\- (.+)$/gm, '  • $1')
      .replace(/^> (.+)$/gm, '  ▎$1')
  }
}

// ═══ 个人中心内容组件 ═══
@Component
struct ProfileContent {
  @StorageProp('mindforge_dark_mode') isDark: boolean = false
  @StorageLink('mindforge_profile_json') profileJson: string = ''
  @State courses: CourseModel[] = []
  @State reports: EvaluationReport[] = []
  @State todayMinutes: number = 0
  @State weekMinutes: number = 0
  @State avgScore: number = 0
  @State userLevel: number = 1
  @State userXP: number = 0
  @State isLoading: boolean = true

  async aboutToAppear(): Promise<void> {
    const ctx = getContext(this)
    await StorageService.init(ctx)
    // 首次加载时同步 AppStorage
    const saved = await StorageService.loadUserProfile()
    if (saved) {
      AppStorage.setOrCreate('mindforge_profile_json', JSON.stringify(saved))
    }
    const TimeTrackerModule = await import('../service/TimeTracker')
    const TimeTracker = TimeTrackerModule.TimeTracker
    await TimeTracker.init(ctx)
    this.courses = await StorageService.loadCourses()
    this.reports = await StorageService.loadReports()
    this.todayMinutes = await TimeTracker.getTodayMinutes()
    this.weekMinutes = await TimeTracker.getWeekMinutes()
    if (this.reports.length > 0) {
      this.avgScore = Math.round(
        this.reports.reduce((s: number, r: EvaluationReport): number => s + r.totalScore, 0)
        / this.reports.length
      )
    }
    this.userXP = this.courses.length * 20 + this.weekMinutes + this.reports.length * 30
    this.userLevel = Math.floor(this.userXP / 100) + 1
    this.isLoading = false
  }

  build() {
    Column() {
      if (this.isLoading) {
        Column() {
          LoadingProgress().width(40).height(40).color(COLOR_PRIMARY).margin({ top: 80 })
          Text('加载中...').fontSize(14).fontColor(COLOR_TEXT_TERTIARY).margin({ top: 12 })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column() {
            // ── 用户身份卡片 ──
            if (this.getUser()) {
              Stack() {
                Row() {
                  // 头像
                  if (this.getUser()!.avatarType === 'custom' && this.getUser()!.avatarPath) {
                    Image(this.getUser()!.avatarPath)
                      .width(56)
                      .height(56)
                      .borderRadius(28)
                      .objectFit(ImageFit.Cover)
                      .margin({ right: 14 })
                  } else {
                    Stack() {
                      Column()
                        .width(56).height(56)
                        .borderRadius(28)
                        .linearGradient({
                          angle: 135,
                          colors: this.resolveProfileAvatarGradient()
                        })

                      Text(this.resolveProfileEmoji())
                        .fontSize(28)
                    }
                    .alignContent(Alignment.Center)
                    .margin({ right: 14 })
                  }

                  Column() {
                    Row() {
                      Text(this.getUser()!.nickname)
                        .fontSize(17)
                        .fontWeight(FontWeight.Bold)
                        .fontColor('#FFFFFF')
                        .maxLines(1)

                      Text(UserModel.getGenderLabel(this.getUser()!.gender))
                        .fontSize(12)
                        .fontColor('#FFFFFF')
                        .opacity(0.8)
                        .margin({ left: 6 })
                    }

                    if (this.getUser()!.bio) {
                      Text(this.getUser()!.bio)
                        .fontSize(12)
                        .fontColor('#FFFFFF')
                        .opacity(0.75)
                        .maxLines(1)
                        .margin({ top: 3 })
                    }

                    Text(`加入于 ${this.formatJoinDate(this.getUser()!.createdAt)}`)
                      .fontSize(11)
                      .fontColor('#FFFFFF')
                      .opacity(0.6)
                      .margin({ top: 3 })
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)

                  Button() {
                    Text('编辑资料')
                      .fontSize(11)
                      .fontWeight(FontWeight.Medium)
                      .fontColor('#6366F1')
                  }
                  .height(32)
                  .backgroundColor('#FFFFFF')
                  .borderRadius(16)
                  .padding({ left: 14, right: 14 })
                  .onClick(() => {
                    router.pushUrl({
                      url: 'pages/EditProfilePage',
                      params: { userJson: this.profileJson }
                    })
                  })
                }
                .width('100%')
                .padding(18)
              }
              .width('100%')
              .borderRadius(RADIUS_2XL)
              .linearGradient({
                angle: 135,
                colors: [['#6366F1', 0], ['#8B5CF6', 1]]
              })
              .shadow({ radius: 16, color: '#6366F140', offsetX: 0, offsetY: 8 })
              .margin({ left: 16, right: 16, top: 16, bottom: 12 })
            }

            // ── 等级卡片 ──
            Column() {
              Row() {
                Column() {
                  Text(this.getLevelEmoji(this.userLevel))
                    .fontSize(36)
                  Text(this.getLevelName(this.userLevel))
                    .fontSize(13)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#FFFFFF')
                    .opacity(0.9)
                    .margin({ top: 4 })
                  Text(`Lv.${this.userLevel}`)
                    .fontSize(28)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#FFFFFF')
                    .margin({ top: 2 })
                  Text(`${this.userXP} / ${this.userLevel * 100} XP`)
                    .fontSize(12)
                    .fontColor('#FFFFFF')
                    .opacity(0.75)
                    .margin({ top: 2 })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Progress({
                  value: this.userXP % 100,
                  total: 100,
                  type: ProgressType.Ring
                })
                  .width(72)
                  .height(72)
                  .color('#FFD700')
                  .backgroundColor('#FFFFFF25')
                  .style({ strokeWidth: 7, scaleCount: 0, scaleWidth: 0 })
              }
              .width('100%')

              // 升级提示
              Row() {
                Text(`距离 ${this.getLevelName(this.userLevel + 1)} 还需 ${100 - (this.userXP % 100)} XP`)
                  .fontSize(11)
                  .fontColor('#FFFFFF')
                  .opacity(0.8)
              }
              .width('100%')
              .margin({ top: 10, bottom: 8 })

              Progress({
                value: this.userXP % 100,
                total: 100,
                type: ProgressType.Linear
              })
                .width('100%')
                .height(8)
                .color('#FFD700')
                .backgroundColor('#FFFFFF25')
                .borderRadius(4)

              // XP 来源明细
              Row() {
                this.XPSourceItem('▣', '课程', this.courses.length * 20)
                this.XPSourceItem('◷', '学习', this.weekMinutes)
                this.XPSourceItem('▤', '报告', this.reports.length * 30)
              }
              .width('100%')
              .justifyContent(FlexAlign.SpaceEvenly)
              .margin({ top: 14 })
            }
            .width('100%')
            .padding(20)
            .borderRadius(RADIUS_2XL)
            .linearGradient({
              angle: 135,
              colors: [['#6366F1', 0], ['#8B5CF6', 1]]
            })
            .shadow({ radius: 16, color: '#6366F140', offsetX: 0, offsetY: 8 })
            .margin({ left: 16, right: 16, top: 16, bottom: 12 })

            // ── 学习概览 ──
            Column() {
              Text('学习概览')
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT_PRIMARY)
                .margin({ bottom: 14 })

              Grid() {
                GridItem() { this.OverviewCard('▣', `${this.courses.length}`, '课程总数', '#6366F1', '#EEF2FF') }
                GridItem() { this.OverviewCard('▤', `${this.reports.length}`, '评价报告', '#F97316', '#FFF7ED') }
                GridItem() { this.OverviewCard('◷', `${this.todayMinutes}`, '今日(分)', '#10B981', '#ECFDF5') }
                GridItem() { this.OverviewCard('◆', `${this.weekMinutes}`, '本周(分)', '#8B5CF6', '#F5F3FF') }
              }
              .columnsTemplate('1fr 1fr')
              .rowsGap(10)
              .columnsGap(10)
              .width('100%')

              if (this.reports.length > 0) {
                Divider().height(1).color(ThemeProvider.isDark ? '#334155' : '#F1F5F9').margin({ top: 14, bottom: 14 })
                Row() {
                  Text('综合平均分')
                    .fontSize(13)
                    .fontColor(COLOR_TEXT_SECONDARY)
                  Blank()
                  Text(this.getScoreEmoji(this.avgScore))
                    .fontSize(14)
                    .margin({ right: 4 })
                  Text(`${this.avgScore} 分`)
                    .fontSize(20)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(this.avgScore >= 80 ? '#10B981' : this.avgScore >= 60 ? '#F59E0B' : '#EF4444')
                }
                .width('100%')
              }
            }
            .width('100%')
            .padding(18)
            .backgroundColor(ThemeProvider.surface)
            .borderRadius(RADIUS_2XL)
            .shadow(SHADOW_MD)
            .margin({ left: 16, right: 16, bottom: 12 })

            // ── 最近课程 ──
            if (this.courses.length > 0) {
              Column() {
                Row() {
                  Text('最近课程')
                    .fontSize(15)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(COLOR_TEXT_PRIMARY)
                  Blank()
                  Text(`${this.courses.length} 门`)
                    .fontSize(12)
                    .fontColor(COLOR_TEXT_TERTIARY)
                }
                .width('100%')
                .margin({ bottom: 12 })

                ForEach(this.courses.slice(0, 5), (course: CourseModel) => {
                  Row() {
                    // 课程图标
                    Column()
                      .width(42).height(42)
                      .borderRadius(12)
                      .linearGradient({
                        angle: 135,
                        colors: this.getProgressGradient(course.progress)
                      })
                      .alignItems(HorizontalAlign.Center)
                      .justifyContent(FlexAlign.Center)
                      .margin({ right: 12 })

                    Text(course.title)
                      .fontSize(14)
                      .fontWeight(FontWeight.Medium)
                      .fontColor(COLOR_TEXT_PRIMARY)
                      .maxLines(1)

                    Column() {
                      Text(course.progress >= 100 ? '✓ 完成' : course.progress >= 50 ? '↻ 进行中' : '◆ 开始')
                        .fontSize(10)
                        .fontColor(course.progress >= 100 ? '#10B981' : course.progress >= 50 ? COLOR_PRIMARY : '#D1D5DB')

                      // 进度条
                      Row() {
                        Progress({
                          value: course.progress,
                          total: 100,
                          type: ProgressType.Linear
                        })
                          .width(60)
                          .height(4)
                          .color(this.getProgressColor(course.progress))
                          .backgroundColor(ThemeProvider.isDark ? '#334155' : '#F1F5F9')
                          .borderRadius(2)

                        Text(`${course.progress}%`)
                          .fontSize(10)
                          .fontColor(COLOR_TEXT_TERTIARY)
                          .margin({ left: 6 })
                      }
                      .margin({ top: 4 })
                    }
                    .alignItems(HorizontalAlign.End)
                    .layoutWeight(1)

                    Text(this.formatLastStudy(course.lastAccessedAt))
                      .fontSize(10)
                      .fontColor(COLOR_TEXT_TERTIARY)
                      .margin({ left: 8 })
                  }
                  .width('100%')
                  .padding({ top: 12, bottom: 12 })
                  .border({ width: { bottom: 0.5 }, color: ThemeProvider.isDark ? '#334155' : '#F1F5F9' })
                  .onClick(() => {
                    router.pushUrl({
                      url: 'pages/LearningSpace',
                      params: { courseId: course.id }
                    })
                  })
                })
              }
              .width('100%')
              .padding(18)
              .backgroundColor(COLOR_SURFACE)
              .borderRadius(RADIUS_2XL)
              .shadow(SHADOW_MD)
              .margin({ left: 16, right: 16, bottom: 12 })
            }

            // ── 设置入口 ──
            Row() {
              Text('☼')
                .fontSize(20)
                .fontColor(COLOR_PRIMARY)
                .margin({ right: 12 })
              Column() {
                Text('设置')
                  .fontSize(15)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(COLOR_TEXT_PRIMARY)
                Text('AI配置 · 外观 · 关于')
                  .fontSize(12)
                  .fontColor(COLOR_TEXT_TERTIARY)
                  .margin({ top: 2 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              Text('›')
                .fontSize(22)
                .fontColor(COLOR_TEXT_TERTIARY)
            }
            .width('100%')
            .padding(18)
            .backgroundColor(COLOR_SURFACE)
            .borderRadius(RADIUS_2XL)
            .shadow(SHADOW_MD)
            .margin({ left: 16, right: 16, bottom: 20 })
            .onClick(() => {
              router.pushUrl({ url: 'pages/SettingsPage' })
            })

            // ── 成就 ──
            Column() {
              Row() {
                Text('学习成就')
                  .fontSize(15)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(COLOR_TEXT_PRIMARY)
                Blank()
                // 成就统计
                Column()
                  .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                  .backgroundColor(ThemeProvider.brandLight)
                  .borderRadius(10)
                Text(`${this.getUnlockedCount()}/${this.getTotalAchievementCount()} 已解锁`)
                  .fontSize(11)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(ThemeProvider.brand)
              }
              .width('100%')
              .margin({ bottom: 14 })

              // 分类成就
              this.AchievementCategory('基础成就', '◆', [
                { icon: '●', name: '初学者', unlocked: this.courses.length >= 1, hint: '创建 1 门课程' },
                { icon: '▣', name: '探索者', unlocked: this.courses.length >= 3, hint: '创建 3 门课程' },
                { icon: '★', name: '学者', unlocked: this.courses.length >= 5, hint: '创建 5 门课程' }
              ])
              this.AchievementCategory('进阶成就', '◇', [
                { icon: '⬡', name: '思考者', unlocked: this.reports.length >= 1, hint: '完成 1 次测评' },
                { icon: '◷', name: '专注者', unlocked: this.todayMinutes >= 30, hint: '今日学习 30 分钟' },
                { icon: '◎', name: '创新者', unlocked: this.avgScore >= 80, hint: '均分达到 80' }
              ])
              this.AchievementCategory('专家成就', '◆', [
                { icon: '◆', name: '大师', unlocked: this.avgScore >= 90, hint: '均分达到 90' },
                { icon: '▤', name: '数据达人', unlocked: this.reports.length >= 5, hint: '完成 5 次测评' },
                { icon: '◆', name: '马拉松', unlocked: this.weekMinutes >= 300, hint: '本周学习 300 分钟' }
              ])
            }
            .width('100%')
            .padding(18)
            .backgroundColor(COLOR_SURFACE)
            .borderRadius(RADIUS_2XL)
            .shadow(SHADOW_MD)
            .margin({ left: 16, right: 16, bottom: 30 })
          }
          .padding({ top: 4 })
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
  OverviewCard(icon: string, value: string, label: string, color: string, bgColor: string) {
    Row() {
      Stack() {
        Column()
          .width(38).height(38)
          .borderRadius(10)
          .backgroundColor(bgColor)

        Text(icon)
          .fontSize(17)
          .fontColor(color)
      }
      .alignContent(Alignment.Center)
      .margin({ right: 10 })

      Column() {
        Text(value)
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(color)
          .fontFamily('monospace')
        Text(label)
          .fontSize(10)
          .fontColor(COLOR_TEXT_TERTIARY)
          .margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding({ top: 10, bottom: 10, left: 10, right: 6 })
    .backgroundColor(ThemeProvider.isDark ? '#1A2332' : '#FBFBFD')
    .borderRadius(14)
    .border({ width: 0.5, color: ThemeProvider.isDark ? '#334155' : '#F1F5F9' })
  }

  @Builder
  AchievementCategory(title: string, icon: string, achievements: AchievementItem[]) {
    Column() {
      Row() {
        Text(icon)
          .fontSize(13)
          .fontColor(COLOR_PRIMARY)
          .margin({ right: 6 })
        Text(title)
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(COLOR_TEXT_SECONDARY)
        Blank()
        // 分类解锁进度
        Text(this.getCategoryProgress(achievements))
          .fontSize(10)
          .fontColor(COLOR_TEXT_TERTIARY)
      }
      .width('100%')
      .margin({ bottom: 8 })

      Row() {
        ForEach(achievements, (item: AchievementItem) => {
          Column() {
            Stack() {
              Column()
                .width(48).height(48)
                .borderRadius(14)
                .backgroundColor(item.unlocked
                  ? (ThemeProvider.isDark ? '#1E293B' : '#F9FAFB')
                  : (ThemeProvider.isDark ? '#0F172A' : '#F3F4F6'))
                .border({
                  width: item.unlocked ? 1.5 : 0.5,
                  color: item.unlocked ? '#10B98140' : (ThemeProvider.isDark ? '#334155' : '#E5E7EB')
                })
                .shadow(item.unlocked
                  ? { radius: 8, color: '#10B98120', offsetX: 0, offsetY: 2 }
                  : { radius: 0, color: 'transparent', offsetX: 0, offsetY: 0 })

              Text(item.icon)
                .fontSize(20)
                .fontColor(item.unlocked ? COLOR_PRIMARY : '#D1D5DB')
                .opacity(item.unlocked ? 1 : 0.5)
            }
            .alignContent(Alignment.Center)

            Text(item.name)
              .fontSize(9)
              .fontWeight(item.unlocked ? FontWeight.Medium : FontWeight.Normal)
              .fontColor(item.unlocked ? COLOR_TEXT_PRIMARY : '#D1D5DB')
              .margin({ top: 4 })
            Text(item.hint)
              .fontSize(8)
              .fontColor(item.unlocked ? '#10B981' : '#D1D5DB')
              .maxLines(1)
              .margin({ top: 2 })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Center)
        })
      }
      .width('100%')
    }
    .width('100%')
    .margin({ bottom: 12 })
  }

  @Builder
  XPSourceItem(icon: string, label: string, xp: number) {
    Column() {
      Text(icon)
        .fontSize(14)
        .fontColor('#FFD700')
      Text(`+${xp}`)
        .fontSize(13)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FFFFFF')
        .fontFamily('monospace')
        .margin({ top: 2 })
      Text(label)
        .fontSize(9)
        .fontColor('#FFFFFF')
        .opacity(0.6)
        .margin({ top: 1 })
    }
    .alignItems(HorizontalAlign.Center)
  }

  private getUser(): UserProfile | null {
    if (!this.profileJson) return null
    try {
      return JSON.parse(this.profileJson) as UserProfile
    } catch (_) {
      return null
    }
  }

  private resolveProfileEmoji(): string {
    const u = this.getUser()
    if (!u) return '🔮'
    const preset = UserModel.getAvatarPreset(u.avatar)
    return preset ? preset.emoji : '🔮'
  }

  private resolveProfileAvatarGradient(): [string, number][] {
    const u = this.getUser()
    if (!u) return [['#6366F1', 0], ['#EC4899', 1]]
    const preset = UserModel.getAvatarPreset(u.avatar)
    if (preset) {
      return [[preset.colors[0], 0], [preset.colors[1], 1]]
    }
    return [['#6366F1', 0], ['#EC4899', 1]]
  }

  private formatJoinDate(ts: number): string {
    const d = new Date(ts)
    return `${d.getFullYear()}/${d.getMonth() + 1}/${d.getDate()}`
  }

  private getLevelName(level: number): string {
    if (level >= 21) return '大师'
    if (level >= 16) return '思考者'
    if (level >= 11) return '学者'
    if (level >= 6) return '探索者'
    return '初学者'
  }

  private getLevelEmoji(level: number): string {
    if (level >= 21) return ICON_CROWN
    if (level >= 16) return ICON_BULB
    if (level >= 11) return ICON_BOOK
    if (level >= 6) return ICON_CHART
    return ICON_Q1
  }

  private getScoreEmoji(score: number): string {
    if (score >= 90) return ICON_TROPHY
    if (score >= 80) return ICON_STAR
    if (score >= 60) return ICON_SPARKLE
    return ICON_Q2
  }

  private getProgressColor(progress: number): string {
    if (progress >= 100) return '#10B981'
    if (progress >= 60) return '#6366F1'
    if (progress >= 30) return '#F59E0B'
    return '#F97316'
  }

  private getProgressGradient(progress: number): [string, number][] {
    const colors = progress >= 100 ? ['#10B981', '#34D399'] :
      progress >= 60 ? ['#6366F1', '#8B5CF6'] :
      progress >= 30 ? ['#F59E0B', '#FBBF24'] : ['#F97316', '#FB923C']
    return [[colors[0], 0], [colors[1], 1]]
  }

  private formatLastStudy(ts: number): string {
    if (!ts) return '未开始'
    const diff = Date.now() - ts
    const mins = Math.floor(diff / 60000)
    if (mins < 1) return '刚刚'
    if (mins < 60) return `${mins}分钟前`
    const hours = Math.floor(mins / 60)
    if (hours < 24) return `${hours}小时前`
    const days = Math.floor(hours / 24)
    if (days < 7) return `${days}天前`
    return `${Math.floor(days / 7)}周前`
  }

  private getUnlockedCount(): number {
    let count = 0
    if (this.courses.length >= 1) count++
    if (this.courses.length >= 3) count++
    if (this.courses.length >= 5) count++
    if (this.reports.length >= 1) count++
    if (this.todayMinutes >= 30) count++
    if (this.avgScore >= 80) count++
    if (this.avgScore >= 90) count++
    if (this.reports.length >= 5) count++
    if (this.weekMinutes >= 300) count++
    return count
  }

  private getTotalAchievementCount(): number {
    return 9
  }

  private getCategoryProgress(items: AchievementItem[]): string {
    const unlocked = items.filter(i => i.unlocked).length
    return `${unlocked}/${items.length}`
  }
}

// ═══ UI 辅助接口 ═══
interface AchievementItem {
  icon: string
  name: string
  unlocked: boolean
  hint: string
}

interface ConversationMessageUI {
  role: 'user' | 'assistant'
  content: string
  timestamp: number
}

interface LearningNoteUI {
  id: string
  courseId: string
  title: string
  content: string
  preview: string
  createdAt: number
  updatedAt: number
}
