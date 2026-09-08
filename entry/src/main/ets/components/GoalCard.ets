import { LearningGoal, Milestone, LearningPlanModel } from '../model/LearningPlan'
import {
  COLOR_SURFACE, COLOR_TEXT_PRIMARY, COLOR_TEXT_SECONDARY, COLOR_TEXT_TERTIARY,
  COLOR_PRIMARY, SHADOW_MD, SHADOW_SM, SHADOW_CARD_PREMIUM, GRADIENT_ACCENT_PRIMARY,
  RADIUS_LG, RADIUS_XL, RADIUS_MD
} from '../common/constants'
import { ThemeProvider } from '../common/ThemeProvider'
import { ICON_TARGET, ICON_CHECK, ICON_CLOCK, ICON_STAR } from '../common/Icons'
import { formatDate } from '../common/utils'

@Component
export struct GoalCard {
  @Prop goal: LearningGoal = LearningPlanModel.createGoal('', '', 0)
  onCardClick?: () => void
  onMilestoneToggle?: (milestone: Milestone) => void

  build() {
    Stack() {
      Column() {
        Row() {
          Column() {
            Text(this.goal.title)
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_TEXT_PRIMARY)
              .maxLines(1)
            Text(this.goal.description || `目标截止 ${formatDate(this.goal.targetDate)}`)
              .fontSize(11)
              .fontColor(COLOR_TEXT_TERTIARY)
              .margin({ top: 3 })
              .maxLines(1)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Text(`${this.goal.progress}%`)
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_PRIMARY)
            .fontFamily('monospace')
        }
        .width('100%')
        .margin({ bottom: 10 })

        // 进度条
        Progress({
          value: this.goal.progress,
          total: 100,
          type: ProgressType.Linear
        })
          .width('100%')
          .height(6)
          .color(COLOR_PRIMARY)
          .backgroundColor(ThemeProvider.isDark ? '#334155' : '#E0E7FF')
          .borderRadius(3)
          .margin({ bottom: 10 })

        if (this.goal.milestones.length > 0) {
          Column() {
            ForEach(this.goal.milestones.slice(0, 3), (ms: Milestone) => {
              Row() {
                Text(ms.isCompleted ? ICON_CHECK : '○')
                  .fontSize(14)
                  .fontColor(ms.isCompleted ? '#10B981' : '#D1D5DB')
                  .width(24)
                Text(ms.title)
                  .fontSize(12)
                  .fontColor(ms.isCompleted ? COLOR_TEXT_TERTIARY : COLOR_TEXT_SECONDARY)
                  .layoutWeight(1)
                  .maxLines(1)
                  .decoration({ type: ms.isCompleted ? TextDecorationType.LineThrough : TextDecorationType.None })
                if (!ms.isCompleted) {
                  Text(`${ICON_CLOCK} ${formatDate(ms.dueDate)}`)
                    .fontSize(10)
                    .fontColor(LearningPlanModel.isOverdue(ms) ? '#EF4444' : COLOR_TEXT_TERTIARY)
                    .margin({ left: 6 })
                }
              }
              .width('100%')
              .padding({ top: 5, bottom: 5 })
              .onClick(() => {
                if (this.onMilestoneToggle) {
                  this.onMilestoneToggle(ms)
                }
              })
            })
          }
          .width('100%')
          .margin({ top: 4 })
        }

        if (this.goal.milestones.length > 3) {
          Text(`还有 ${this.goal.milestones.length - 3} 个里程碑...`)
            .fontSize(11)
            .fontColor(COLOR_TEXT_TERTIARY)
            .margin({ top: 6 })
        }
      }
      .width('100%')
      .padding(16)
      .backgroundColor(ThemeProvider.cardPremiumBg)
      .borderRadius(RADIUS_LG)
      .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })

      // 顶部渐变色带
      Column()
        .width('100%')
        .height(3)
        .linearGradient({
          angle: 90,
          colors: [[GRADIENT_ACCENT_PRIMARY[0], 0], [GRADIENT_ACCENT_PRIMARY[1], 1]]
        })
        .borderRadius({ topLeft: RADIUS_LG, topRight: RADIUS_LG })
        .position({ x: 0, y: 0 })
    }
    .width('100%')
    .shadow(SHADOW_CARD_PREMIUM)
    .onClick(() => {
      if (this.onCardClick) {
        this.onCardClick()
      }
    })
  }
}
