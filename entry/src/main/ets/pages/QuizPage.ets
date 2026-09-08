import { router, curves } from '@kit.ArkUI'
import { QuizQuestion, StudentAnswer, Q3Assessment, AnswerEvaluation } from '../model/ThreeQModel'
import { ChatSession } from '../model/ChatRecord'
import { AbilityDimension } from '../model/CourseModel'
import { EvaluationReport, DimensionScore } from '../model/EvaluationModel'
import { StorageService } from '../service/StorageService'
import { AIService } from '../service/AIService'
import { ReportService } from '../service/ReportService'
import { QuizCard } from '../components/QuizCard'
import { TimeTracker } from '../service/TimeTracker'
import { IconButton } from '../components/IconButton'
import { GradientButton } from '../components/GradientButton'
import { ThemeProvider } from '../common/ThemeProvider'
import {
  COLOR_Q3, COLOR_BG, COLOR_SURFACE, COLOR_TEXT_PRIMARY,
  COLOR_TEXT_SECONDARY, COLOR_TEXT_TERTIARY, COLOR_BORDER, BLOOM_LEVELS,
  SHADOW_MD, SHADOW_SM, ICON_SIZE_2XL, COLOR_SUCCESS,
  SHADOW_GLOW_Q3, SHADOW_BTN_GLOW, RADIUS_2XL,
  GRADIENT_DECOR_Q3, GRADIENT_DECOR_DARK_Q3, DECOR_ORB_SIZE_LG,
  DURATION_NORMAL, DURATION_ENTER, STAGGER_BASE_DELAY
} from '../common/constants'
import { FlashcardModel, Flashcard } from '../model/FlashcardModel'
import { SRCard } from '../model/SRSchedule'
import { SRScheduler } from '../service/SRScheduler'
import { ICON_BACK, ICON_STAR } from '../common/Icons'
import { GamificationService } from '../service/GamificationService'

interface WrongQA {
  question: QuizQuestion
  answer: StudentAnswer
}

@Entry
@Component
struct QuizPage {
  @State questions: QuizQuestion[] = []
  @State currentIndex: number = 0
  @State answers: StudentAnswer[] = []
  @State isComplete: boolean = false
  @State isSubmitting: boolean = false
  @State report: EvaluationReport | null = null
  @State displayScore: number = 0
  @State progressAnim: number = 0
  @State cardSlideX: number = 0
  @State cardOpacity: number = 1
  @State dimBarValues: number[] = [0, 0, 0, 0, 0, 0]
  @State completionScale: number = 0.8
  @State completionOpacity: number = 0
  private courseId: string = ''
  private chatSession: ChatSession = new ChatSession('', '')
  private answerStartTime: number = 0
  private scoreTimer: number = 0

  async aboutToAppear(): Promise<void> {
    this.answerStartTime = Date.now()
    const params = router.getParams() as Record<string, Object>
    this.courseId = params?.['courseId'] as string ?? ''
    const questionsJson = params?.['questions'] as string ?? '[]'
    this.questions = JSON.parse(questionsJson) as QuizQuestion[]
    const ctx = getContext(this)
    await StorageService.init(ctx)
    const course = await StorageService.getCourseById(this.courseId)
    if (course) {
      this.chatSession = new ChatSession(this.courseId, '')
    }
    // 初始化进度条
    this.progressAnim = 1
  }

