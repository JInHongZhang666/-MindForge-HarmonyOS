// ═══════════════════════════════════════════
// DebateView Component — Real-time AI Debate Chat UI
// ═══════════════════════════════════════════
import { DebateAgent, DebateSession, DebateMessage } from '../service/DebateAgent'
import {
  COLOR_BG, COLOR_SURFACE, COLOR_TEXT_PRIMARY, COLOR_TEXT_SECONDARY,
  COLOR_TEXT_TERTIARY, COLOR_BORDER, SHADOW_MD, SHADOW_CARD_PREMIUM,
  RADIUS_XL, RADIUS_LG, RADIUS_MD, RADIUS_2XL, RADIUS_FULL,
  COLOR_Q2, COLOR_Q2_LIGHT, COLOR_SUCCESS, COLOR_DANGER,
  DURATION_NORMAL, SPACE_4
} from '../common/constants'
import { ThemeProvider } from '../common/ThemeProvider'
import { GamificationService } from '../service/GamificationService'

@Component
export struct DebateView {
  @Prop topic: string = ''
  @State session: DebateSession | null = null
  @State messages: DebateMessage[] = []
  @State isLoading: boolean = false
  @State isDebating: boolean = false
  @State userInput: string = ''
  @State userSide: 'pro' | 'con' = 'pro'
  @State showConclusion: boolean = false
  @State currentRound: number = 0
  @State maxRounds: number = 3
  @State streamContent: string = ''

  aboutToAppear(): void {
    if (this.topic) {
      this.session = DebateAgent.createSession(this.topic, this.maxRounds)
    }
  }

