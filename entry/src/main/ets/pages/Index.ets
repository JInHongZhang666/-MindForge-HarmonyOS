import { router } from '@kit.ArkUI'
import { StorageService } from '../service/StorageService'
import { ThemeProvider } from '../common/ThemeProvider'
import {
  GRADIENT_DECOR_BRAND, GRADIENT_DECOR_DARK_BRAND,
  DECOR_ORB_SIZE_LG, DECOR_ORB_SIZE_MD,
  DURATION_NORMAL, CURVE_SPRING, SHADOW_BTN_GLOW
} from '../common/constants'

@Entry
@Component
struct Index {
  @State titleOpacity: number = 0
  @State titleScale: number = 0.8
  @State logoScale: number = 0.9
  @State logoOpacity: number = 0

  async aboutToAppear(): Promise<void> {
    const ctx = getContext(this)
    await StorageService.init(ctx)

    // 弹性入场动画
    setTimeout(() => {
      animateTo({ duration: 500, curve: CURVE_SPRING }, () => {
        this.logoOpacity = 1
        this.logoScale = 1
      })
    }, 50)
    setTimeout(() => {
      animateTo({ duration: 600, curve: CURVE_SPRING }, () => {
        this.titleOpacity = 1
        this.titleScale = 1
      })
    }, 200)

    // 路由跳转
    setTimeout(async () => {
      const onboardingDone = await StorageService.getPreference('onboarding_done', '0')
      if (onboardingDone === '1') {
        const isLoggedIn = await StorageService.isUserLoggedIn()
        if (isLoggedIn) {
          router.replaceUrl({ url: 'pages/MainPage' })
        } else {
          router.replaceUrl({ url: 'pages/LoginPage' })
        }
      } else {
        router.replaceUrl({ url: 'pages/OnboardingPage' })
      }
    }, 1200)
  }

  build() {
    Stack() {
      // 装饰光晕球
      Column()
        .width(DECOR_ORB_SIZE_LG)
        .height(DECOR_ORB_SIZE_LG)
        .borderRadius(DECOR_ORB_SIZE_LG / 2)
        .linearGradient({
          angle: 135,
          colors: ThemeProvider.isDark
            ? [[GRADIENT_DECOR_DARK_BRAND[0], 0], [GRADIENT_DECOR_DARK_BRAND[1], 1]]
            : [[GRADIENT_DECOR_BRAND[0], 0], [GRADIENT_DECOR_BRAND[1], 1]]
        })
        .opacity(0.15)
        .blur(35)
        .position({ x: '-10%', y: '-10%' })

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
        .opacity(0.1)
        .blur(30)
        .position({ x: '65%', y: '60%' })

      Column()
        .width(60).height(60)
        .borderRadius(30)
        .linearGradient({
          angle: 135,
          colors: [['#6366F1', 0], ['#A78BFA', 1]]
        })
        .opacity(0.1)
        .blur(12)
        .position({ x: '70%', y: '25%' })

      // 主内容
      Column() {
        Stack() {
          // 发光背景环
          Column()
            .width(100)
            .height(100)
            .borderRadius(50)
            .linearGradient({
              angle: 135,
              colors: [['#6366F1', 0], ['#EC4899', 1]]
            })
            .opacity(0.15)
            .blur(15)
            .shadow(SHADOW_BTN_GLOW)

          Text('⬡')
            .fontSize(36)
            .fontColor('#6366F1')
        }
        .scale({ x: this.logoScale, y: this.logoScale })
        .opacity(this.logoOpacity)
        .margin({ bottom: 16 })

        Text('MindForge')
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor('#6366F1')
          .opacity(this.titleOpacity)
          .scale({ x: this.titleScale, y: this.titleScale })

        Text('AI 时代 · 三问高效学习')
          .fontSize(12)
          .fontColor(ThemeProvider.textTertiary)
          .opacity(this.titleOpacity * 0.7)
          .margin({ top: 6 })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ThemeProvider.bg)
  }
}
