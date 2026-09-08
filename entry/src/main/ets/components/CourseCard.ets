import {
  COLOR_Q1, COLOR_Q2, COLOR_Q3, COLOR_SURFACE, COLOR_TEXT_PRIMARY,
  COLOR_TEXT_SECONDARY, COLOR_TEXT_TERTIARY, COLOR_BORDER,
  SHADOW_MD, SHADOW_LG, SHADOW_GLOW_Q1, SHADOW_GLOW_Q2, SHADOW_GLOW_Q3,
  SHADOW_CARD_PREMIUM, SHADOW_CARD_RAISED,
  Q_LABELS, Q_NUMBERS, Q_ICONS, COURSE_STATUS, RADIUS_2XL, RADIUS_XL, RADIUS_LG, SPACE_3, SPACE_4,
  COLOR_DANGER, GRADIENT_ACCENT_Q1, GRADIENT_ACCENT_Q2, GRADIENT_ACCENT_Q3,
  CARD_HOVER_SCALE, DURATION_NORMAL
} from '../common/constants'
import { ThemeProvider } from '../common/ThemeProvider'
import { curves } from '@kit.ArkUI'
import { formatDate } from '../common/utils'
import { ICON_UPLOAD, ICON_ARCHIVE, ICON_DELETE, ICON_AI, ICON_BOOK, ICON_KNOWLEDGE } from '../common/Icons'

@Component
export struct CourseCard {
  @Prop title: string = ''
  @Prop keywords: string[] = []
  @Prop progress: number = 0
  @Prop status: number = 0
  @Prop currentQ: number = 0
  @Prop lastAccessedAt: number = 0
  @Prop animationDelay: number = 0
  onCardClick?: () => void
  onDelete?: () => void
  onArchive?: () => void
  onUpload?: () => void
  @State showMenu: boolean = false
  @State pressedScale: number = 1.0
  @State isHovered: boolean = false
  @State entranceOpacity: number = 0
  @State entranceTranslateY: number = 30

