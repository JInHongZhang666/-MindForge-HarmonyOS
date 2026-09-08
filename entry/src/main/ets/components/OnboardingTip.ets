import {
  COLOR_PRIMARY, COLOR_PRIMARY_LIGHT, COLOR_TEXT_PRIMARY,
  COLOR_TEXT_SECONDARY, RADIUS_LG, SHADOW_MD, DURATION_NORMAL, BACKDROP_BLUR_MD,
  SPACE_3, SPACE_4, ICON_SIZE_MD
} from '../common/constants'
import { ThemeProvider } from '../common/ThemeProvider'
import { ICON_BULB } from '../common/Icons'

@Component
export struct OnboardingTip {
  @Prop message: string = ''
  @Prop icon: string = ICON_BULB
  @Prop autoDismissMs: number = 3000
  @Prop visible: boolean = true
  onDismiss: () => void = () => {}

  private timerId: number = 0

  aboutToAppear(): void {
    if (this.autoDismissMs > 0) {
      this.timerId = setTimeout(() => {
        this.visible = false
        this.onDismiss()
      }, this.autoDismissMs)
    }
  }

  aboutToDisappear(): void {
    if (this.timerId) {
      clearTimeout(this.timerId)
      this.timerId = 0
    }
  }

  build() {
    if (this.visible) {
      Row() {
        Text(this.icon)
          .fontSize(ICON_SIZE_MD)
          .margin({ right: SPACE_3 })

        Text(this.message)
          .fontSize(13)
          .fontColor(ThemeProvider.textPrimary)
          .lineHeight(20)
          .layoutWeight(1)

        Text('✕')
          .fontSize(14)
          .fontColor(ThemeProvider.textTertiary)
          .padding({ left: SPACE_3 })
          .onClick(() => {
            if (this.timerId) {
              clearTimeout(this.timerId)
              this.timerId = 0
            }
            this.visible = false
            this.onDismiss()
          })
      }
      .width('100%')
      .padding({ left: SPACE_4, right: SPACE_4, top: 10, bottom: 10 })
      .backgroundColor(ThemeProvider.glassBgStrong)
      .backdropBlur(BACKDROP_BLUR_MD)
      .borderRadius(RADIUS_LG)
      .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
      .shadow(SHADOW_MD)
      .transition(TransitionEffect.OPACITY.animation({ duration: DURATION_NORMAL }))
    }
  }
}
