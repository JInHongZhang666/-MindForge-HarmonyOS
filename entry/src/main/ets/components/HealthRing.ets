import { COLOR_HEALTHY, COLOR_FADING, COLOR_CRITICAL, COLOR_TEXT_PRIMARY, COLOR_TEXT_TERTIARY } from '../common/constants'
import { ThemeProvider } from '../common/ThemeProvider'

@Component
export struct HealthRing {
  @Prop score: number = 0
  @Prop label: string = ''
  @Prop ringSize: number = 80
  @State animScore: number = 0
  private settings: RenderingContextSettings = new RenderingContextSettings(true)
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings)

  aboutToAppear(): void {
    const step = Math.max(1, Math.floor(this.score / 30))
    const timer = setInterval(() => {
      if (this.animScore < this.score) {
        this.animScore = Math.min(this.animScore + step, this.score)
        this.drawRing()
      } else {
        clearInterval(timer)
      }
    }, 25)
  }

  build() {
    Column() {
      Stack() {
        Canvas(this.ctx)
          .width(this.ringSize)
          .height(this.ringSize)
          .onReady(() => { this.drawRing() })
        Column() {
          Text(`${this.animScore}`)
            .fontSize(this.ringSize * 0.26)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.ringColor())
            .fontFamily('monospace')
        }
        .width(this.ringSize)
        .height(this.ringSize)
        .justifyContent(FlexAlign.Center)
      }
      if (this.label) {
        Text(this.label)
          .fontSize(11)
          .fontColor(COLOR_TEXT_TERTIARY)
          .margin({ top: 6 })
          .maxLines(1)
      }
    }
    .alignItems(HorizontalAlign.Center)
  }

  private ringColor(): string {
    if (this.animScore >= 80) return COLOR_HEALTHY
    if (this.animScore >= 50) return COLOR_FADING
    return COLOR_CRITICAL
  }

  private drawRing(): void {
    const cx = this.ringSize / 2
    const cy = this.ringSize / 2
    const radius = this.ringSize * 0.4
    const lineWidth = this.ringSize * 0.12
    const s = Math.max(0, Math.min(1, this.animScore / 100))

    this.ctx.clearRect(0, 0, this.ringSize, this.ringSize)

    // 背景环
    this.ctx.beginPath()
    this.ctx.arc(cx, cy, radius, 0, 2 * Math.PI)
    this.ctx.strokeStyle = ThemeProvider.isDark ? '#334155' : '#F1F5F9'
    this.ctx.lineWidth = lineWidth
    this.ctx.lineCap = 'round'
    this.ctx.stroke()

    // 进度弧（末端发光点）
    if (s > 0) {
      this.ctx.beginPath()
      const startAngle = -Math.PI / 2
      const endAngle = startAngle + 2 * Math.PI * s
      this.ctx.arc(cx, cy, radius, startAngle, endAngle)
      this.ctx.strokeStyle = this.ringColor()
      this.ctx.lineWidth = lineWidth
      this.ctx.lineCap = 'round'
      this.ctx.stroke()

      // 末端发光点
      const endX = cx + radius * Math.cos(endAngle)
      const endY = cy + radius * Math.sin(endAngle)
      this.ctx.beginPath()
      this.ctx.arc(endX, endY, lineWidth * 0.7, 0, 2 * Math.PI)
      this.ctx.fillStyle = this.ringColor()
      this.ctx.fill()
    }
  }
}
