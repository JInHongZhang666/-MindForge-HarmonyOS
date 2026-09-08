import { router } from '@kit.ArkUI'
import {
  COLOR_Q1, COLOR_Q2, COLOR_Q3, COLOR_TEXT_PRIMARY, COLOR_TEXT_SECONDARY,
  COLOR_TEXT_TERTIARY, Q_ICONS, Q_LABELS, RADIUS_2XL, RADIUS_3XL, RADIUS_XL,
  SHADOW_SM, SHADOW_MD, SHADOW_BTN_GLOW,
  GRADIENT_DECOR_Q1, GRADIENT_DECOR_Q2, GRADIENT_DECOR_Q3,
  GRADIENT_DECOR_BRAND, GRADIENT_DECOR_DARK_Q1, GRADIENT_DECOR_DARK_Q2,
  GRADIENT_DECOR_DARK_Q3, GRADIENT_DECOR_DARK_BRAND,
  DECOR_ORB_SIZE_LG, DECOR_ORB_SIZE_MD,
  DURATION_NORMAL, CURVE_SPRING, BACKDROP_BLUR_MD
} from '../common/constants'
import { ThemeProvider } from '../common/ThemeProvider'
import { StorageService } from '../service/StorageService'

interface StepData {
  icon: string
  color: string
  bgColor: string
  title: string
  subtitle: string
  description: string
}

interface ShadowOptions {
  radius: number
  color: string
  offsetX: number
  offsetY: number
}

@Entry
@Component
struct OnboardingPage {
  @StorageProp('mindforge_dark_mode') isDark: boolean = false
  @State currentStep: number = 0
  @State contentOpacity: number = 1
  @State contentTranslate: number = 0

  private steps: StepData[] = [
    {
      icon: '◇',
      color: COLOR_Q1,
      bgColor: '#EEF2FF',
      title: 'AI时代的高效学习法',
      subtitle: '三问学习框架',
      description: '基于认知科学原理设计的三步学习路径，帮助你在AI时代快速掌握任何领域的核心知识，培养批判性思维和创新能力。'
    },
    {
      icon: Q_ICONS[0],
      color: COLOR_Q1,
      bgColor: '#EEF2FF',
      title: Q_LABELS[0],
      subtitle: '构建知识框架',
      description: 'AI自动分析学习资料，构建可视化的知识图谱，帮你建立学科的底层认知框架。理解核心概念之间的逻辑关系。'
    },
    {
      icon: Q_ICONS[1],
      color: COLOR_Q2,
      bgColor: '#FFF7ED',
      title: Q_LABELS[1],
      subtitle: '培养批判性思维',
      description: 'AI挖掘领域内的核心学术争议和方法论分歧，通过正反观点对比，培养你的批判性思维与多角度分析能力。'
    },
    {
      icon: Q_ICONS[2],
      color: COLOR_Q3,
      bgColor: '#ECFDF5',
      title: Q_LABELS[2],
      subtitle: '检验学习成果',
      description: '基于布鲁姆认知层级理论，从记忆到创造六个维度全面检验你的学习成果。AI精准评分并提供个性化改进建议。'
    }
  ]

