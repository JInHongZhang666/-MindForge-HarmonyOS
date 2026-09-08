import {
  COLOR_PRIMARY, COLOR_PRIMARY_LIGHT, COLOR_TEXT_PRIMARY,
  COLOR_TEXT_SECONDARY, COLOR_TEXT_TERTIARY, SHADOW_MD, SHADOW_CARD_PREMIUM,
  RADIUS_XL, COLOR_SURFACE
} from '../common/constants'
import { ThemeProvider } from '../common/ThemeProvider'

interface Point {
  x: number
  y: number
}

@Component
export struct TrendChart {
  @Prop data: number[] = []
  @Prop chartWidth: number = 340
  @Prop chartHeight: number = 180
  @Prop title: string = '学习趋势（近7天）'
  @Prop showLabels: boolean = true
  private settings: RenderingContextSettings = new RenderingContextSettings(true)
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings)

  private readonly DAY_LABELS: string[] = ['一', '二', '三', '四', '五', '六', '日']

  build() {
    Column() {
      Text(this.title)
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor(COLOR_TEXT_SECONDARY)
        .margin({ bottom: 10 })
        .alignSelf(ItemAlign.Start)

      Canvas(this.ctx)
        .width(this.chartWidth)
        .height(this.chartHeight)
        .onReady(() => { this.draw() })
    }
    .width('100%')
    .padding(16)
    .backgroundColor(ThemeProvider.cardPremiumBg)
    .borderRadius(RADIUS_XL)
    .shadow(SHADOW_CARD_PREMIUM)
    .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
  }

  private draw(): void {
    const ctx = this.ctx
    const w = this.chartWidth
    const h = this.chartHeight
    const padLeft = 36
    const padRight = 16
    const padTop = 12
    const padBottom = 24
    const graphW = w - padLeft - padRight
    const graphH = h - padTop - padBottom

    ctx.clearRect(0, 0, w, h)

    const values = this.data.length > 0 ? this.data : [0, 0, 0, 0, 0, 0, 0]
    const maxVal = Math.max(...values, 30)
    const yMax = Math.ceil(maxVal / 30) * 30

    // 网格线
    const gridColor = ThemeProvider.isDark ? '#334155' : '#F1F5F9'
    for (let i = 0; i <= 3; i++) {
      const y = padTop + (graphH * i) / 3
      ctx.beginPath()
      ctx.moveTo(padLeft, y)
      ctx.lineTo(w - padRight, y)
      ctx.strokeStyle = gridColor
      ctx.lineWidth = 1
      ctx.stroke()

      // Y 轴标签
      const label = Math.round(yMax - (yMax * i) / 3)
      ctx.fillStyle = ThemeProvider.isDark ? '#94A3B8' : '#94A3B8'
      ctx.font = '10px sans-serif'
      ctx.textAlign = 'right'
      ctx.fillText(`${label}`, padLeft - 6, y + 3)
    }

    // 数据点和连线
    if (values.some(v => v > 0)) {
      const points: Point[] = []
      for (let i = 0; i < values.length; i++) {
        const x = padLeft + (graphW * i) / (values.length - 1 || 1)
        const y = padTop + graphH - (values[i] / yMax) * graphH
        const pt: Point = { x, y }
        points.push(pt)
      }

      // 渐变填充
      ctx.beginPath()
      ctx.moveTo(points[0].x, padTop + graphH)
      for (let i = 0; i < points.length; i++) {
        ctx.lineTo(points[i].x, points[i].y)
      }
      ctx.lineTo(points[points.length - 1].x, padTop + graphH)
      ctx.closePath()
      const grad = ctx.createLinearGradient(0, padTop, 0, padTop + graphH)
      grad.addColorStop(0, ThemeProvider.isDark ? '#6366F130' : '#6366F120')
      grad.addColorStop(1, ThemeProvider.isDark ? '#6366F105' : '#6366F102')
      ctx.fillStyle = grad
      ctx.fill()

      // 连线
      ctx.beginPath()
      for (let i = 0; i < points.length; i++) {
        i === 0 ? ctx.moveTo(points[i].x, points[i].y) : ctx.lineTo(points[i].x, points[i].y)
      }
      ctx.strokeStyle = COLOR_PRIMARY
      ctx.lineWidth = 2.5
      ctx.lineJoin = 'round'
      ctx.stroke()

      // 数据点
      for (let i = 0; i < points.length; i++) {
        ctx.beginPath()
        ctx.arc(points[i].x, points[i].y, 5, 0, 2 * Math.PI)
        ctx.fillStyle = ThemeProvider.isDark ? '#1E293B' : '#FFFFFF'
        ctx.fill()
        ctx.strokeStyle = COLOR_PRIMARY
        ctx.lineWidth = 2.5
        ctx.stroke()

        ctx.beginPath()
        ctx.arc(points[i].x, points[i].y, 2.5, 0, 2 * Math.PI)
        ctx.fillStyle = COLOR_PRIMARY
        ctx.fill()
      }

      // X 轴标签
      if (this.showLabels) {
        ctx.fillStyle = ThemeProvider.isDark ? '#94A3B8' : '#94A3B8'
        ctx.font = '10px sans-serif'
        ctx.textAlign = 'center'
        const dayOffset = (new Date().getDay() + 6) % 7
        for (let i = 0; i < values.length; i++) {
          const x = points[i].x
          const dayIdx = (dayOffset - (6 - i) + 7) % 7
          ctx.fillText(this.DAY_LABELS[dayIdx], x, padTop + graphH + 16)
        }
      }
    } else {
      // 空状态
      ctx.fillStyle = ThemeProvider.isDark ? '#64748B' : '#94A3B8'
      ctx.font = '12px sans-serif'
      ctx.textAlign = 'center'
      ctx.fillText('暂无学习数据', w / 2, h / 2)
    }
  }
}
