import { router } from '@kit.ArkUI'
import { DiscussionThread, DiscussionPost, DiscussionModel } from '../model/DiscussionModel'
import { StorageService } from '../service/StorageService'
import {
  COLOR_BG, COLOR_TEXT_PRIMARY, COLOR_TEXT_SECONDARY,
  COLOR_TEXT_TERTIARY, COLOR_BORDER, SHADOW_MD, SHADOW_SM, COLOR_Q2,
  COLOR_SUCCESS, COLOR_DANGER, ICON_SIZE_MD, RADIUS_LG, RADIUS_MD,
  SHADOW_CARD_PREMIUM, BACKDROP_BLUR_MD,
  DURATION_NORMAL, DURATION_ENTER, CURVE_SPRING, RADIUS_FULL
} from '../common/constants'
import { formatDate } from '../common/utils'
import {
  ICON_BACK, ICON_CHAT, ICON_AI, ICON_SUCCESS, ICON_ERROR, ICON_NEUTRAL,
  ICON_FIRE, ICON_STAR, ICON_CLOSE
} from '../common/Icons'
import { ThemeProvider } from '../common/ThemeProvider'
import { IconButton } from '../components/IconButton'
import { DebateView } from '../components/DebateView'

interface SideOption {
  label: string
  value: 'pro' | 'con' | 'neutral'
  icon: string
  color: string
}

const SIDE_OPTIONS: SideOption[] = [
  { label: '正方', value: 'pro', icon: ICON_SUCCESS, color: COLOR_SUCCESS },
  { label: '中立', value: 'neutral', icon: ICON_NEUTRAL, color: '#6B7280' },
  { label: '反方', value: 'con', icon: ICON_ERROR, color: COLOR_DANGER }
]

@Entry
@Component
struct DiscussionPage {
  @State threads: DiscussionThread[] = []
  @State showNewPost: boolean = false
  @State newPostContent: string = ''
  @State newPostSide: 'pro' | 'con' | 'neutral' = 'neutral'
  @State showAISummary: boolean = false
  @State activeThreadIndex: number = 0
  @State contentOpacity: number = 0
  @State threadsTranslateY: number = 20
  @State mode: 'discussion' | 'debate' = 'discussion'
  @State modeOpacity: number = 1
  private courseId: string = ''
  private disputeId: string = ''

  async aboutToAppear(): Promise<void> {
    const params = router.getParams() as Record<string, Object>
    this.courseId = params?.['courseId'] as string ?? ''
    this.disputeId = params?.['disputeId'] as string ?? ''
    await StorageService.init(getContext(this))
    await this.loadThreads()
    if (this.threads.length === 0) {
      this.initMockThreads()
      await this.saveThreads()
    }
    setTimeout(() => {
      animateTo({ duration: DURATION_NORMAL, curve: CURVE_SPRING }, () => { this.contentOpacity = 1 })
      setTimeout(() => {
        animateTo({ duration: DURATION_ENTER, curve: Curve.EaseOut }, () => { this.threadsTranslateY = 0 })
      }, 120)
    }, 100)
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

        Text(this.mode === 'debate' ? '⚔️ AI 辩论' : `${ICON_CHAT} 协作讨论区`)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_TEXT_PRIMARY)
          .margin({ left: 10 })
          .layoutWeight(1)

