import { router } from '@kit.ArkUI'
import picker from '@ohos.file.picker'
import {
  CourseModel, MaterialItem
} from '../model/CourseModel'
import {
  Q1MentalModel, Q2DisputeAnalysis, QuizQuestion
} from '../model/ThreeQModel'
import { ChatSession } from '../model/ChatRecord'
import { StorageService } from '../service/StorageService'
import { AIService } from '../service/AIService'
import { DocumentParser } from '../service/DocumentParser'
import { KnowledgeGraph } from '../components/KnowledgeGraph'
import { DisputePanel } from '../components/DisputePanel'
import { SkeletonLoader } from '../components/SkeletonLoader'
import { FocusTimer } from '../components/FocusTimer'
import { FocusCompleteDialog } from '../components/FocusCompleteDialog'
import { FocusTimerService } from '../service/FocusTimerService'
import { FloatingTimer } from '../components/FloatingTimer'
import { IconButton } from '../components/IconButton'
import { GradientButton } from '../components/GradientButton'
import { EmptyState } from '../components/EmptyState'
import { HapticService } from '../service/HapticService'
import { SRScheduler } from '../service/SRScheduler'
import { OnboardingTip } from '../components/OnboardingTip'
import { SRCard } from '../model/SRSchedule'
import {
  COLOR_PRIMARY, COLOR_Q1, COLOR_Q2, COLOR_Q3, COLOR_Q1_LIGHT, COLOR_Q2_LIGHT, COLOR_Q3_LIGHT,
  COLOR_Q1_SOFT, COLOR_Q2_SOFT, COLOR_Q3_SOFT,
  COLOR_BG, COLOR_BG_ALT, COLOR_SURFACE, COLOR_TEXT_PRIMARY, COLOR_TEXT_SECONDARY,
  COLOR_TEXT_TERTIARY, COLOR_BORDER, SHADOW_MD, SHADOW_LG, SHADOW_SM,
  SHADOW_GLOW_Q1, SHADOW_GLOW_Q2, SHADOW_GLOW_Q3,
  SHADOW_CARD_PREMIUM, SHADOW_BTN_GLOW,
  Q_LABELS, Q_NUMBERS, Q_ICONS,
  RADIUS_XL, RADIUS_2XL, RADIUS_LG, RADIUS_3XL, RADIUS_MD,
  SPACE_3, SPACE_4, GLASS_BACKGROUND, BACKDROP_BLUR_MD,
  GLASS_BG_STRONG, GLASS_BG_STRONG_DARK, GLASS_BORDER_STRONG,
  ICON_SIZE_MD, ICON_SIZE_LG, ICON_SIZE_XL,
  FONT_SIZE_XS, FONT_SIZE_SM, FONT_SIZE_BASE, FONT_SIZE_MD, FONT_SIZE_LG,
  COLOR_FOCUS, OVERLAY_COLOR,
  ONBOARDING_KEY_Q1, ONBOARDING_KEY_Q2, ONBOARDING_KEY_Q3,
  GRADIENT_DECOR_Q1, GRADIENT_DECOR_Q2, GRADIENT_DECOR_Q3,
  GRADIENT_DECOR_DARK_Q1, GRADIENT_DECOR_DARK_Q2, GRADIENT_DECOR_DARK_Q3,
  DECOR_ORB_SIZE_LG, DECOR_ORB_SIZE_MD
} from '../common/constants'
import { ThemeProvider } from '../common/ThemeProvider'
import {
  ICON_BACK, ICON_REPORT, ICON_AI, ICON_CHAT, ICON_TARGET,
  ICON_QUIZ, ICON_WARNING, ICON_MATERIALS, ICON_UPLOAD,
  ICON_DOCUMENT, ICON_BOOK, ICON_CHECK, ICON_STAR, ICON_CLOCK
} from '../common/Icons'
import { APPKV_FOCUS_COMPLETED } from '../common/constants'

@Entry
@Component
struct LearningSpace {
  @State course: CourseModel = new CourseModel('')
  @State currentTab: number = 0
  @State q1Data: Q1MentalModel | null = null
  @State q2Data: Q2DisputeAnalysis | null = null
  @State q3Questions: QuizQuestion[] = []
  @State isLoading: boolean = false
  @State loadingHint: string = ''
  @State showReasoningQ1: boolean = false
  @State showReasoningQ2: boolean = false
  @State showTimer: boolean = false
  @State showQ1Tip: boolean = false
  @State showQ2Tip: boolean = false
  @State showQ3Tip: boolean = false
  @State flashcardGenerated: boolean = false
  @State flashcardCount: number = 0
  @State tabOpacity: number = 1
  @State tabTranslateX: number = 0
  @State stepPulse: number = 0
  @State orbDriftX: number = 0
  @State orbDriftY: number = 0
  @StorageProp(APPKV_FOCUS_COMPLETED) focusCompleted: number = 0
  private courseId: string = ''
  private stepPulseTimer: number = 0
  private orbDriftTimer: number = 0
  private completionDialogController: CustomDialogController | null = null
  private completionCheckTimerId: number = 0
  private hintTimerId: number = 0
  private readonly loadingHints: string[] = [
    '正在提取核心概念...',
    '构建知识关联网络...',
    '分析概念层级关系...',
    '生成视觉知识图谱...',
    '整理学习路径建议...'
  ]

