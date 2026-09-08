import { router, curves } from '@kit.ArkUI'
import { AIService } from '../service/AIService'
import { StorageService } from '../service/StorageService'
import { ThemeProvider } from '../common/ThemeProvider'
import { HapticService } from '../service/HapticService'
import { IconButton } from '../components/IconButton'
import {
  COLOR_BG, COLOR_SURFACE, COLOR_PRIMARY, COLOR_TEXT_PRIMARY,
  COLOR_TEXT_SECONDARY, COLOR_TEXT_TERTIARY, COLOR_BORDER,
  SHADOW_MD, SHADOW_SM, STORAGE_KEYS, COLOR_SUCCESS, COLOR_DANGER, COLOR_WARNING,
  RADIUS_MD, RADIUS_LG, RADIUS_XL, RADIUS_2XL,
  SHADOW_CARD_PREMIUM, BACKDROP_BLUR_MD,
  DURATION_NORMAL,
  DECOR_ORB_SIZE_LG, DECOR_ORB_SIZE_MD,
  RADIUS_FULL, SHADOW_BTN_GLOW
} from '../common/constants'
import {
  ICON_BACK, ICON_SETTINGS, ICON_AI, ICON_INFO, ICON_EYE, ICON_EYE_OFF,
  ICON_SUCCESS, ICON_ERROR, ICON_WARNING, ICON_DOT_FILLED
} from '../common/Icons'

interface ConnectionTestResult {
  success: boolean
  message: string
}

@Entry
@Component
struct SettingsPage {
  @State apiEndpoint: string = 'https://api.deepseek.com/v1/chat/completions'
  @State apiKey: string = ''
  @State selectedModel: string = 'deepseek-v4-pro'
  @State showKey: boolean = false
  @State connectionStatus: number = 0 // 0=未测试 1=测试中 2=成功 3=失败
  @State connectionMessage: string = ''
  @StorageLink('mindforge_dark_mode') isDark: boolean = false
  @State customModel: string = ''
  @State showCustomInput: boolean = false
  @State entranceOpacity: number = 0
  @State entranceScale: number = 0.92
  @State section1Opacity: number = 0
  @State section2Opacity: number = 0
  @State section3Opacity: number = 0
  @State section4Opacity: number = 0
  @State orbPulse: number = 0
  @State statusPulse: number = 0
  @State modelPressIdx: number = -1
  private orbTimer: number = 0
  private modelOptions: string[] = ['deepseek-v4-pro', 'deepseek-reasoner', 'deepseek-chat', 'deepseek-chat-mini', 'gpt-4o', 'gpt-4o-mini', 'claude-3-5-sonnet']

  async aboutToAppear(): Promise<void> {
    const ctx = getContext(this)
    await StorageService.init(ctx)
    this.apiEndpoint = await StorageService.getPreference('api_endpoint', 'https://api.deepseek.com/v1/chat/completions')
    this.apiKey = await StorageService.loadApiKey()
    this.selectedModel = await StorageService.getPreference('api_model', 'deepseek-v4-pro')
    if (this.apiKey) {
      AIService.setApiKey(this.apiKey)
    }
    AIService.setEndpoint(this.apiEndpoint)
    AIService.setModel(this.selectedModel)

    if (this.modelOptions.indexOf(this.selectedModel) === -1 && this.selectedModel) {
      this.customModel = this.selectedModel
      this.showCustomInput = true
    }

    // 入场弹簧动画
    setTimeout(() => {
      animateTo({ duration: 400, curve: curves.springCurve(0, 1, 200, 10) }, () => {
        this.entranceOpacity = 1
        this.entranceScale = 1
      })
    }, 60)

    // 分区交错入场
    const setters = [
      () => { this.section1Opacity = 1 },
      () => { this.section2Opacity = 1 },
      () => { this.section3Opacity = 1 },
      () => { this.section4Opacity = 1 }
    ]
    setters.forEach((setter, i) => {
      setTimeout(() => {
        animateTo({ duration: 300, curve: Curve.EaseOut }, setter)
      }, 120 + i * 70)
    })

    // 光晕呼吸
    this.orbTimer = setInterval(() => {
      this.orbPulse += 0.04
      if (this.orbPulse > Math.PI * 2) this.orbPulse -= Math.PI * 2
      if (this.apiKey.trim()) {
        this.statusPulse += 0.06
        if (this.statusPulse > Math.PI * 2) this.statusPulse -= Math.PI * 2
      }
    }, 50)
  }