  build() {
    Column() {
      // ── 答题阶段 ──
      if (!this.isComplete && this.questions.length > 0) {
        // 顶部进度
        Row() {
          IconButton({
            icon: 'back',
            variant: 'outline',
            btnSize: 'md',
            iconSize: 20,
            onTap: () => router.back({ url: '' })
          })

          Column() {
            Text(`答题进度 ${this.currentIndex + 1}/${this.questions.length}`)
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(ThemeProvider.textPrimary)
            Progress({
              value: this.progressAnim,
              total: this.questions.length,
              type: ProgressType.Linear
            })
              .width('100%')
              .height(4)
              .color(COLOR_Q3)
              .backgroundColor(ThemeProvider.bgAlt)
              .margin({ top: 4 })
          }
          .layoutWeight(1)
          .margin({ left: 10, right: 10 })
          .alignItems(HorizontalAlign.Start)

          Text(BLOOM_LEVELS[this.questions[this.currentIndex]?.bloomLevel] ?? '')
            .fontSize(11)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .padding({ left: 10, right: 10, top: 4, bottom: 4 })
            .backgroundColor(COLOR_Q3)
            .borderRadius(10)
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8, bottom: 10 })

        Scroll() {
          Column() {
            Column() {
              QuizCard({
                question: this.questions[this.currentIndex],
                index: this.currentIndex + 1,
                totalCount: this.questions.length,
                onAnswer: (qId: string, answerText: string, pasteDetected: boolean, duration: number) => {
                  this.handleAnswer(qId, answerText, pasteDetected, duration)
                }
              })
            }
            .translate({ x: this.cardSlideX })
            .opacity(this.cardOpacity)
            .animation({ duration: DURATION_NORMAL, curve: Curve.EaseOut })
          }
          .padding({ left: 16, right: 16 })
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
      }
      // ── 加载中 ──
      else if (this.isComplete && this.isSubmitting) {
        Column() {
          LoadingProgress()
            .width(48).height(48)
            .color(COLOR_Q3)
            .margin({ top: 80, bottom: 20 })
          Text('AI 正在评价你的回答...')
            .fontSize(15)
            .fontColor(COLOR_TEXT_SECONDARY)
          Text('分析差距 · 生成报告 · 计算维度得分')
            .fontSize(12)
            .fontColor(COLOR_TEXT_TERTIARY)
            .margin({ top: 6 })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      }
      // ── 完成阶段 ──
      else if (this.isComplete && this.report) {
        Scroll() {
          Column() {
            // 完成动画区
            Column() {
              // 装饰渐变环
              Stack() {
                Column()
                  .width(100)
                  .height(100)
                  .borderRadius(50)
                  .linearGradient({
                    angle: 135,
                    colors: ThemeProvider.isDark
                      ? [['#064E3B', 0], ['#047857', 1]]
                      : [['#10B981', 0], ['#6EE7B7', 1]]
                  })
                  .opacity(0.15)
                  .blur(20)
                Text(ICON_STAR)
                  .fontSize(ICON_SIZE_2XL)
                  .fontColor(COLOR_Q3)
              }
              .margin({ top: 20, bottom: 10 })

              Text('测评完成')
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT_PRIMARY)
              Text(`${this.displayScore} 分`)
                .fontSize(48)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.scoreColor(this.displayScore))
                .fontFamily('monospace')
                .margin({ top: 6 })
            }
            .width('100%')
            .alignItems(HorizontalAlign.Center)

            // 维度得分条
            Column() {
              Text('能力维度得分')
                .fontSize(13)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT_PRIMARY)
                .margin({ bottom: 12 })

              ForEach(this.report.dimensionScores, (dim: DimensionScore, i: number) => {
                Row() {
                  Text(dim.dimension)
                    .fontSize(12)
                    .fontColor(COLOR_TEXT_SECONDARY)
                    .width(48)
                  Progress({ value: this.dimBarValues[i] ?? 0, total: 100, type: ProgressType.Linear })
                    .layoutWeight(1)
                    .height(8)
                    .color(COLOR_Q3)
                    .backgroundColor(ThemeProvider.bgAlt)
                    .margin({ left: 10, right: 10 })
                  Text(`${this.dimBarValues[i]}`)
                    .fontSize(13)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(this.scoreColor(this.dimBarValues[i] ?? 0))
                    .width(34)
                    .textAlign(TextAlign.End)
                }
                .width('100%')
                .padding({ top: 5, bottom: 5 })
              })
            }
            .width('100%')
            .padding(18)
            .backgroundColor(COLOR_SURFACE)
            .borderRadius(16)
            .margin({ left: 16, right: 16, top: 20, bottom: 12 })

            GradientButton({
              label: '查看完整评价报告',
              theme: 'q3',
              btnSize: 'md',
              onTap: () => {
              router.replaceUrl({
                url: 'pages/ReportDetailPage',
                params: { reportJson: JSON.stringify(this.report) }
              })
              }
            })

            Button() {
              Text('返回学习空间')
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor(COLOR_Q3)
            }
            .width('88%')
            .height(50)
            .backgroundColor(ThemeProvider.surface)
            .borderRadius(25)
            .border({ width: 1.5, color: ThemeProvider.isDark ? '#34D39930' : '#10B98130' })
            .margin({ bottom: 30 })
            .onClick(() => router.back({ url: '' }))
          }
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .scale({ x: this.completionScale, y: this.completionScale })
        .opacity(this.completionOpacity)
        .animation({ duration: 500, curve: curves.springCurve(0, 1, 200, 10) })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ThemeProvider.bg)
  }