  async aboutToAppear(): Promise<void> {
    const params = router.getParams() as Record<string, Object>
    this.courseId = params?.['courseId'] as string ?? ''
    const ctx = getContext(this)
    await StorageService.init(ctx)
    const course = await StorageService.getCourseById(this.courseId)
    if (course) {
      this.course = course
      this.currentTab = course.currentQ
      if (this.currentTab === 0) await this.generateQ1()
      else if (this.currentTab === 1) await this.generateQ2()
      else if (this.currentTab === 2) await this.generateQ3()
    }
    this.startCompletionCheck()
    this.startStepPulse()
    this.startOrbDrift()
  }

  aboutToDisappear(): void {
    this.stopCompletionCheck()
    if (this.stepPulseTimer) {
      clearInterval(this.stepPulseTimer)
      this.stepPulseTimer = 0
    }
    if (this.orbDriftTimer) {
      clearInterval(this.orbDriftTimer)
      this.orbDriftTimer = 0
    }
  }

  build() {
    Stack() {
      Column() {
      // ── 装饰性背景渐变 ──
      Stack() {
        Column()
          .width('100%')
          .height(200)
          .linearGradient({
            direction: GradientDirection.Bottom,
            colors: [[this.getTabColor(this.currentTab), 0], [ThemeProvider.bg, 1]]
          })
          .opacity(ThemeProvider.isDark ? 0.2 : 0.1)
        // 装饰光晕球
        Column()
          .width(DECOR_ORB_SIZE_LG)
          .height(DECOR_ORB_SIZE_LG)
          .borderRadius(DECOR_ORB_SIZE_LG / 2)
          .linearGradient({ angle: 135, colors: this.getDecorGradient() })
          .opacity(0.08 + Math.sin(this.stepPulse) * 0.02)
          .blur(35)
          .position({ x: 60 + this.orbDriftX, y: 5 + this.orbDriftY })
      }
      .width('100%')
      .position({ x: 0, y: 0 })
      .zIndex(-1)

      // ── 顶部导航栏（玻璃态） ──
      Row() {
        IconButton({
          icon: 'back',
          variant: 'outline',
          btnSize: 'md',
          iconSize: 22,
          onTap: () => router.back({ url: '' })
        })

        Column() {
          Text(this.course.title)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(ThemeProvider.textPrimary)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(`${this.course.keywords.join(' · ')}`)
            .fontSize(12)
            .fontColor(ThemeProvider.textTertiary)
            .maxLines(1)
            .margin({ top: 2 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        .margin({ left: 12 })

        IconButton({
          icon: 'report',
          variant: 'outline',
          btnSize: 'md',
          iconSize: 18,
          onTap: () => router.pushUrl({
            url: 'pages/ReportPage',
            params: { courseId: this.courseId }
          })
        })

        IconButton({
          icon: 'star',
          variant: 'outline',
          btnSize: 'md',
          iconSize: 18,
          onTap: () => router.pushUrl({
            url: 'pages/ReviewPage',
            params: { courseId: this.courseId }
          })
        })
        .margin({ left: 8 })

        IconButton({
          icon: 'clock',
          variant: 'filled',
          btnSize: 'md',
          iconSize: 18,
          onTap: () => { this.showTimer = true }
        })
        .margin({ left: 8 })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 8 })

      // ── 步骤指示器 ──
      Row({ space: 8 }) {
        ForEach([0, 1, 2], (i: number) => {
          Row() {
            // 步骤圆点
            Stack() {
              Column()
                .width(36)
                .height(36)
                .borderRadius(18)
                .backgroundColor(
                  i < this.course.currentQ ? '#10B981' :
                  i === this.course.currentQ ? this.getTabColor(i) : '#F1F5F9'
                )
                .shadow(i === this.course.currentQ ?
                  (i === 0 ? SHADOW_GLOW_Q1 : i === 1 ? SHADOW_GLOW_Q2 : SHADOW_GLOW_Q3) :
                  SHADOW_SM)
                .scale({ x: i === this.currentTab ? 1 + Math.sin(this.stepPulse) * 0.05 : 1,
                         y: i === this.currentTab ? 1 + Math.sin(this.stepPulse) * 0.05 : 1 })
              Text(i < this.course.currentQ ? '✓' : `${i + 1}`)
                .fontSize(14)
                .fontWeight(FontWeight.Bold)
                .fontColor(
                  i < this.course.currentQ ? '#FFFFFF' :
                  i === this.course.currentQ ? '#FFFFFF' : '#94A3B8'
                )
            }
            .margin({ right: 8 })

            Column() {
              Text(Q_ICONS[i])
                .fontSize(14)
                .fontColor(this.currentTab === i ? this.getTabColor(i) : '#94A3B8')
              Text(Q_LABELS[i])
                .fontSize(11)
                .fontWeight(i === this.currentTab ? FontWeight.Bold : FontWeight.Medium)
                .fontColor(i === this.currentTab ? this.getTabColor(i) : COLOR_TEXT_SECONDARY)
                .maxLines(1)
                .margin({ top: 2 })
            }
            .alignItems(HorizontalAlign.Start)
          }
          .layoutWeight(1)
          .padding({ top: 10, bottom: 10, left: 10, right: 6 })
          .backgroundColor(i === this.currentTab ? this.getTabLightColor(i) : COLOR_SURFACE)
          .borderRadius(RADIUS_LG)
          .border({
            width: i === this.currentTab ? 1.5 : 1,
            color: i === this.currentTab ? this.getTabColor(i) + '40' : '#F1F5F9'
          })
          .onClick(() => {
            // Tab 过渡动画
            animateTo({ duration: 150, curve: Curve.EaseOut }, () => {
              this.tabOpacity = 0
              this.tabTranslateX = i > this.currentTab ? 20 : -20
            })
            setTimeout(() => {
              this.currentTab = i
              this.course.currentQ = i
              StorageService.updateCourse(this.course)
              this.loadQData(i)
              animateTo({ duration: 200, curve: Curve.EaseOut }, () => {
                this.tabOpacity = 1
                this.tabTranslateX = 0
              })
            }, 160)
            HapticService.light()
          })
        })
      }
      .width('100%')
      .padding({ left: 12, right: 12, top: 10, bottom: 10 })
      .backgroundColor(COLOR_SURFACE)
      .borderRadius(RADIUS_2XL)
      .shadow(SHADOW_SM)
      .margin({ left: 16, right: 16, top: 4 })

      // ── 内容区 ──
      Scroll() {
        Column() {
          if (this.isLoading) {
            Column() {
              if (this.currentTab === 0) {
                SkeletonLoader({ type: 'graph', count: 1 })
              } else if (this.currentTab === 1) {
                SkeletonLoader({ type: 'detail', count: 2 })
              } else {
                SkeletonLoader({ type: 'card', count: 3 })
              }

              LoadingProgress()
                .width(32).height(32)
                .color(this.getTabColor(this.currentTab))
                .margin({ top: 24 })

              Text(this.loadingHint || 'AI 正在分析中...')
                .fontSize(14)
                .fontColor(COLOR_TEXT_SECONDARY)
                .margin({ top: 12 })

              Text('这可能需要 10-20 秒')
                .fontSize(11)
                .fontColor(COLOR_TEXT_TERTIARY)
                .margin({ top: 6 })
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 40 })
            .alignItems(HorizontalAlign.Center)
          } else {
            if (this.currentTab === 0) this.buildQ1()
            else if (this.currentTab === 1) this.buildQ2()
            else this.buildQ3()
          }
        }
        .opacity(this.tabOpacity)
        .translate({ x: this.tabTranslateX })
        .animation({ duration: 200, curve: Curve.EaseOut })
        .padding({ top: 16, bottom: 40 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
      .width('100%')
      .height('100%')
      .backgroundColor(COLOR_BG)

      // FocusTimer 覆盖层
      if (this.showTimer) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(ThemeProvider.overlayColor)
          .onClick(() => { this.showTimer = false })

        Column() {
          FocusTimer({
            courseTitle: this.course.title
          })
        }
        .width('92%')
        .padding(8)
        .backgroundColor(ThemeProvider.surface)
        .borderRadius(RADIUS_2XL)
        .shadow(SHADOW_LG)
        .position({ x: '4%', y: '18%' })
      }

      // Floating timer widget (shown when timer active but not in modal)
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

  // ═══ 第一问 ═══
  @Builder
  buildQ1() {
    Column() {
      if (this.showQ1Tip) {
        OnboardingTip({
          message: 'AI 将分析学习资料，自动构建知识网络。上传资料或直接生成开始吧。',
          autoDismissMs: 5000,
          onDismiss: () => { this.dismissQTip(0) }
        })
        .margin({ left: 16, right: 16, bottom: 10 })
      }

      if (this.q1Data) {
        // 闪卡生成提示
        if (this.flashcardGenerated && this.flashcardCount > 0) {
          Row() {
            Text('✦').fontSize(14).fontColor('#10B981').margin({ right: 6 })
            Text(`已自动生成 ${this.flashcardCount} 张闪卡`)
              .fontSize(12)
              .fontColor('#10B981')
              .fontWeight(FontWeight.Medium)
            Blank()
            Text('去复习 →')
              .fontSize(12)
              .fontColor(COLOR_PRIMARY)
              .onClick(() => {
                router.pushUrl({
                  url: 'pages/ReviewPage',
                  params: { courseId: this.courseId }
                })
              })
          }
          .width('100%')
          .padding({ left: 14, right: 14, top: 8, bottom: 8 })
          .backgroundColor(ThemeProvider.isDark ? '#022C22' : '#ECFDF5')
          .borderRadius(RADIUS_MD)
          .margin({ left: 16, right: 16, bottom: 8 })
        }

        KnowledgeGraph({ nodes: this.q1Data.graphNodes, edges: this.q1Data.graphEdges, materials: this.course.materials })

        // AI 智能总结
        Column() {
          Row() {
            Text(ICON_AI)
              .fontSize(ICON_SIZE_LG)
              .fontColor(COLOR_Q1)
              .margin({ right: 8 })
            Column() {
              Text('AI 心智模型分析')
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_Q1)
              Text('构建知识框架')
                .fontSize(11)
                .fontColor(COLOR_TEXT_TERTIARY)
            }
            .alignItems(HorizontalAlign.Start)
          }
          .margin({ bottom: 10 })
          Text(this.q1Data.summary)
            .fontSize(14)
            .fontColor(COLOR_TEXT_SECONDARY)
            .lineHeight(22)

          if (this.q1Data.reasoning) {
            Row() {
              Text(`${ICON_AI} AI 思考过程`)
                .fontSize(11)
                .fontColor(COLOR_Q1)
                .fontWeight(FontWeight.Medium)
              Text(this.showReasoningQ1 ? ' ▲' : ' ▼')
                .fontSize(10)
                .fontColor(COLOR_Q1)
            }
            .margin({ top: 14 })
            .padding({ top: 10, bottom: 4 })
            .width('100%')
            .border({ width: { top: 0.5 }, color: '#E2E8F0' })
            .onClick(() => { this.showReasoningQ1 = !this.showReasoningQ1 })

            if (this.showReasoningQ1) {
              Text(this.q1Data.reasoning!)
                .fontSize(12)
                .fontColor('#6B7280')
                .lineHeight(18)
                .padding({ top: 8, bottom: 4 })
                .fontFamily('monospace')
            }
          }
        }
        .width('100%')
        .padding(18)
        .backgroundColor(ThemeProvider.surface)
        .borderRadius(RADIUS_XL)
        .shadow(SHADOW_MD)
        .margin({ left: 16, right: 16, bottom: 14 })

        this.buildMaterials()

        // CTA按钮
        GradientButton({
          label: '进入第二问',
          theme: 'q2',
          btnSize: 'lg',
          onTap: () => {
            this.course.currentQ = 1
            this.course.progress = 40
            StorageService.updateCourse(this.course)
            this.currentTab = 1
            this.loadQData(1)
          }
        })
        .margin({ top: 10, bottom: 16 })
      } else {
        this.buildEmptyState(0)
      }
    }
  }

  // ═══ 第二问 ═══
  @Builder
  buildQ2() {
    Column() {
      if (this.showQ2Tip) {
        OnboardingTip({
          message: '不同学者可能有不同观点。AI 帮你梳理正反两方证据，培养批判性思维。',
          autoDismissMs: 5000,
          onDismiss: () => { this.dismissQTip(1) }
        })
        .margin({ left: 16, right: 16, bottom: 10 })
      }

      if (this.q2Data) {
        // 讨论区入口
        Row() {
          Text(ICON_CHAT)
            .fontSize(ICON_SIZE_MD)
            .fontColor(COLOR_Q2)
            .margin({ right: 8 })
          Column() {
            Text('协作讨论区')
              .fontSize(14)
              .fontColor(COLOR_Q2)
              .fontWeight(FontWeight.Bold)
            Text('参与多元观点的讨论')
              .fontSize(11)
              .fontColor(COLOR_TEXT_TERTIARY)
          }
          .alignItems(HorizontalAlign.Start)
          Blank()
          Text('›')
            .fontSize(20)
            .fontColor(COLOR_TEXT_TERTIARY)
            .margin({ left: 8 })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 14, bottom: 14 })
        .backgroundColor(ThemeProvider.surface)
        .borderRadius(RADIUS_XL)
        .shadow(SHADOW_SM)
        .margin({ left: 16, right: 16, bottom: 12 })
        .onClick(() => {
          router.pushUrl({
            url: 'pages/DiscussionPage',
            params: {
              courseId: this.courseId,
              disputeId: this.q2Data!.knowledgePointId
            }
          })
        })

        DisputePanel({ disputePoints: this.q2Data.disputePoints })

        Column() {
          Row() {
            Text(ICON_TARGET).fontSize(ICON_SIZE_LG).fontColor(COLOR_Q2).margin({ right: 8 })
            Column() {
              Text('AI 综合分析')
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_Q2)
              Text('批判性思维培养')
                .fontSize(11)
                .fontColor(COLOR_TEXT_TERTIARY)
            }
            .alignItems(HorizontalAlign.Start)
          }
          .margin({ bottom: 10 })
          Text(this.q2Data.summary)
            .fontSize(14)
            .fontColor(COLOR_TEXT_SECONDARY)
            .lineHeight(22)

          if (this.q2Data.reasoning) {
            Row() {
              Text(`${ICON_AI} AI 思考过程`)
                .fontSize(11)
                .fontColor(COLOR_Q2)
                .fontWeight(FontWeight.Medium)
              Text(this.showReasoningQ2 ? ' ▲' : ' ▼')
                .fontSize(10)
                .fontColor(COLOR_Q2)
            }
            .margin({ top: 14 })
            .padding({ top: 10, bottom: 4 })
            .width('100%')
            .border({ width: { top: 0.5 }, color: '#FED7AA' })
            .onClick(() => { this.showReasoningQ2 = !this.showReasoningQ2 })

            if (this.showReasoningQ2) {
              Text(this.q2Data.reasoning!)
                .fontSize(12)
                .fontColor('#6B7280')
                .lineHeight(18)
                .padding({ top: 8, bottom: 4 })
                .fontFamily('monospace')
            }
          }
        }
        .width('100%')
        .padding(18)
        .backgroundColor(COLOR_Q2_LIGHT)
        .borderRadius(RADIUS_XL)
        .margin({ left: 16, right: 16, bottom: 14 })

        this.buildMaterials()

        GradientButton({
          label: '进入第三问',
          theme: 'q3',
          btnSize: 'lg',
          onTap: () => {
            this.course.currentQ = 2
            this.course.progress = 70
            StorageService.updateCourse(this.course)
            this.currentTab = 2
            this.loadQData(2)
          }
        })
        .margin({ top: 10, bottom: 16 })
      } else {
        this.buildEmptyState(1)
      }
    }
  }

  // ═══ 第三问 ═══
  @Builder
  buildQ3() {
    Column() {
      if (this.showQ3Tip) {
        OnboardingTip({
          message: '6 道题对应布鲁姆 6 个认知层级，从记忆到创造全面检验。请独立作答，禁止粘贴。',
          autoDismissMs: 5000,
          onDismiss: () => { this.dismissQTip(2) }
        })
        .margin({ left: 16, right: 16, bottom: 10 })
      }

      if (this.q3Questions.length > 0) {
        // 测评信息卡
        Column() {
          Row() {
            Text(ICON_QUIZ)
              .fontSize(ICON_SIZE_XL)
              .fontColor(COLOR_Q3)
              .margin({ right: 14 })
            Column() {
              Text('布鲁姆认知层级测评')
                .fontSize(17)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT_PRIMARY)
              Text('6个维度 · 6道题目 · 独立作答')
                .fontSize(12)
                .fontColor(COLOR_TEXT_TERTIARY)
                .margin({ top: 4 })
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
          }
          .width('100%')
          .margin({ bottom: 16 })

          // 认知层级预览
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(['记忆', '理解', '应用', '分析', '评价', '创造'], (level: string, i: number) => {
              Text(level)
                .fontSize(12)
                .fontColor(COLOR_Q3)
                .fontWeight(FontWeight.Medium)
                .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                .backgroundColor(COLOR_Q3_LIGHT)
                .borderRadius(RADIUS_LG)
                .margin({ right: 8, bottom: 8 })
            })
          }
          .width('100%')

          Column() {
            Row() {
              Text(ICON_WARNING)
                .fontSize(16)
                .fontColor('#EF4444')
                .margin({ right: 8 })
              Text('请独立思考作答，禁止粘贴。系统将保留原始回答作为评价依据。')
                .fontSize(12)
                .fontColor('#EF4444')
                .layoutWeight(1)
            }
          }
          .padding(12)
          .backgroundColor(ThemeProvider.dangerLight)
          .borderRadius(RADIUS_LG)
          .margin({ top: 12 })
        }
        .width('100%')
        .padding(20)
        .backgroundColor(ThemeProvider.surface)
        .borderRadius(RADIUS_XL)
        .shadow(SHADOW_MD)
        .margin({ left: 16, right: 16, bottom: 18 })

        GradientButton({
          label: '开始测评',
          theme: 'q3',
          btnSize: 'lg',
          onTap: () => {
          router.pushUrl({
            url: 'pages/QuizPage',
            params: {
              courseId: this.courseId,
              questions: JSON.stringify(this.q3Questions)
            }
          })
          }
        })
      } else {
        this.buildEmptyState(2)
      }
    }
  }

  // ── 空状态引导 ──
  @Builder
  buildEmptyState(qIndex: number) {
    Column() {
      Stack() {
        Column()
          .width(80)
          .height(80)
          .borderRadius(RADIUS_3XL)
          .linearGradient({
            angle: 225,
            colors: [[this.getTabColor(qIndex), 0], [this.getTabColor(qIndex) + 'CC', 1]]
          })
          .shadow(qIndex === 0 ? SHADOW_GLOW_Q1 : qIndex === 1 ? SHADOW_GLOW_Q2 : SHADOW_GLOW_Q3)
        Text(Q_ICONS[qIndex])
          .fontSize(36)
      }
      .margin({ top: 40, bottom: 20 })

      Text(Q_NUMBERS[qIndex])
        .fontSize(13)
        .fontColor(COLOR_TEXT_TERTIARY)
      Text(Q_LABELS[qIndex])
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLOR_TEXT_PRIMARY)
        .margin({ top: 4, bottom: 12 })

      Text(
        qIndex === 0 ? 'AI 将分析学习资料，构建可视化的知识图谱，\n帮你建立学科的底层认知框架。' :
        qIndex === 1 ? 'AI 将对比多源资料，挖掘领域核心争议点，\n培养你的批判性思维与多角度分析能力。' :
        `基于布鲁姆认知层级理论，从记忆到创造\n六个维度全面检验你的学习成果。\n\n${ICON_WARNING} 需独立作答，系统记录原始回答。`
      )
        .fontSize(14)
        .fontColor(COLOR_TEXT_SECONDARY)
        .textAlign(TextAlign.Center)
        .lineHeight(22)
        .padding({ left: 32, right: 32 })

      Button() {
        Text(qIndex === 0 ? '生成知识图谱' : qIndex === 1 ? '开始争议分析' : '生成测评题')
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFFFFF')
      }
      .width(220)
      .height(48)
      .borderRadius(24)
      .linearGradient({
        angle: 135,
        colors: [[this.getTabColor(qIndex), 0], [this.getTabColor(qIndex) + 'DD', 1]]
      })
      .shadow({ radius: 16, color: this.getTabColor(qIndex) + '40', offsetX: 0, offsetY: 8 })
      .margin({ top: 28 })
      .onClick(() => {
        if (qIndex === 0) this.generateQ1()
        else if (qIndex === 1) this.generateQ2()
        else this.generateQ3()
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
  }

  // ── 资料区 ──
  @Builder
  buildMaterials() {
    Column() {
      Row() {
        Text(ICON_MATERIALS)
          .fontSize(ICON_SIZE_LG)
          .fontColor(COLOR_TEXT_PRIMARY)
          .margin({ right: 8 })
        Text('复合知识库')
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_TEXT_PRIMARY)
        Blank()
        Text(`${this.course.materials.length} 份资料`)
          .fontSize(12)
          .fontColor(COLOR_TEXT_TERTIARY)
      }
      .margin({ bottom: 12 })

      // 上传按钮
      Button() {
        Row() {
          Text(ICON_UPLOAD)
            .fontSize(16)
            .fontColor(COLOR_TEXT_PRIMARY)
            .margin({ right: 8 })
          Text('上传资料')
            .fontSize(14)
            .fontColor(COLOR_TEXT_PRIMARY)
            .fontWeight(FontWeight.Medium)
          Text('(PDF / Word / Markdown)')
            .fontSize(12)
            .fontColor(COLOR_TEXT_TERTIARY)
        }
      }
      .width('100%')
      .height(52)
      .backgroundColor(ThemeProvider.surface)
      .borderRadius(RADIUS_XL)
      .border({ width: 1.5, color: ThemeProvider.border, style: BorderStyle.Dashed })
      .borderRadius(RADIUS_LG)
      .margin({ bottom: 14 })
      .onClick(() => { this.handleUpload() })

      if (this.course.materials.length > 0) {
        ForEach(this.course.materials, (mat: MaterialItem) => {
          Row() {
            Stack() {
              Column()
                .width(48)
                .height(48)
                .borderRadius(RADIUS_LG)
                .backgroundColor(mat.source === 'ai_crawl' ? '#EEF2FF' : '#FEF3C7')
              Text(mat.source === 'ai_crawl' ? ICON_AI : ICON_DOCUMENT)
                .fontSize(20)
                .fontColor(mat.source === 'ai_crawl' ? COLOR_Q1 : '#D97706')
            }

            Column() {
              Text(mat.title)
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor(COLOR_TEXT_PRIMARY)
                .maxLines(1)
              Text(mat.source === 'ai_crawl' ? 'AI 智能爬取' : '用户上传')
                .fontSize(11)
                .fontColor(COLOR_TEXT_TERTIARY)
                .margin({ top: 3 })
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            .margin({ left: 12 })

            Text('›')
              .fontSize(20)
              .fontColor(COLOR_TEXT_TERTIARY)
          }
          .width('100%')
          .padding(14)
          .backgroundColor(ThemeProvider.surface)
          .borderRadius(RADIUS_LG)
          .shadow(SHADOW_SM)
          .margin({ bottom: 10 })
        })
      } else {
        Column() {
          Text(ICON_BOOK)
            .fontSize(32)
            .fontColor(COLOR_TEXT_TERTIARY)
            .margin({ bottom: 8 })
          Text('暂无资料，AI 将自动检索权威来源补充')
            .fontSize(13)
            .fontColor(COLOR_TEXT_TERTIARY)
            .textAlign(TextAlign.Center)
        }
        .padding(20)
      }
    }
    .width('100%')
    .padding(18)
    .backgroundColor(ThemeProvider.surface)
    .borderRadius(RADIUS_XL)
    .shadow(SHADOW_MD)
    .margin({ left: 16, right: 16, bottom: 14 })
  }

  // 处理文件上传 — 使用 @ohos.file.picker 选择文件并解析
  private async handleUpload(): Promise<void> {
    try {
      const docSelectOptions: picker.DocumentSelectOptions = { maxSelectNumber: 1 }
      const documentPicker = new picker.DocumentViewPicker()
      const uris: string[] = await documentPicker.select(docSelectOptions)
      if (uris.length === 0) return

      const fileUri: string = uris[0]
      const fileName = fileUri.substring(fileUri.lastIndexOf('/') + 1)
      const material = await DocumentParser.parseDocument(fileUri, fileName)
      this.course.materials.push(material)
      await StorageService.updateCourse(this.course)

      // 如果资料包含关键词，自动更新课程关键词
      const keywords = DocumentParser.extractKeywords(material.content, 5)
      for (const kw of keywords) {
        if (this.course.keywords.indexOf(kw) === -1) {
          this.course.keywords.push(kw)
        }
      }
      await StorageService.updateCourse(this.course)
    } catch (_err) {
      // 文件选择器取消或解析失败 — 使用模拟回退
      const newMaterial: MaterialItem = {
        id: `mat_user_${Date.now()}`,
        title: `[用户上传] ${this.course.title} - 学习笔记`,
        source: 'user_upload',
        url: '',
        content: '用户自主上传的学习资料内容。实际部署时通过文件选择器 + DocumentParser 解析。',
        addedAt: Date.now()
      }
      this.course.materials.push(newMaterial)
      await StorageService.updateCourse(this.course)
    }
  }

  private startCompletionCheck(): void {
    this.completionCheckTimerId = setInterval(() => {
      if (FocusTimerService.consumeCompletion()) {
        this.showFocusCompleteDialog()
      }
    }, 500)
  }

  private startStepPulse(): void {
    this.stepPulseTimer = setInterval(() => {
      this.stepPulse += 0.06
      if (this.stepPulse > Math.PI * 2) this.stepPulse -= Math.PI * 2
    }, 40)
  }

  private startOrbDrift(): void {
    this.orbDriftTimer = setInterval(() => {
      this.orbDriftX = Math.sin(Date.now() / 8000) * 15
      this.orbDriftY = Math.cos(Date.now() / 10000) * 10
    }, 60)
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

  private getTabColor(i: number): string {
    switch (i) {
      case 0: return COLOR_Q1
      case 1: return COLOR_Q2
      case 2: return COLOR_Q3
      default: return COLOR_Q1
    }
  }

  private getTabLightColor(i: number): string {
    switch (i) {
      case 0: return COLOR_Q1_SOFT
      case 1: return COLOR_Q2_SOFT
      case 2: return COLOR_Q3_SOFT
      default: return COLOR_Q1_SOFT
    }
  }

  private getDecorGradient(): [string, number][] {
    if (ThemeProvider.isDark) {
      const g = this.currentTab === 0 ? GRADIENT_DECOR_DARK_Q1 :
        this.currentTab === 1 ? GRADIENT_DECOR_DARK_Q2 : GRADIENT_DECOR_DARK_Q3
      return [[g[0], 0], [g[1], 1]]
    }
    const g = this.currentTab === 0 ? GRADIENT_DECOR_Q1 :
      this.currentTab === 1 ? GRADIENT_DECOR_Q2 : GRADIENT_DECOR_Q3
    return [[g[0], 0], [g[1], 1]]
  }

  private async loadQData(tab: number): Promise<void> {
    if (tab === 0 && !this.q1Data) await this.generateQ1()
    if (tab === 1 && !this.q2Data) await this.generateQ2()
    if (tab === 2 && this.q3Questions.length === 0) await this.generateQ3()
  }

  private async generateQ1(): Promise<void> {
    this.isLoading = true
    this.startLoadingHints()
    const keywords = this.course.keywords
    const topicName = keywords.length > 0 ? keywords[0] : this.course.title
    this.q1Data = await AIService.generateMentalModel(topicName, [])
    this.course.progress = Math.max(this.course.progress, 25)
    await StorageService.updateCourse(this.course)

    // 自动生成闪卡
    if (this.q1Data && this.q1Data.graphNodes.length > 1) {
      try {
        const cards = await AIService.generateFlashcardsFromGraph(
          this.q1Data.graphNodes, topicName, this.courseId
        )
        if (cards.length > 0) {
          await SRScheduler.persistCards(cards)
          this.flashcardGenerated = true
          this.flashcardCount = cards.length
        }
      } catch (_) {
        // 闪卡生成失败不影响主流程
      }
    }

    this.stopLoadingHints()
    this.isLoading = false
    // 首次Q1引导
    await this.checkShowQTip(0)
  }

  private async generateQ2(): Promise<void> {
    this.isLoading = true
    this.startLoadingHints()
    const keywords = this.course.keywords
    const topicName = keywords.length > 0 ? keywords[0] : this.course.title
    this.q2Data = await AIService.generateDisputeAnalysis(topicName)
    this.course.progress = Math.max(this.course.progress, 50)
    await StorageService.updateCourse(this.course)
    this.stopLoadingHints()
    this.isLoading = false
    await this.checkShowQTip(1)
  }

  private async generateQ3(): Promise<void> {
    this.isLoading = true
    this.startLoadingHints()
    const keywords = this.course.keywords
    const topicName = keywords.length > 0 ? keywords[0] : this.course.title
    this.q3Questions = await AIService.generateQuizQuestions(topicName, '')
    await StorageService.updateCourse(this.course)
    this.stopLoadingHints()
    this.isLoading = false
    await this.checkShowQTip(2)
  }

  // 检查是否应显示Q引导
  private async checkShowQTip(qIndex: number): Promise<void> {
    const raw = await StorageService.getPreference('mindforge_onboarding_state', '{}')
    const state = JSON.parse(raw) as Record<string, Object>
    const dismissed = (state['tipDismissed'] as Record<string, boolean>) ?? {}
    const keys = [ONBOARDING_KEY_Q1, ONBOARDING_KEY_Q2, ONBOARDING_KEY_Q3]
    if (!dismissed[keys[qIndex]]) {
      if (qIndex === 0) this.showQ1Tip = true
      else if (qIndex === 1) this.showQ2Tip = true
      else this.showQ3Tip = true
    }
  }

  private startLoadingHints(): void {
    this.loadingHint = this.loadingHints[0]
    let idx = 0
    this.hintTimerId = setInterval(() => {
      idx = (idx + 1) % this.loadingHints.length
      this.loadingHint = this.loadingHints[idx]
    }, 2500)
  }

  private stopLoadingHints(): void {
    if (this.hintTimerId) {
      clearInterval(this.hintTimerId)
      this.hintTimerId = 0
    }
    this.loadingHint = ''
  }

  private async dismissQTip(qIndex: number): Promise<void> {
    const raw = await StorageService.getPreference('mindforge_onboarding_state', '{}')
    const state = JSON.parse(raw) as Record<string, Object>
    const dismissed = (state['tipDismissed'] as Record<string, boolean>) ?? {}
    const keys = [ONBOARDING_KEY_Q1, ONBOARDING_KEY_Q2, ONBOARDING_KEY_Q3]
    dismissed[keys[qIndex]] = true
    state['tipDismissed'] = dismissed
    await StorageService.setPreference('mindforge_onboarding_state', JSON.stringify(state))
    if (qIndex === 0) this.showQ1Tip = false
    else if (qIndex === 1) this.showQ2Tip = false
    else this.showQ3Tip = false
  }
}
