import {
  COLOR_FOCUS, COLOR_BREAK, COLOR_TEXT_PRIMARY,
  COLOR_TEXT_SECONDARY, COLOR_TEXT_TERTIARY, RADIUS_2XL,
  SHADOW_MD, SHADOW_LG, BACKDROP_BLUR_MD, GLASS_BORDER_STRONG,
  DECOR_ORB_SIZE_MD
} from '../common/constants'
import { ThemeProvider } from '../common/ThemeProvider'
import { HapticService } from '../service/HapticService'

@CustomDialog
export struct FocusCompleteDialog {
  controller: CustomDialogController
  isFocusMode: boolean = true
  sessionCount: number = 0
  courseTitle: string = ''
  onStartBreak?: () => void
  onStartNextFocus?: () => void
  onDismiss?: () => void

  aboutToAppear(): void {
    HapticService.success()
  }

  build() {
    Column() {
      Column() {
        // 图标
        Text(this.isFocusMode ? '🎯' : '☕')
          .fontSize(52)
          .margin({ top: 20, bottom: 12 })

        Text(this.isFocusMode ? '专注完成!' : '休息时间到!')
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor(ThemeProvider.textPrimary)
          .margin({ bottom: 8 })

        if (this.courseTitle) {
          Text(`课程: ${this.courseTitle}`)
            .fontSize(13)
            .fontColor(COLOR_TEXT_TERTIARY)
            .margin({ bottom: 4 })
        }

        if (this.sessionCount > 0) {
          Text(`今日已完成 ${this.sessionCount} 次专注`)
            .fontSize(13)
            .fontColor(COLOR_TEXT_SECONDARY)
            .margin({ bottom: 20 })
        }

        Text(this.isFocusMode
          ? '专注是塑造大脑的过程，休息一下再继续吧。'
          : '精力已恢复，准备开始新一轮的专注吧！')
          .fontSize(12)
          .fontColor(COLOR_TEXT_TERTIARY)
          .textAlign(TextAlign.Center)
          .padding({ left: 16, right: 16 })
          .margin({ bottom: 24 })

        // 操作按钮
        if (this.isFocusMode) {
          Row({ space: 12 }) {
            Button() {
              Text('关闭')
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor(COLOR_TEXT_SECONDARY)
            }
            .height(44)
            .layoutWeight(1)
            .backgroundColor(ThemeProvider.bgAlt)
            .borderRadius(22)
            .onClick(() => {
              this.controller.close()
              if (this.onDismiss) {
                this.onDismiss()
              }
            })

            Button() {
              Text('休息一下')
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor('#FFFFFF')
            }
            .height(44)
            .layoutWeight(1)
            .linearGradient({
              angle: 135,
              colors: [['#10B981', 0], ['#34D399', 1]]
            })
            .borderRadius(22)
            .shadow({ radius: 12, color: '#10B98130', offsetX: 0, offsetY: 4 })
            .onClick(() => {
              this.controller.close()
              if (this.onStartBreak) {
                this.onStartBreak()
              }
            })
          }
          .width('100%')
          .padding({ left: 12, right: 12 })
        } else {
          Row({ space: 12 }) {
            Button() {
              Text('关闭')
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor(COLOR_TEXT_SECONDARY)
            }
            .height(44)
            .layoutWeight(1)
            .backgroundColor(ThemeProvider.bgAlt)
            .borderRadius(22)
            .onClick(() => {
              this.controller.close()
              if (this.onDismiss) {
                this.onDismiss()
              }
            })

            Button() {
              Text('开始专注')
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor('#FFFFFF')
            }
            .height(44)
            .layoutWeight(1)
            .linearGradient({
              angle: 135,
              colors: [['#6366F1', 0], ['#8B5CF6', 1]]
            })
            .borderRadius(22)
            .shadow({ radius: 12, color: '#6366F130', offsetX: 0, offsetY: 4 })
            .onClick(() => {
              this.controller.close()
              if (this.onStartNextFocus) {
                this.onStartNextFocus()
              }
            })
          }
          .width('100%')
          .padding({ left: 12, right: 12 })
        }
      }
      .width('100%')
      .padding({ left: 20, right: 20, bottom: 20 })
      .backgroundColor(ThemeProvider.glassBgStrong)
      .backdropBlur(BACKDROP_BLUR_MD)
      .borderRadius(RADIUS_2XL)
      .shadow(SHADOW_LG)
      .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor(ThemeProvider.overlayColor)
  }
}