  aboutToAppear(): void {
    setTimeout(() => {
      animateTo({ duration: 400, curve: curves.cubicBezierCurve(0.16, 1, 0.3, 1) }, () => {
        this.entranceOpacity = 1
        this.entranceTranslateY = 0
      })
    }, this.animationDelay)
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column() {
        // 顶部渐变区域
        Column() {
          Row() {
            // 域名图标
            Stack() {
              Column()
                .width(44)
                .height(44)
                .borderRadius(RADIUS_XL)
                .backgroundColor('#FFFFFF20')
                .backdropBlur(10)
              Text(this.domainIcon())
                .fontSize(22)
            }

            Blank()

            // 进度圆环
            Stack() {
              Progress({
                value: this.progress,
                total: 100,
                type: ProgressType.Ring
              })
                .width(44)
                .height(44)
                .color('#FFFFFF')
                .backgroundColor('#FFFFFF20')
                .style({ strokeWidth: 4, scaleCount: 0, scaleWidth: 0 })
              Text(`${this.progress}%`)
                .fontSize(10)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FFFFFF')
            }
          }
          .width('100%')

          // 标题
          Text(this.title)
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .margin({ top: 16 })
            .lineHeight(26)
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 20, bottom: 22 })
        .borderRadius({ topLeft: RADIUS_2XL, topRight: RADIUS_2XL, bottomLeft: 0, bottomRight: 0 })
        .linearGradient({
          angle: 225,
          colors: [
            [this.gradientColor()[0], 0],
            [this.gradientColor()[1], 1]
          ]
        })

        // 底部信息区
        Column() {
          // 顶部渐变色带
          Row()
            .width('100%')
            .height(3)
            .linearGradient({
              angle: 90,
              colors: [[this.getAccentColor(), 0], [this.getAccentColor() + 'CC', 1]]
            })
            .position({ x: 0, y: 0 })

          // 关键词标签
          if (this.keywords.length > 0) {
            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(this.keywords.slice(0, 3), (kw: string, i: number) => {
                Text(kw)
                  .fontSize(11)
                  .fontColor(this.getQColor())
                  .fontWeight(FontWeight.Medium)
                  .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                  .backgroundColor(this.getQColor() + '15')
                  .borderRadius(RADIUS_LG)
                  .margin({ right: i < 2 ? 8 : 0, bottom: 6 })
              })
            }
            .width('100%')
            .margin({ bottom: 12 })
          }

          // 分隔线
          Divider()
            .height(1)
            .color(ThemeProvider.divider)
            .margin({ bottom: 12 })

          // 底部行
          Row() {
            Row() {
              Circle({ width: 8, height: 8 })
                .fill(this.getQColor())
                .shadow({ radius: 4, color: this.getQColor() + '40', offsetX: 0, offsetY: 2 })
              Text(`${Q_ICONS[this.currentQ] ?? ''} ${Q_NUMBERS[this.currentQ] ?? ''}`)
                .fontSize(12)
                .fontColor(COLOR_TEXT_SECONDARY)
                .fontWeight(FontWeight.Medium)
                .margin({ left: 6 })
                .maxLines(1)
            }

            Blank()

            Text(formatDate(this.lastAccessedAt || Date.now()))
              .fontSize(11)
              .fontColor(COLOR_TEXT_TERTIARY)
          }
          .width('100%')
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 14, bottom: 16 })
      }
      .width('100%')
      .backgroundColor(ThemeProvider.surface)
      .borderRadius(RADIUS_2XL)
      .shadow(this.isHovered ? SHADOW_LG : SHADOW_CARD_PREMIUM)
      .opacity(this.status === COURSE_STATUS.ARCHIVED ? 0.6 : 1.0)
      .scale({ x: this.isHovered ? CARD_HOVER_SCALE : this.pressedScale, y: this.isHovered ? CARD_HOVER_SCALE : this.pressedScale })
      .gesture(
        LongPressGesture({ repeat: false, duration: 600 })
          .onAction(() => { this.showMenu = !this.showMenu })
      )
      .onHover((isHover: boolean) => {
        this.isHovered = isHover
      })
      .onClick(() => {
        if (this.showMenu) {
          this.showMenu = false
        } else if (this.onCardClick) {
          this.onCardClick()
        }
      })

      // 长按菜单浮层
      if (this.showMenu) {
        Column() {
          Row() {
            Text(ICON_UPLOAD).fontSize(16).fontColor(COLOR_TEXT_PRIMARY).margin({ right: 10 })
            Text('上传资料')
              .fontSize(14)
              .fontColor(COLOR_TEXT_PRIMARY)
              .fontWeight(FontWeight.Medium)
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 12, bottom: 12 })
          .onClick(() => {
            this.showMenu = false
            if (this.onUpload) this.onUpload()
          })

          Divider().height(1).color(ThemeProvider.divider).margin({ left: 16, right: 16 })

          Row() {
            Text(ICON_ARCHIVE).fontSize(16).fontColor(COLOR_TEXT_PRIMARY).margin({ right: 10 })
            Text(this.status === COURSE_STATUS.ARCHIVED ? '取消归档' : '归档课程')
              .fontSize(14)
              .fontColor(COLOR_TEXT_PRIMARY)
              .fontWeight(FontWeight.Medium)
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 12, bottom: 12 })
          .onClick(() => {
            this.showMenu = false
            if (this.onArchive) this.onArchive()
          })

          Divider().height(1).color(ThemeProvider.divider).margin({ left: 16, right: 16 })

          Row() {
            Text(ICON_DELETE).fontSize(16).fontColor(COLOR_DANGER).margin({ right: 10 })
            Text('删除课程')
              .fontSize(14)
              .fontColor(COLOR_DANGER)
              .fontWeight(FontWeight.Medium)
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 12, bottom: 12 })
          .onClick(() => {
            this.showMenu = false
            if (this.onDelete) this.onDelete()
          })
        }
        .width('75%')
        .backgroundColor(ThemeProvider.surface)
        .borderRadius(RADIUS_XL)
        .shadow(SHADOW_LG)
        .position({ x: '12.5%', y: '20%' })
        .zIndex(10)
      }
    }
    .width('100%')
    .opacity(this.entranceOpacity)
    .translate({ y: this.entranceTranslateY })
  }

  private domainIcon(): string {
    const text = this.title
    const icons: Record<string, string> = {
      '数学': '∑', '物理': '⚛', '化学': '⚗', '计算机': '⊞', '编程': '⌨',
      '鸿蒙': '◆', 'AI': '⬡', '机器学习': '◇', '深度': '◇', '经济': '▤',
      '哲学': '☰', '历史': '◷', '生物': '✿', '英语': 'Aa', '法律': '⚖',
      '医学': '+', '工程': '⚙', '设计': '◉', '管理': '⊡', '数据': '▤',
      '网络': '◎', '安全': '⊘', '系统': '⊞'
    }
    for (const key of Object.keys(icons)) {
      if (text.includes(key)) return icons[key]
    }
    return ICON_BOOK
  }

  private gradientColor(): string[] {
    if (ThemeProvider.isDark) {
      switch (this.currentQ) {
        case 0: return ['#4C1D95', '#5B21B6']
        case 1: return ['#9A3412', '#C2410C']
        case 2: return ['#064E3B', '#047857']
        default: return ['#4C1D95', '#5B21B6']
      }
    }
    switch (this.currentQ) {
      case 0: return ['#6366F1', '#8B5CF6']
      case 1: return ['#F97316', '#FB923C']
      case 2: return ['#10B981', '#34D399']
      default: return ['#6366F1', '#8B5CF6']
    }
  }

  getQColor(): string {
    switch (this.currentQ) {
      case 0: return COLOR_Q1
      case 1: return COLOR_Q2
      case 2: return COLOR_Q3
      default: return COLOR_Q1
    }
  }

  getAccentColor(): string {
    switch (this.currentQ) {
      case 0: return GRADIENT_ACCENT_Q1[0]
      case 1: return GRADIENT_ACCENT_Q2[0]
      case 2: return GRADIENT_ACCENT_Q3[0]
      default: return GRADIENT_ACCENT_Q1[0]
    }
  }
}