        // 模式切换
        Row() {
          Text('讨论')
            .fontSize(11)
            .fontWeight(this.mode === 'discussion' ? FontWeight.Bold : FontWeight.Medium)
            .fontColor(this.mode === 'discussion' ? '#FFFFFF' : COLOR_TEXT_SECONDARY)
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .backgroundColor(this.mode === 'discussion' ? COLOR_Q2 : 'transparent')
            .borderRadius(RADIUS_FULL)
            .onClick(() => {
              animateTo({ duration: 150, curve: Curve.EaseOut }, () => { this.modeOpacity = 0 })
              setTimeout(() => {
                this.mode = 'discussion'
                animateTo({ duration: 150, curve: Curve.EaseOut }, () => { this.modeOpacity = 1 })
              }, 160)
            })
          Text('AI辩论')
            .fontSize(11)
            .fontWeight(this.mode === 'debate' ? FontWeight.Bold : FontWeight.Medium)
            .fontColor(this.mode === 'debate' ? '#FFFFFF' : COLOR_TEXT_SECONDARY)
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .backgroundColor(this.mode === 'debate' ? COLOR_Q2 : 'transparent')
            .borderRadius(RADIUS_FULL)
            .margin({ left: 4 })
            .onClick(() => {
              animateTo({ duration: 150, curve: Curve.EaseOut }, () => { this.modeOpacity = 0 })
              setTimeout(() => {
                this.mode = 'debate'
                animateTo({ duration: 150, curve: Curve.EaseOut }, () => { this.modeOpacity = 1 })
              }, 160)
            })
        }
        .backgroundColor(ThemeProvider.bgAlt)
        .borderRadius(RADIUS_FULL)
        .padding(2)
        .margin({ right: 6 })