  private handleAnswer(questionId: string, answerText: string, pasteDetected: boolean, duration: number): void {
    const answer: StudentAnswer = {
      questionId: questionId,
      answerText: answerText,
      answeredAt: Date.now(),
      answerDuration: duration,
      pasteDetected: pasteDetected
    }
    this.answers.push(answer)
    this.chatSession.addStudentMessage(answerText, 2)

    if (this.currentIndex < this.questions.length - 1) {
      // 卡片滑出动画 - 向左滑出
      animateTo({ duration: 200, curve: Curve.EaseIn }, () => {
        this.cardSlideX = -40
        this.cardOpacity = 0
      })
      setTimeout(() => {
        this.currentIndex++
        this.answerStartTime = Date.now()
        this.cardSlideX = 40
        // 新卡片从右侧滑入 + 弹簧回弹
        animateTo({ duration: 400, curve: curves.springCurve(0, 1, 200, 15) }, () => {
          this.progressAnim = this.currentIndex + 1
          this.cardSlideX = 0
          this.cardOpacity = 1
        })
      }, 220)
    } else {
      animateTo({ duration: DURATION_NORMAL, curve: Curve.EaseOut }, () => {
        this.progressAnim = this.questions.length
      })
      this.isComplete = true
      this.submitAnswers()
    }
  }