  aboutToDisappear(): void {
    if (this.orbTimer) { clearInterval(this.orbTimer); this.orbTimer = 0 }
  }

  build() {
    Stack() {
      // 装饰光晕
      Column()
        .width(DECOR_ORB_SIZE_LG)
        .height(DECOR_ORB_SIZE_LG)
        .borderRadius(DECOR_ORB_SIZE_LG / 2)
        .linearGradient({
          angle: 135,
          colors: ThemeProvider.isDark
            ? [['#1E1B4B', 0], ['#312E81', 1]]
            : [['#6366F120', 0], ['#8B5CF610', 1]]
        })
        .opacity(0.06 + Math.sin(this.orbPulse) * 0.03)
        .blur(40)
        .position({ x: '60%', y: '10%' })

      Column()
        .width(DECOR_ORB_SIZE_MD)
        .height(DECOR_ORB_SIZE_MD)
        .borderRadius(DECOR_ORB_SIZE_MD / 2)
        .linearGradient({
          angle: 225,
          colors: ThemeProvider.isDark
            ? [['#312E81', 0], ['#1E1B4B', 1]]
            : [['#8B5CF620', 0], ['#6366F110', 1]]
        })
        .opacity(0.04 + Math.cos(this.orbPulse * 1.3) * 0.02)
        .blur(30)
        .position({ x: '-15%', y: '65%' })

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

          Text(`${ICON_SETTINGS} 设置`)
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_TEXT_PRIMARY)
            .margin({ left: 12 })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8, bottom: 10 })
        .backgroundColor(ThemeProvider.glassBgStrong)
        .backdropBlur(BACKDROP_BLUR_MD)
        .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })

        Scroll() {
          Column() {
            // ── AI 配置 ──
            Column() {
              Row() {
                Column()
                  .width(3).height(22)
                  .borderRadius(2)
                  .linearGradient({
                    angle: 180,
                    colors: [['#6366F1', 0], ['#A78BFA', 1]]
                  })
                  .margin({ right: 10 })
                Text(`${ICON_AI} AI 引擎配置`)
                  .fontSize(15)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(COLOR_TEXT_PRIMARY)
                  .layoutWeight(1)
              }
              .width('100%')
              .margin({ bottom: 16 })

            // API Endpoint
            this.buildInputSection('API Endpoint', 'https://api.deepseek.com/v1/...', this.apiEndpoint,
              (value: string) => {
                this.apiEndpoint = value
                AIService.setEndpoint(value)
                StorageService.setPreference('api_endpoint', value)
              })

            // API Key
            Column() {
              Text('API Key')
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor(COLOR_TEXT_SECONDARY)
                .margin({ bottom: 8 })
              Row() {
                TextInput({
                  placeholder: 'sk-...',
                  text: this.apiKey
                })
                  .fontSize(14)
                  .layoutWeight(1)
                  .height(44)
                  .type(this.showKey ? InputType.Normal : InputType.Password)
                  .backgroundColor(ThemeProvider.inputBg)
                  .borderRadius(RADIUS_MD)
                  .border({ width: 1, color: ThemeProvider.border })
                  .padding({ left: 12, right: 12 })
                  .onChange(async (value: string) => {
                    this.apiKey = value
                    AIService.setApiKey(value)
                    await StorageService.saveApiKey(value)
                  })
                Button({ type: ButtonType.Circle }) {
                  Text(this.showKey ? ICON_EYE_OFF : ICON_EYE).fontSize(14).fontColor(COLOR_TEXT_SECONDARY)
                }
                .width(44).height(44)
                .backgroundColor(ThemeProvider.bgAlt)
                .margin({ left: 8 })
                .onClick(() => { this.showKey = !this.showKey })
              }
              .width('100%')
            }
            .margin({ bottom: 16 })

            // 模型选择
            Column() {
              Text('模型')
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor(COLOR_TEXT_SECONDARY)
                .margin({ bottom: 8 })

              // 预设模型选项
              Flex({ wrap: FlexWrap.Wrap }) {
                ForEach(this.modelOptions, (model: string, idx: number) => {
                  Text(model)
                    .fontSize(12)
                    .fontWeight(this.selectedModel === model ? FontWeight.Bold : FontWeight.Normal)
                    .fontColor(this.selectedModel === model ? '#FFFFFF' : COLOR_TEXT_SECONDARY)
                    .padding({ left: 14, right: 14, top: 8, bottom: 8 })
                    .borderRadius(20)
                    .backgroundColor(this.selectedModel === model ? COLOR_PRIMARY : ThemeProvider.bgAlt)
                    .shadow(this.selectedModel === model
                      ? { radius: 10, color: COLOR_PRIMARY + '30', offsetX: 0, offsetY: 4 }
                      : { radius: 0, color: '#00000000', offsetX: 0, offsetY: 0 })
                    .scale({ x: this.selectedModel === model ? 1.04 : 1, y: this.selectedModel === model ? 1.04 : 1 })
                    .animation({ duration: 200, curve: curves.springCurve(0, 1, 200, 15) })
                    .margin({ right: 8, bottom: 8 })
                    .onClick(async () => {
                      this.selectedModel = model
                      this.showCustomInput = false
                      AIService.setModel(model)
                      await StorageService.setPreference('api_model', model)
                      HapticService.light()
                    })
                })

                // 自定义模型选项
                Text('自定义')
                  .fontSize(12)
                  .fontWeight(this.showCustomInput ? FontWeight.Bold : FontWeight.Normal)
                  .fontColor(this.showCustomInput ? '#FFFFFF' : COLOR_TEXT_SECONDARY)
                  .padding({ left: 14, right: 14, top: 8, bottom: 8 })
                  .borderRadius(20)
                  .backgroundColor(this.showCustomInput ? COLOR_PRIMARY : ThemeProvider.bgAlt)
                  .shadow(this.showCustomInput
                    ? { radius: 10, color: COLOR_PRIMARY + '30', offsetX: 0, offsetY: 4 }
                    : { radius: 0, color: '#00000000', offsetX: 0, offsetY: 0 })
                  .scale({ x: this.showCustomInput ? 1.04 : 1, y: this.showCustomInput ? 1.04 : 1 })
                  .animation({ duration: 200, curve: curves.springCurve(0, 1, 200, 15) })
                  .margin({ right: 8, bottom: 8 })
                  .onClick(() => {
                    this.showCustomInput = !this.showCustomInput
                    if (this.showCustomInput && this.customModel) {
                      this.selectedModel = this.customModel
                    }
                  })
              }
              .width('100%')

              // 自定义模型输入框
              if (this.showCustomInput) {
                Row() {
                  TextInput({
                    placeholder: '输入自定义模型名称，如 deepseek-v4-pro',
                    text: this.customModel
                  })
                    .fontSize(13)
                    .layoutWeight(1)
                    .height(44)
                    .backgroundColor(ThemeProvider.inputBg)
                    .borderRadius(RADIUS_MD)
                    .border({ width: 1, color: ThemeProvider.border })
                    .padding({ left: 12, right: 12 })
                    .placeholderColor(COLOR_TEXT_TERTIARY)
                    .onChange((value: string) => {
                      this.customModel = value
                    })
                    .onSubmit(async () => {
                      if (this.customModel.trim()) {
                        this.selectedModel = this.customModel.trim()
                        AIService.setModel(this.selectedModel)
                        await StorageService.setPreference('api_model', this.selectedModel)
                        HapticService.light()
                      }
                    })

                  Button({ type: ButtonType.Circle }) {
                    Text('✓').fontSize(14).fontColor('#FFFFFF')
                  }
                    .width(44).height(44)
                    .backgroundColor(COLOR_PRIMARY)
                    .margin({ left: 8 })
                    .onClick(async () => {
                      if (this.customModel.trim()) {
                        this.selectedModel = this.customModel.trim()
                        AIService.setModel(this.selectedModel)
                        await StorageService.setPreference('api_model', this.selectedModel)
                        HapticService.success()
                      }
                    })
                }
                .width('100%')
                .margin({ top: 4 })
              }

              // 当前选中提示
              Text(`当前使用: ${this.selectedModel}`)
                .fontSize(11)
                .fontColor(COLOR_TEXT_TERTIARY)
                .margin({ top: 8 })
            }
            .margin({ bottom: 20 })

            // 测试连接按钮
            Button() {
              Row() {
                if (this.connectionStatus === 1) {
                  LoadingProgress().width(16).height(16).color('#FFFFFF').margin({ right: 8 })
                }
                Text(
                  this.connectionStatus === 1 ? '测试中...' :
                  this.connectionStatus === 2 ? `${ICON_SUCCESS} 连接成功` :
                  this.connectionStatus === 3 ? `${ICON_ERROR} 连接失败` : '⚡ 测试连接'
                )
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(
                    this.connectionStatus === 0 ? COLOR_PRIMARY : '#FFFFFF'
                  )
              }
            }
            .width('100%')
            .height(48)
            .linearGradient(
              this.connectionStatus === 0 ? undefined :
              this.connectionStatus === 1 ? {
                angle: 135,
                colors: [['#6366F1', 0], ['#8B5CF6', 1]]
              } : undefined
            )
            .backgroundColor(
              this.connectionStatus === 0 ? ThemeProvider.brandLight :
              this.connectionStatus === 1 ? undefined :
              this.connectionStatus === 2 ? ThemeProvider.success :
              ThemeProvider.danger
            )
            .borderRadius(24)
            .border({
              width: this.connectionStatus === 0 ? 1.5 : 0,
              color: this.connectionStatus === 0 ? COLOR_PRIMARY + '30' :
                this.connectionStatus === 2 ? ThemeProvider.success + '30' :
                this.connectionStatus === 3 ? ThemeProvider.danger + '30' : 'transparent'
            })
            .shadow(this.connectionStatus === 1
              ? { radius: 14, color: '#6366F135', offsetX: 0, offsetY: 6 }
              : { radius: 0, color: '#00000000', offsetX: 0, offsetY: 0 })
            .enabled(this.apiKey.trim().length > 0 && this.connectionStatus !== 1)
            .onClick(() => { this.testConnection() })

            if (this.connectionMessage) {
              Text(this.connectionMessage)
                .fontSize(12)
                .fontColor(this.connectionStatus === 2 ? ThemeProvider.success : ThemeProvider.danger)
                .margin({ top: 10 })
                .textAlign(TextAlign.Center)
            }

            // 状态指示（带呼吸脉冲）
            Row() {
              Circle({ width: 9, height: 9 })
                .fill(this.apiKey.trim() ? ThemeProvider.success : ThemeProvider.textTertiary)
                .margin({ right: 6 })
                .scale({ x: this.apiKey.trim() ? 1 + Math.sin(this.statusPulse) * 0.25 : 1, y: this.apiKey.trim() ? 1 + Math.sin(this.statusPulse) * 0.25 : 1 })
              Text(this.apiKey.trim() ? `${ICON_DOT_FILLED} 已配置` : `${ICON_WARNING} 未配置 API Key`)
                .fontSize(11)
                .fontColor(this.apiKey.trim() ? COLOR_SUCCESS : COLOR_WARNING)
            }
            .margin({ top: 12 })
            .width('100%')
            .justifyContent(FlexAlign.Center)
          }
          .width('100%')
          .padding(20)
          .backgroundColor(ThemeProvider.cardPremiumBg)
          .borderRadius(RADIUS_LG)
          .shadow(SHADOW_CARD_PREMIUM)
          .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
          .margin({ left: 16, right: 16, bottom: 12 })
          .opacity(this.section1Opacity)

          // ── 外观 ──
          Column() {
            Row() {
              Column()
                .width(3).height(22)
                .borderRadius(2)
                .linearGradient({
                  angle: 180,
                  colors: [['#8B5CF6', 0], ['#C4B5FD', 1]]
                })
                .margin({ right: 10 })
              Text(`${ICON_SETTINGS} 外观设置`)
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT_PRIMARY)
                .layoutWeight(1)
            }
            .width('100%')
            .margin({ bottom: 16 })

            Row() {
              Column() {
                Text('暗色模式')
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(COLOR_TEXT_PRIMARY)
                Text('切换应用的明暗主题')
                  .fontSize(11)
                  .fontColor(COLOR_TEXT_TERTIARY)
                  .margin({ top: 3 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Toggle({ type: ToggleType.Switch, isOn: this.isDark })
                .selectedColor(COLOR_PRIMARY)
                .onChange(async (isOn: boolean) => {
                  this.isDark = isOn
                  ThemeProvider.setDark(isOn)
                  await StorageService.setPreference('dark_mode', isOn ? '1' : '0')
                  HapticService.light()
                })
            }
            .width('100%')
          }
          .width('100%')
          .padding(20)
          .backgroundColor(ThemeProvider.cardPremiumBg)
          .borderRadius(RADIUS_LG)
          .shadow(SHADOW_CARD_PREMIUM)
          .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
          .margin({ left: 16, right: 16, bottom: 12 })
          .opacity(this.section2Opacity)

          // ── 复习设置 ──
          Column() {
            Row() {
              Column()
                .width(3).height(22)
                .borderRadius(2)
                .linearGradient({
                  angle: 180,
                  colors: [['#F97316', 0], ['#FBBF24', 1]]
                })
                .margin({ right: 10 })
              Text('◷ 复习设置')
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT_PRIMARY)
                .layoutWeight(1)
            }
            .width('100%')
            .margin({ bottom: 16 })

            Row() {
              Column() {
                Text('每日复习提醒')
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(COLOR_TEXT_PRIMARY)
                Text('每天早9点提醒待复习的闪卡')
                  .fontSize(11)
                  .fontColor(COLOR_TEXT_TERTIARY)
                  .margin({ top: 3 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Toggle({ type: ToggleType.Switch, isOn: true })
                .selectedColor(COLOR_PRIMARY)
                .onChange(async (isOn: boolean) => {
                  const settings = await import('../service/NotificationService')
                  const ns = settings.NotificationService
                  const current = await ns.getSettings()
                  current.enabled = isOn
                  await ns.saveSettings(current)
                  HapticService.light()
                })
            }
            .width('100%')
            .margin({ bottom: 10 })

            Text('闪卡每日新卡上限：20 张')
              .fontSize(12)
              .fontColor(COLOR_TEXT_TERTIARY)
          }
          .width('100%')
          .padding(20)
          .backgroundColor(ThemeProvider.cardPremiumBg)
          .borderRadius(RADIUS_LG)
          .shadow(SHADOW_CARD_PREMIUM)
          .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
          .margin({ left: 16, right: 16, bottom: 12 })
          .opacity(this.section3Opacity)

          // ── 关于 ──
          Column() {
            Row() {
              Column()
                .width(3).height(22)
                .borderRadius(2)
                .linearGradient({
                  angle: 180,
                  colors: [['#10B981', 0], ['#6EE7B7', 1]]
                })
                .margin({ right: 10 })
              Text(`${ICON_INFO} 关于 MindForge`)
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT_PRIMARY)
                .layoutWeight(1)
            }
            .width('100%')
            .margin({ bottom: 12 })

            Row() {
              Text('版本')
                .fontSize(13).fontColor(COLOR_TEXT_SECONDARY)
              Blank()
              Text('v3.0.0').fontSize(13).fontWeight(FontWeight.Medium).fontColor(COLOR_TEXT_PRIMARY)
            }
            .width('100%').padding({ top: 4, bottom: 4 })
            Row() {
              Text('三问学习法引擎')
                .fontSize(13).fontColor(COLOR_TEXT_SECONDARY)
              Blank()
              Text('AI-Powered').fontSize(13).fontWeight(FontWeight.Medium).fontColor(COLOR_PRIMARY)
            }
            .width('100%').padding({ top: 4, bottom: 4 })
            Row() {
              Text('技术支持')
                .fontSize(13).fontColor(COLOR_TEXT_SECONDARY)
              Blank()
              Text('HarmonyOS ArkTS').fontSize(13).fontColor(COLOR_TEXT_PRIMARY)
            }
            .width('100%').padding({ top: 4, bottom: 4 })
          }
          .width('100%')
          .padding(20)
          .backgroundColor(ThemeProvider.cardPremiumBg)
          .borderRadius(RADIUS_LG)
          .shadow(SHADOW_CARD_PREMIUM)
          .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
          .margin({ left: 16, right: 16, bottom: 30 })
          .opacity(this.section4Opacity)
        }
        .padding({ top: 10 })
        .opacity(this.entranceOpacity)
        .scale({ x: this.entranceScale, y: this.entranceScale })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .opacity(this.entranceOpacity)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ThemeProvider.bg)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  buildInputSection(label: string, placeholder: string, value: string, onChange: (val: string) => void) {
    Column() {
      Text(label)
        .fontSize(12)
        .fontWeight(FontWeight.Medium)
        .fontColor(COLOR_TEXT_SECONDARY)
        .margin({ bottom: 8 })
      TextInput({ placeholder: placeholder, text: value })
        .fontSize(13)
        .width('100%')
        .height(44)
        .backgroundColor(ThemeProvider.inputBg)
        .borderRadius(RADIUS_MD)
        .border({ width: 1, color: ThemeProvider.border })
        .padding({ left: 12, right: 12 })
        .placeholderColor(COLOR_TEXT_TERTIARY)
        .onChange(onChange)
    }
    .margin({ bottom: 16 })
  }

  private async testConnection(): Promise<void> {
    this.connectionStatus = 1
    this.connectionMessage = ''
    HapticService.light()

    try {
      const result = await AIService.testConnection()
      this.connectionStatus = result.success ? 2 : 3
      this.connectionMessage = result.message
      if (result.success) HapticService.success()
      else HapticService.warning()
    } catch (_e) {
      this.connectionStatus = 3
      this.connectionMessage = '网络连接失败，请检查网络设置和API配置'
      HapticService.warning()
    }
  }
}
