import {
  COLOR_Q1, COLOR_Q2, COLOR_Q3, BLOOM_LEVELS, COLOR_TEXT_SECONDARY
} from '../common/constants'
import { ThemeProvider } from '../common/ThemeProvider'

@Component
export struct RadarChart {
  @Prop scores: number[] = []
  @Prop chartSize: number = 220
  @Prop title: string = '能力雷达图'
  private settings: RenderingContextSettings = new RenderingContextSettings(true)
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings)

  build() {
    Column() {
      Text(this.title)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor(COLOR_TEXT_SECONDARY)
        .margin({ bottom: 12 })
      Canvas(this.ctx)
        .width(this.chartSize)
        .height(this.chartSize)
        .onReady(() => { this.draw() })
    }
    .alignItems(HorizontalAlign.Center)
  }

  private draw(): void {
    const cx = this.chartSize / 2
    const cy = this.chartSize / 2
    const maxR = this.chartSize / 2 - 28
    const n = 6
    const step = (2 * Math.PI) / n

    this.ctx.clearRect(0, 0, this.chartSize, this.chartSize)

    // 网格(5层) - 更精致的层次感
    for (let lvl = 1; lvl <= 5; lvl++) {
      const r = (maxR * lvl) / 5
      this.ctx.beginPath()
      for (let i = 0; i < n; i++) {
        const a = -Math.PI / 2 + i * step
        const x = cx + r * Math.cos(a)
        const y = cy + r * Math.sin(a)
        i === 0 ? this.ctx.moveTo(x, y) : this.ctx.lineTo(x, y)
      }
      this.ctx.closePath()
      this.ctx.strokeStyle = lvl === 5
        ? (ThemeProvider.isDark ? '#475569' : '#CBD5E1')
        : lvl === 4
          ? (ThemeProvider.isDark ? '#334155' : '#E2E8F0')
          : (ThemeProvider.isDark ? '#1E293B' : '#F1F5F9')
      this.ctx.lineWidth = lvl === 5 ? 1.4 : lvl === 4 ? 1 : 0.6
      this.ctx.stroke()
    }

    // 轴线
    for (let i = 0; i < n; i++) {
      const a = -Math.PI / 2 + i * step
      this.ctx.beginPath()
      this.ctx.moveTo(cx, cy)
      this.ctx.lineTo(cx + maxR * Math.cos(a), cy + maxR * Math.sin(a))
      this.ctx.strokeStyle = ThemeProvider.isDark ? '#475569' : '#E2E8F0'
      this.ctx.lineWidth = 1
      this.ctx.stroke()
    }

    // 数据面
    this.ctx.beginPath()
    for (let i = 0; i < n; i++) {
      const a = -Math.PI / 2 + i * step
      const score = (this.scores[i] ?? 0) / 100
      const r = maxR * Math.max(score, 0.05)
      const x = cx + r * Math.cos(a)
      const y = cy + r * Math.sin(a)
      i === 0 ? this.ctx.moveTo(x, y) : this.ctx.lineTo(x, y)
    }
    this.ctx.closePath()
    // 更精致的渐变填充
    const grad = this.ctx.createRadialGradient(cx, cy, 0, cx, cy, maxR)
    grad.addColorStop(0, '#6366F150')
    grad.addColorStop(0.5, '#6366F130')
    grad.addColorStop(1, '#6366F110')
    this.ctx.fillStyle = grad
    this.ctx.fill()
    this.ctx.strokeStyle = '#6366F1'
    this.ctx.lineWidth = 2.5
    this.ctx.stroke()

    // 数据点 - 更大更精致
    for (let i = 0; i < n; i++) {
      const a = -Math.PI / 2 + i * step
      const score = (this.scores[i] ?? 0) / 100
      const r = maxR * Math.max(score, 0.05)
      const x = cx + r * Math.cos(a)
      const y = cy + r * Math.sin(a)
      
      // 外发光效果
      this.ctx.beginPath()
      this.ctx.arc(x, y, 9, 0, 2 * Math.PI)
      this.ctx.fillStyle = '#6366F130'
      this.ctx.fill()
      
      // 白点 + 蓝环
      this.ctx.beginPath()
      this.ctx.arc(x, y, 6, 0, 2 * Math.PI)
      this.ctx.fillStyle = '#FFFFFF'
      this.ctx.fill()
      this.ctx.strokeStyle = '#6366F1'
      this.ctx.lineWidth = 2.5
      this.ctx.stroke()
      
      // 内点
      this.ctx.beginPath()
      this.ctx.arc(x, y, 2.5, 0, 2 * Math.PI)
      this.ctx.fillStyle = '#6366F1'
      this.ctx.fill()
      
      // 分数 - 更清晰的字体
      this.ctx.fillStyle = ThemeProvider.isDark ? '#F8FAFC' : '#1E293B'
      this.ctx.font = 'bold 9px sans-serif'
      this.ctx.textAlign = 'center'
      this.ctx.fillText(`${this.scores[i] ?? 0}`, x, y + 4)
    }

    // 标签 - 更美观的样式
    this.ctx.fillStyle = ThemeProvider.isDark ? '#CBD5E1' : '#475569'
    this.ctx.font = '11px sans-serif'
    this.ctx.textAlign = 'center'
    for (let i = 0; i < n; i++) {
      const a = -Math.PI / 2 + i * step
      const labelR = maxR + 22
      const x = cx + labelR * Math.cos(a)
      const y = cy + labelR * Math.sin(a) + 4
      this.ctx.fillText(BLOOM_LEVELS[i] ?? '', x, y)
    }
  }
}