  build() {
    Stack() {
      // 装饰光晕球
      Column()
        .width(DECOR_ORB_SIZE_LG)
        .height(DECOR_ORB_SIZE_LG)
        .borderRadius(DECOR_ORB_SIZE_LG / 2)
        .linearGradient({ angle: 135, colors: this.getDecorGradient() })
        .opacity(0.12)
        .blur(40)
        .position({ x: '-10%', y: '-5%' })

      Column()
        .width(DECOR_ORB_SIZE_MD)
        .height(DECOR_ORB_SIZE_MD)
        .borderRadius(DECOR_ORB_SIZE_MD / 2)
        .linearGradient({ angle: 225, colors: this.getDecorGradient() })
        .opacity(0.08)
        .blur(30)
        .position({ x: '70%', y: '65%' })

      Column() {
        // 跳过按钮（玻璃态）
        Row() {
          Blank()
          Text('跳过')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(ThemeProvider.textSecondary)
            .padding({ left: 20, right: 20, top: 10, bottom: 10 })
            .backgroundColor(ThemeProvider.glassBgSubtle)
            .backdropBlur(BACKDROP_BLUR_MD)
            .borderRadius(RADIUS_3XL)
            .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
            .onClick(() => { this.finishOnboarding() })
        }
        .width('100%')
        .padding({ right: 16, top: 16 })

        // 步骤内容区
        Column() {
          // 大图标
          Stack() {
            Column()
              .width(100)
              .height(100)
              .borderRadius(50)
              .backgroundColor(this.getStepBgColor(this.currentStep))
              .backdropBlur(10)
              .border({ width: 0.5, color: this.steps[this.currentStep].color + '30' })
              .shadow({
                radius: 30,
                color: this.steps[this.currentStep].color + '30',
                offsetX: 0,
                offsetY: 10
              })
            Text(this.steps[this.currentStep].icon)
              .fontSize(44)
          }
          .margin({ bottom: 32 })
          .opacity(this.contentOpacity)
          .translate({ x: this.contentTranslate })

          // 标签
          Text(this.steps[this.currentStep].subtitle)
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.steps[this.currentStep].color)
            .padding({ left: 16, right: 16, top: 6, bottom: 6 })
            .backgroundColor(this.getStepBgColor(this.currentStep))
            .borderRadius(RADIUS_2XL)
            .margin({ bottom: 16 })
            .opacity(this.contentOpacity)
            .translate({ x: this.contentTranslate })

          // 标题
          Text(this.steps[this.currentStep].title)
            .fontSize(26)
            .fontWeight(FontWeight.Bold)
            .fontColor(ThemeProvider.textPrimary)
            .textAlign(TextAlign.Center)
            .margin({ bottom: 12 })
            .opacity(this.contentOpacity)
            .translate({ x: this.contentTranslate })

          // 描述
          Text(this.steps[this.currentStep].description)
            .fontSize(15)
            .fontColor(ThemeProvider.textSecondary)
            .textAlign(TextAlign.Center)
            .lineHeight(24)
            .padding({ left: 32, right: 32 })
            .opacity(this.contentOpacity)
            .translate({ x: this.contentTranslate })
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)

        // 底部指示器和按钮
        Column() {
          // 步骤指示器
          Row({ space: 10 }) {
            ForEach([0, 1, 2, 3], (i: number) => {
              Circle({ width: 10, height: 10 })
                .fill(i === this.currentStep ? this.steps[i].color : ThemeProvider.border)
                .shadow(
                  i === this.currentStep
                    ? { radius: 6, color: this.steps[i].color + '40', offsetX: 0, offsetY: 2 } as ShadowOptions
                    : { radius: 0, color: '#00000000', offsetX: 0, offsetY: 0 } as ShadowOptions
                )
                .animation({ duration: DURATION_NORMAL, curve: CURVE_SPRING })
            })
          }
          .justifyContent(FlexAlign.Center)
          .margin({ bottom: 24 })

          // 按钮
          Button() {
            Text(this.currentStep < 3 ? '下一步' : '开始学习')
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor('#FFFFFF')
          }
          .width('86%')
          .height(54)
          .linearGradient({
            angle: 135,
            colors: [[this.steps[this.currentStep].color, 0], [this.steps[this.currentStep].color + 'E0', 1]]
          })
          .borderRadius(RADIUS_3XL)
          .shadow(SHADOW_BTN_GLOW)
          .margin({ bottom: 12 })
          .onClick(() => {
            if (this.currentStep < 3) {
              this.animateStepTransition(() => { this.currentStep++ })
            } else {
              this.finishOnboarding()
            }
          })

          // 返回上一步
          if (this.currentStep > 0) {
            Text('← 返回上一步')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(ThemeProvider.textSecondary)
              .padding({ top: 8, bottom: 30, left: 20, right: 20 })
              .onClick(() => {
                this.animateStepTransition(() => { this.currentStep-- })
              })
          } else {
            Column().height(55)
          }
        }
        .width('100%')
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ThemeProvider.bg)
  }

  private getStepBgColor(index: number): string {
    const lightColors: string[] = ['#EEF2FF', '#EEF2FF', '#FFF7ED', '#ECFDF5']
    const darkColors: string[] = ['#1E1B4B', '#1E1B4B', '#431407', '#022C22']
    return ThemeProvider.isDark ? darkColors[index] : lightColors[index]
  }

  private getDecorGradient(): [string, number][] {
    if (ThemeProvider.isDark) {
      const g = this.currentStep === 0 ? GRADIENT_DECOR_DARK_BRAND :
        this.currentStep === 1 ? GRADIENT_DECOR_DARK_Q1 :
        this.currentStep === 2 ? GRADIENT_DECOR_DARK_Q2 : GRADIENT_DECOR_DARK_Q3
      return [[g[0], 0], [g[1], 1]]
    }
    const g = this.currentStep === 0 ? GRADIENT_DECOR_BRAND :
      this.currentStep === 1 ? GRADIENT_DECOR_Q1 :
      this.currentStep === 2 ? GRADIENT_DECOR_Q2 : GRADIENT_DECOR_Q3
    return [[g[0], 0], [g[1], 1]]
  }

  private animateStepTransition(onComplete: () => void): void {
    this.contentOpacity = 0
    this.contentTranslate = -30
    setTimeout(() => {
      onComplete()
      this.contentTranslate = 30
      setTimeout(() => {
        animateTo({ duration: DURATION_NORMAL, curve: CURVE_SPRING }, () => {
          this.contentOpacity = 1
          this.contentTranslate = 0
        })
      }, 50)
    }, 200)
  }

  private async finishOnboarding(): Promise<void> {
    const ctx = getContext(this)
    await StorageService.init(ctx)
    await StorageService.setPreference('onboarding_done', '1')
    router.replaceUrl({ url: 'pages/LoginPage' })
  }
}