  private async submitAnswers(): Promise<void> {
    this.isSubmitting = true
    const courseId = this.courseId
    const chatSession = this.chatSession
    const questions = this.questions
    const answers = this.answers
    const evalTasks: Promise<AnswerEvaluation>[] = []
    for (const ans of answers) {
      const question = questions.find(q => q.id === ans.questionId)
      if (question) {
        evalTasks.push(AIService.evaluateAnswer(question, ans))
      }
    }
    const evaluations = await Promise.all(evalTasks)

    const assessment: Q3Assessment = {
      knowledgePointId: '',
      questions: questions,
      studentAnswers: answers,
      evaluations: evaluations,
      totalScore: Math.round(evaluations.reduce((s: number, e: AnswerEvaluation): number => s + e.score, 0) / evaluations.length),
      dimensionScores: [],
      completedAt: Date.now()
    }

    await StorageService.addChatSession(chatSession)
    const allSessions = await StorageService.loadChatSessions()
    const courseSessions = allSessions.filter(s => s.courseId === courseId)

    const course = await StorageService.getCourseById(courseId)
    const report = await ReportService.generateReport(
      courseId,
      course?.title ?? '',
      assessment,
      courseSessions
    )

    await StorageService.addReport(report)

    // 游戏化成就检查
    const dimScores = report.dimensionScores.map((d: DimensionScore) => d.score)
    const hasPaste = answers.some(a => a.pasteDetected)
    await GamificationService.onQuizCompleted(dimScores, hasPaste)

    // 自动生成复习闪卡（薄弱维度优先）
    const flashcards = FlashcardModel.generateFromWeaknesses(
      courseId, report.dimensionScores, report.comparisons
    )
    // 转为 SRCard 并持久化
    const srCards: SRCard[] = []
    for (let i = 0; i < flashcards.length; i++) {
      const fc = flashcards[i]
      const srCard: SRCard = {
        id: fc.id,
        courseId: fc.courseId,
        question: fc.question,
        answer: fc.answer,
        sourceDimension: fc.sourceDimension,
        easeFactor: fc.easeFactor,
        interval: fc.interval,
        repetitions: fc.repetitions,
        nextReviewAt: fc.nextReviewAt,
        lastReviewAt: fc.lastReviewAt,
        createdAt: fc.createdAt,
        sourceType: 'ai_quiz_miss',
        sourceId: courseId,
        bloomLevel: 0,
        totalReviews: 0,
        totalCorrect: 0
      }
      srCards.push(srCard)
    }
    await SRScheduler.persistCards(srCards)

    // AI 错题闪卡生成（低分答案）
    const lowScoreAnswers = answers.filter(ans => {
      const eval_ = evaluations.find(e => e.questionId === ans.questionId)
      return eval_ && eval_.score < 60
    })
    if (lowScoreAnswers.length > 0) {
      try {
        const wrongQAs: WrongQA[] = []
        lowScoreAnswers.forEach(ans => {
          const q = questions.find(q => q.id === ans.questionId)
          if (q) {
            wrongQAs.push({ question: q, answer: ans })
          }
        })
        if (wrongQAs.length > 0) {
          const aiCards = await AIService.generateFlashcardsFromMistakes(wrongQAs, courseId)
          if (aiCards.length > 0) {
            await SRScheduler.persistCards(aiCards)
          }
        }
      } catch (_) {
        // AI生成失败不影响主流程
      }
    }

    if (course) {
      course.progress = 100
      course.status = 2
      course.abilityDimensions = report.dimensionScores.map((d: DimensionScore): AbilityDimension => ({ name: d.dimension, score: d.score }))
      await StorageService.updateCourse(course)
    }

    this.report = report
    this.isSubmitting = false
    // 分数计数动画
    this.animateScore(report.totalScore)
    // 维度条依次填充动画
    this.animateDimBars(report.dimensionScores.map((d: DimensionScore) => d.score))
    // 完成面板弹簧弹入
    setTimeout(() => {
      animateTo({ duration: 500, curve: curves.springCurve(0, 1, 200, 10) }, () => {
        this.completionScale = 1
        this.completionOpacity = 1
      })
    }, 100)
  }

  private animateScore(targetScore: number): void {
    const step = Math.max(1, Math.floor(targetScore / 40))
    this.scoreTimer = setInterval(() => {
      if (this.displayScore < targetScore) {
        this.displayScore = Math.min(this.displayScore + step, targetScore)
      } else {
        clearInterval(this.scoreTimer)
      }
    }, 25)
  }

  private animateDimBars(targets: number[]): void {
    const timers: number[] = []
    for (let i = 0; i < targets.length; i++) {
      const timer = setTimeout(() => {
        const step = Math.max(1, Math.floor(targets[i] / 20))
        const intervalId = setInterval(() => {
          const current = this.dimBarValues[i] ?? 0
          if (current < targets[i]) {
            const newVals = [...this.dimBarValues]
            newVals[i] = Math.min(current + step, targets[i])
            this.dimBarValues = newVals
          } else {
            clearInterval(intervalId)
          }
        }, 25)
        timers.push(intervalId)
      }, i * 100)
    }
  }

  aboutToDisappear(): void {
    if (this.scoreTimer) {
      clearInterval(this.scoreTimer)
    }
  }

  scoreColor(s: number): string {
    if (s >= 80) return '#10B981'
    if (s >= 60) return '#F59E0B'
    return '#EF4444'
  }
}