  build() {
    Column() {
      // 辩论状态栏
      Row() {
        Text('⚔️')
          .fontSize(20)
          .margin({ right: 8 })
        Text(this.isDebating ? `辩论进行中 第${this.currentRound}/${this.maxRounds}轮` : 'AI 辩论区')
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_Q2)
          .layoutWeight(1)

        if (this.isDebating) {
          Text('● LIVE')
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .fontColor('#EF4444')
            .padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .backgroundColor('#FEF2F2')
            .borderRadius(RADIUS_FULL)
        }
      }
      .width('100%')
      .padding({ left: 14, right: 14, top: 10, bottom: 10 })
      .backgroundColor(COLOR_Q2_LIGHT)
      .borderRadius({ topLeft: RADIUS_XL, topRight: RADIUS_XL })

      // 消息列表
      Scroll() {
        Column() {
          if (this.messages.length === 0) {
            Column() {
              Text('💬')
                .fontSize(40)
                .margin({ bottom: 12 })
                .opacity(0.5)
              Text('AI 辩论即将开始')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT_PRIMARY)
                .margin({ bottom: 6 })
              Text('正方 AI 与反方 AI 将围绕话题展开辩论\n你可以选择立场加入，或作为观众观战')
                .fontSize(12)
                .fontColor(COLOR_TEXT_TERTIARY)
                .textAlign(TextAlign.Center)
                .lineHeight(18)
                .margin({ bottom: 20 })

              // 回合数选择
              Row() {
                ForEach([2, 3, 5], (rounds: number) => {
                  Text(`${rounds} 回合`)
                    .fontSize(13)
                    .fontWeight(this.maxRounds === rounds ? FontWeight.Bold : FontWeight.Medium)
                    .fontColor(this.maxRounds === rounds ? COLOR_Q2 : COLOR_TEXT_TERTIARY)
                    .padding({ left: 16, right: 16, top: 8, bottom: 8 })
                    .backgroundColor(this.maxRounds === rounds ? COLOR_Q2_LIGHT : ThemeProvider.bgAlt)
                    .borderRadius(RADIUS_FULL)
                    .border({
                      width: 1.5,
                      color: this.maxRounds === rounds ? COLOR_Q2 + '50' : COLOR_BORDER
                    })
                    .margin({ right: 8 })
                    .onClick(() => {
                      this.maxRounds = rounds
                      this.session = DebateAgent.createSession(this.topic, rounds)
                    })
                })
              }
              .margin({ bottom: 20 })

              Button() {
                Row() {
                  Text('⚔️')
                    .fontSize(16)
                    .margin({ right: 8 })
                  Text('开始辩论')
                    .fontSize(14)
                    .fontWeight(FontWeight.Bold)
                }
              }
              .width(160)
              .height(44)
              .backgroundColor(COLOR_Q2)
              .borderRadius(RADIUS_FULL)
              .shadow({ radius: 12, color: COLOR_Q2 + '40', offsetX: 0, offsetY: 4 })
              .onClick(() => this.startDebate())
            }
            .padding(30)
            .alignItems(HorizontalAlign.Center)
          }

          // 消息气泡
          ForEach(this.messages, (msg: DebateMessage, index: number) => {
            this.DebateBubble(msg, index)
          })

          // 加载指示
          if (this.isLoading) {
            Row() {
              LoadingProgress()
                .width(16)
                .height(16)
                .color(COLOR_Q2)
              Text(' AI 正在思考...')
                .fontSize(12)
                .fontColor(COLOR_TEXT_TERTIARY)
                .fontFamily('monospace')
            }
            .padding(12)
            .margin({ left: 16, bottom: 10 })
          }
        }
        .padding({ top: 10, bottom: 10 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .backgroundColor(ThemeProvider.surface)

      // 结论面板
      if (this.showConclusion && this.session?.conclusion) {
        Column() {
          Row() {
            Text('🏛️')
              .fontSize(18)
              .margin({ right: 8 })
            Text('裁判总结')
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_TEXT_PRIMARY)
            Blank()
            Text('✕')
              .fontSize(16)
              .fontColor(COLOR_TEXT_TERTIARY)
              .onClick(() => { this.showConclusion = false })
          }
          .width('100%')
          .margin({ bottom: 10 })

          Text(this.session.conclusion)
            .fontSize(12)
            .fontColor(COLOR_TEXT_SECONDARY)
            .lineHeight(18)
            .maxLines(15)
        }
        .width('100%')
        .padding(16)
        .backgroundColor(ThemeProvider.cardPremiumBg)
        .border({ width: 0.5, color: '#F59E0B40' })
        .borderRadius(RADIUS_LG)
        .margin({ top: 8 })
      }

      // 底部操作区
      if (this.isDebating) {
        Row() {
          // 加入正方
          Button() {
            Text('🟢 加入正方')
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(COLOR_SUCCESS)
          }
          .height(36)
          .backgroundColor(ThemeProvider.successLight)
          .borderRadius(RADIUS_FULL)
          .margin({ right: 6 })
          .onClick(() => { this.userSide = 'pro' })

          // 加入反方
          Button() {
            Text('🔴 加入反方')
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(COLOR_DANGER)
          }
          .height(36)
          .backgroundColor(ThemeProvider.dangerLight)
          .borderRadius(RADIUS_FULL)
          .margin({ right: 6 })
          .onClick(() => { this.userSide = 'con' })

          Blank()

          // 下一轮
          Button() {
            Text('下一轮 ▶')
              .fontSize(12)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
          }
          .height(36)
          .padding({ left: 16, right: 16 })
          .backgroundColor(COLOR_Q2)
          .borderRadius(RADIUS_FULL)
          .shadow({ radius: 8, color: COLOR_Q2 + '30', offsetX: 0, offsetY: 3 })
          .onClick(() => this.nextRound())
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 8, bottom: 8 })
        .backgroundColor(ThemeProvider.cardPremiumBg)
        .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
      }

      // 用户输入栏
      Row() {
        TextInput({
          text: this.userInput,
          placeholder: '发表你的观点...'
        })
          .height(40)
          .layoutWeight(1)
          .fontSize(13)
          .placeholderColor(COLOR_TEXT_TERTIARY)
          .backgroundColor(ThemeProvider.inputBg)
          .borderRadius(RADIUS_FULL)
          .padding({ left: 16, right: 16 })
          .border({ width: 1, color: ThemeProvider.border })
          .onChange((v: string) => { this.userInput = v })

        Button() {
          Text('发送')
            .fontSize(12)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
        }
        .height(40)
        .padding({ left: 16, right: 16 })
        .backgroundColor(this.userSide === 'pro' ? COLOR_SUCCESS : COLOR_DANGER)
        .borderRadius(RADIUS_FULL)
        .margin({ left: 8 })
        .enabled(this.userInput.trim().length > 0)
        .onClick(() => this.sendUserMessage())
      }
      .width('100%')
      .padding(10)
      .backgroundColor(ThemeProvider.cardPremiumBg)
      .border({ width: { top: 0.5 }, color: ThemeProvider.glassBorderStrong })
    }
    .width('100%')
    .backgroundColor(ThemeProvider.surface)
    .borderRadius(RADIUS_XL)
    .shadow(SHADOW_CARD_PREMIUM)
    .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
  }

  @Builder
  DebateBubble(msg: DebateMessage, index: number) {
    Row() {
      if (msg.role === 'pro' || msg.role === 'con' || msg.role === 'user') {
        // 头像
        Column() {
          Text(msg.role === 'pro' ? '🟢' : msg.role === 'con' ? '🔴' : '👤')
            .fontSize(18)
        }
        .width(34)
        .height(34)
        .borderRadius(17)
        .backgroundColor(msg.role === 'pro' ? '#DCFCE7' : msg.role === 'con' ? '#FEE2E2' : '#EEF2FF')
        .justifyContent(FlexAlign.Center)
        .margin({ right: 8 })

        Column() {
          // 发言者
          Text(msg.authorName)
            .fontSize(11)
            .fontWeight(FontWeight.Bold)
            .fontColor(msg.role === 'pro' ? COLOR_SUCCESS : msg.role === 'con' ? COLOR_DANGER : COLOR_TEXT_PRIMARY)
            .margin({ bottom: 4 })

          // 内容气泡
          Text(msg.content)
            .fontSize(12)
            .fontColor(COLOR_TEXT_SECONDARY)
            .lineHeight(18)
            .padding(12)
            .backgroundColor(
              msg.role === 'user'
                ? ThemeProvider.brandLight
                : ThemeProvider.isDark ? '#1E293B' : '#F8FAFC'
            )
            .borderRadius({
              topLeft: RADIUS_LG,
              topRight: RADIUS_LG,
              bottomLeft: msg.role === 'pro' || msg.role === 'user' ? RADIUS_LG : RADIUS_MD,
              bottomRight: msg.role === 'con' || msg.role === 'user' ? RADIUS_LG : RADIUS_MD
            })
            .border({
              width: 1,
              color: msg.role === 'user'
                ? ThemeProvider.brand + '30'
                : ThemeProvider.bgAlt
            })

          Text(`第${msg.round}轮`)
            .fontSize(9)
            .fontColor(COLOR_TEXT_TERTIARY)
            .margin({ top: 3 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      } else if (msg.role === 'judge') {
        // 裁判消息居中
        Column() {
          Text('🏛️ 裁判')
            .fontSize(11)
            .fontWeight(FontWeight.Bold)
            .fontColor('#F59E0B')
            .margin({ bottom: 4 })
          Text(msg.content)
            .fontSize(12)
            .fontColor(COLOR_TEXT_SECONDARY)
            .lineHeight(18)
            .padding(12)
            .backgroundColor('#FFFBEB')
            .borderRadius(RADIUS_LG)
            .border({ width: 1, color: '#F59E0B30' })
            .maxLines(10)
        }
        .width('100%')
        .padding(10)
      }
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 4, bottom: 8 })
    .alignItems(VerticalAlign.Top)
  }

  // ═══ 辩论控制 ═══

  private async startDebate(): Promise<void> {
    if (!this.session) return
    this.isDebating = true
    this.isLoading = true

    const firstMsg = await DebateAgent.startDebate(this.session)
    this.messages = [...this.messages, firstMsg]
    this.currentRound = this.session.currentRound

    this.isLoading = false

    // 检查成就
    const count = this.session.messages.length > 0 ? 1 : 0
    await GamificationService.onDebateJoined(count)
  }

  private async nextRound(): Promise<void> {
    if (!this.session || !this.isDebating) return
    this.isLoading = true

    const newMsgs = await DebateAgent.nextRound(this.session)
    this.messages = [...this.messages, ...newMsgs]
    this.currentRound = this.session.currentRound

    this.isLoading = false

    if (!this.session.isActive) {
      this.showConclusion = true
      const count = this.session.messages.length > 0 ? 1 : 0
      await GamificationService.onDebateJoined(count)
    }
  }

  private async sendUserMessage(): Promise<void> {
    if (!this.userInput.trim() || !this.session) return

    const result = await DebateAgent.addUserArgument(
      this.session, this.userInput.trim(), this.userSide
    )
    this.messages = [...this.session.messages]
    this.userInput = ''
  }
}