        if (this.mode === 'discussion') {
          Text(this.showAISummary ? '话题' : 'AI总结')
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(COLOR_Q2)
            .padding({ left: 14, right: 14, top: 8, bottom: 8 })
            .backgroundColor(ThemeProvider.warningLight)
            .borderRadius(RADIUS_MD)
            .border({ width: 1, color: ThemeProvider.isDark ? '#F59E0B30' : '#F59E0B20' })
            .shadow(SHADOW_SM)
            .onClick(() => { this.showAISummary = !this.showAISummary })
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 8 })
      .backgroundColor(ThemeProvider.glassBgStrong)
      .backdropBlur(BACKDROP_BLUR_MD)
      .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })

      Scroll() {
        Column() {
          // AI 辩论模式
          if (this.mode === 'debate') {
            DebateView({
              topic: this.threads.length > 0
                ? this.threads[this.activeThreadIndex].topic
                : '哪种学习路径更高效？'
            })
              .margin({ left: 16, right: 16, top: 12 })
          }

          // 讨论模式 — 发表观点表单
          if (this.mode === 'discussion' && this.showNewPost) {
            Column() {
              Row() {
                Text(`${ICON_STAR} 发表观点`)
                  .fontSize(14)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(COLOR_TEXT_PRIMARY)
                Blank()
                Stack() {
                  Column()
                    .width(32).height(32)
                    .borderRadius(16)
                    .backgroundColor(ThemeProvider.bgAlt)
                  Text(ICON_CLOSE)
                    .fontSize(14)
                    .fontColor(COLOR_TEXT_SECONDARY)
                }
                .onClick(() => { this.showNewPost = false })
              }
              .width('100%')
              .margin({ bottom: 12 })

              // 立场选择
              Row() {
                ForEach(SIDE_OPTIONS, (opt: SideOption) => {
                  Column() {
                    Text(`${opt.icon} ${opt.label}`)
                      .fontSize(12)
                      .fontWeight(this.newPostSide === opt.value ? FontWeight.Bold : FontWeight.Medium)
                      .fontColor(this.newPostSide === opt.value ? '#FFFFFF' : COLOR_TEXT_SECONDARY)
                  }
                  .layoutWeight(1)
                  .height(40)
                  .borderRadius(RADIUS_MD)
                  .backgroundColor(this.newPostSide === opt.value
                    ? opt.color
                    : ThemeProvider.bgAlt)
                  .justifyContent(FlexAlign.Center)
                  .margin({ right: 8 })
                  .shadow(this.newPostSide === opt.value
                    ? { radius: 8, color: opt.color + '40', offsetX: 0, offsetY: 3 }
                    : { radius: 0, color: '#00000000', offsetX: 0, offsetY: 0 })
                  .onClick(() => { this.newPostSide = opt.value })
                })
              }
              .width('100%')
              .margin({ bottom: 12 })

              // 内容输入
              TextArea({
                text: this.newPostContent,
                placeholder: '分享你的观点…（基于事实，理性讨论）'
              })
                .height(100)
                .width('100%')
                .padding(14)
                .fontSize(13)
                .placeholderColor(COLOR_TEXT_TERTIARY)
                .backgroundColor(ThemeProvider.inputBg)
                .borderRadius(RADIUS_MD)
                .border({ width: 1, color: ThemeProvider.border })
                .onChange((value: string) => { this.newPostContent = value })

              // 发布按钮
              Button() {
                Row() {
                  Text(ICON_CHAT)
                    .fontSize(15)
                    .fontColor('#FFFFFF')
                    .margin({ right: 6 })
                  Text('发布观点')
                    .fontSize(14)
                    .fontWeight(FontWeight.Medium)
                    .fontColor('#FFFFFF')
                }
              }
              .width('100%')
              .height(46)
              .linearGradient({
                angle: 135,
                colors: this.newPostContent.trim().length > 0
                  ? [['#F59E0B', 0], ['#FBBF24', 1]]
                  : [[ThemeProvider.textTertiary, 0], [ThemeProvider.textTertiary, 1]]
              })
              .borderRadius(RADIUS_MD)
              .margin({ top: 12 })
              .shadow(this.newPostContent.trim().length > 0
                ? { radius: 10, color: ThemeProvider.isDark ? '#F59E0B20' : '#F59E0B30', offsetX: 0, offsetY: 4 }
                : { radius: 0, color: '#00000000', offsetX: 0, offsetY: 0 })
              .enabled(this.newPostContent.trim().length > 0)
              .onClick(() => { this.addPost() })
            }
            .width('100%')
            .padding(14)
            .backgroundColor(ThemeProvider.cardPremiumBg)
            .borderRadius(RADIUS_LG)
            .shadow(SHADOW_CARD_PREMIUM)
            .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
            .margin({ bottom: 12 })
          }

          if (this.mode === 'discussion' && this.showAISummary) {
            // AI 总结视图
            Column() {
              Text(`${ICON_AI} AI 讨论总结`)
                .fontSize(14)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT_PRIMARY)
                .margin({ bottom: 10 })

              ForEach(this.threads, (thread: DiscussionThread) => {
                Column() {
                  Text(thread.topic)
                    .fontSize(13)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(COLOR_TEXT_PRIMARY)
                    .margin({ bottom: 8 })
                  Text(thread.aiSummary || DiscussionModel.generateAISummary(thread.posts))
                    .fontSize(11)
                    .fontColor(COLOR_TEXT_SECONDARY)
                    .fontFamily('monospace')
                    .lineHeight(16)
                    .maxLines(8)
                }
                .width('100%')
                .padding(14)
                .backgroundColor(ThemeProvider.cardPremiumBg)
                .borderRadius(RADIUS_LG)
                .shadow(SHADOW_CARD_PREMIUM)
                .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
                .margin({ bottom: 12 })
              })
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 10 })
          } else if (this.mode === 'discussion') {
            // 讨论帖列表
            ForEach(this.threads, (thread: DiscussionThread) => {
              Column() {
                // 主题
                Row() {
                  Text(ICON_FIRE)
                    .fontSize(14)
                    .fontColor(COLOR_Q2)
                    .margin({ right: 6 })
                  Text(thread.topic)
                    .fontSize(14)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(COLOR_TEXT_PRIMARY)
                    .layoutWeight(1)
                    .maxLines(2)
                }
                .width('100%')
                .margin({ bottom: 10 })

                // 帖子列表
                ForEach(thread.posts.slice(0, 5), (post: DiscussionPost) => {
                  Row() {
                    Text(this.sideEmoji(post.side))
                      .fontSize(14)
                      .fontColor(this.sideColor(post.side))
                      .fontWeight(FontWeight.Bold)
                      .width(24)
                    Column() {
                      Row() {
                        Text(post.authorName)
                          .fontSize(11)
                          .fontWeight(FontWeight.Medium)
                          .fontColor(COLOR_TEXT_PRIMARY)
                        Blank()
                        Text(`${post.upvotes} ↑`)
                          .fontSize(10)
                          .fontColor(COLOR_TEXT_TERTIARY)
                        Text(formatDate(post.createdAt))
                          .fontSize(9)
                          .fontColor(COLOR_TEXT_TERTIARY)
                          .margin({ left: 8 })
                      }
                      .width('100%')
                      Text(post.content)
                        .fontSize(12)
                        .fontColor(COLOR_TEXT_SECONDARY)
                        .lineHeight(18)
                        .maxLines(3)
                        .margin({ top: 4 })
                    }
                    .layoutWeight(1)
                    .alignItems(HorizontalAlign.Start)
                  }
                  .width('100%')
                  .padding({ top: 8, bottom: 8 })
                  .border({
                    width: { bottom: 0.5 },
                    color: ThemeProvider.bgAlt
                  })
                })

                // 发表观点按钮
                Button() {
                  Text(`${ICON_CHAT} 发表我的观点`)
                    .fontSize(12)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(COLOR_Q2)
                }
                .width('100%')
                .height(40)
                .backgroundColor(ThemeProvider.warningLight)
                .borderRadius(RADIUS_MD)
                .border({ width: 1, color: ThemeProvider.isDark ? '#F59E0B20' : '#F59E0B20' })
                .margin({ top: 10 })
                .onClick(() => { this.showNewPost = true })
              }
              .width('100%')
              .padding(14)
              .backgroundColor(ThemeProvider.cardPremiumBg)
              .borderRadius(RADIUS_LG)
              .shadow(SHADOW_CARD_PREMIUM)
              .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
              .margin({ bottom: 12 })
            })
          }
        }
        .padding({ left: 16, right: 16, top: 10, bottom: 20 })
        .opacity(this.contentOpacity)
        .translate({ y: this.threadsTranslateY })
        .animation({ duration: DURATION_ENTER, curve: Curve.EaseOut })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ThemeProvider.bg)
  }

  private sideEmoji(side: string): string {
    if (side === 'pro') {
      return ICON_SUCCESS
    } else if (side === 'con') {
      return ICON_ERROR
    }
    return ICON_NEUTRAL
  }

  private sideColor(side: string): string {
    if (side === 'pro') return COLOR_SUCCESS
    if (side === 'con') return COLOR_DANGER
    return '#6B7280'
  }

  private async loadThreads(): Promise<void> {
    try {
      const key = `discussion_${this.courseId}_${this.disputeId}`
      const raw = await StorageService.getPreference(key, '[]')
      this.threads = JSON.parse(raw) as DiscussionThread[]
    } catch (_e) {
      this.threads = []
    }
  }

  private async saveThreads(): Promise<void> {
    const key = `discussion_${this.courseId}_${this.disputeId}`
    await StorageService.setPreference(key, JSON.stringify(this.threads))
  }

  private async addPost(): Promise<void> {
    if (!this.newPostContent.trim() || this.threads.length === 0) {
      return
    }
    const thread = this.threads[this.activeThreadIndex]
    const post = DiscussionModel.createPost(thread.id, '当前学习者', this.newPostContent.trim(), this.newPostSide)
    thread.posts.push(post)
    thread.lastActiveAt = Date.now()
    thread.aiSummary = DiscussionModel.generateAISummary(thread.posts)
    await this.saveThreads()
    this.newPostContent = ''
    this.showNewPost = false
  }

  private initMockThreads(): void {
    const thread = DiscussionModel.createThread(this.courseId, this.disputeId,
      '理论派 vs 实践派：哪种学习路径更高效？'
    )
    thread.posts = [
      DiscussionModel.createPost(thread.id, '学习者A', '理论先行才能建立完整的认知框架，避免在错误方向上浪费精力。', 'pro'),
      DiscussionModel.createPost(thread.id, '学习者B', '实践出真知，在实际项目中遇到的问题才能真正驱动深度理解。', 'con'),
      DiscussionModel.createPost(thread.id, '学习者C', '两者结合最好——先用快速实践建立直观感受，再回归理论深化理解。', 'neutral'),
    ]
    thread.posts[0].upvotes = 12
    thread.posts[1].upvotes = 8
    thread.posts[2].upvotes = 15
    thread.aiSummary = DiscussionModel.generateAISummary(thread.posts)
    this.threads = [thread]
  }
}
