import { GraphNode, GraphEdge } from '../model/ThreeQModel'
import { MaterialItem } from '../model/CourseModel'
import {
  COLOR_Q1, COLOR_Q1_LIGHT, COLOR_SURFACE, COLOR_TEXT_PRIMARY, COLOR_TEXT_SECONDARY,
  COLOR_TEXT_TERTIARY, SHADOW_MD, SHADOW_SM, SHADOW_CARD_PREMIUM,
  RADIUS_XL, RADIUS_LG, RADIUS_2XL, RADIUS_3XL,
  ICON_SIZE_LG, DURATION_NORMAL
} from '../common/constants'
import { ThemeProvider } from '../common/ThemeProvider'
import { ICON_KNOWLEDGE, ICON_AI, ICON_DOCUMENT, ICON_CLOSE } from '../common/Icons'

@Component
export struct KnowledgeGraph {
  @Prop nodes: GraphNode[] = []
  @Prop edges: GraphEdge[] = []
  @Prop materials: MaterialItem[] = []
  @State selectedNode: GraphNode | null = null
  @State linkedMaterials: MaterialItem[] = []
  @State graphScale: number = 1.0
  @State panX: number = 0
  @State panY: number = 0
  private settings: RenderingContextSettings = new RenderingContextSettings(true)
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings)
  private readonly nodeR: number = 24
  private canvasWidth: number = 360
  private canvasHeight: number = 340
  private readonly MIN_SCALE: number = 0.3
  private readonly MAX_SCALE: number = 100
  private pinchStartScale: number = 1.0
  private gestureStartX: number = 0
  private gestureStartY: number = 0
  private panStartX: number = 0
  private panStartY: number = 0
  private isPanning: boolean = false
  @State isExpanded: boolean = false

  build() {
    Column() {
      Row() {
        Text(ICON_KNOWLEDGE)
          .fontSize(ICON_SIZE_LG)
          .fontColor(COLOR_Q1)
          .margin({ right: 8 })
        Column() {
          Text('第一问：核心心智模型')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_Q1)
          Text('构建知识框架')
            .fontSize(11)
            .fontColor(COLOR_TEXT_TERTIARY)
        }
        .alignItems(HorizontalAlign.Start)
        Blank()
        if (this.selectedNode) {
          Stack() {
            Column()
              .width(28)
              .height(28)
              .borderRadius(RADIUS_3XL)
              .backgroundColor(COLOR_Q1)
              .shadow(SHADOW_SM)
            Text(ICON_CLOSE)
              .fontSize(14)
              .fontColor('#FFFFFF')
              .fontWeight(FontWeight.Bold)
          }
          .onClick(() => {
            this.selectedNode = null
            this.linkedMaterials = []
            animateTo({ duration: DURATION_NORMAL, curve: Curve.EaseOut }, () => {
              this.graphScale = 1.0
              this.panX = 0
              this.panY = 0
            })
            this.drawGraph()
          })
        }
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 16, bottom: 6 })

      Row() {
        ForEach(['核心', '一级', '二级', '三级'], (label: string, i: number) => {
          Row() {
            Circle({ width: 8, height: 8 })
              .fill(['#6366F1', '#818CF8', '#A5B4FC', '#C7D2FE'][i])
              .margin({ right: 6 })
              .shadow({ radius: 4, color: ['##6366F1', '#818CF8', '#A5B4FC', '#C7D2FE'][i] + '40', offsetX: 0, offsetY: 2 })
            Text(label)
              .fontSize(11)
              .fontColor(COLOR_TEXT_SECONDARY)
              .fontWeight(FontWeight.Medium)
          }
          .margin({ right: 16 })
        })
      }
      .width('100%')
      .padding({ left: 18, right: 18, bottom: 8 })

      Stack() {
        Canvas(this.ctx)
          .width('100%')
          .height('100%')
          .backgroundColor(ThemeProvider.isDark ? '#1E1B4B' : '#F8FAFF')
          .borderRadius(RADIUS_XL)
          .onReady(() => { this.drawGraph() })
          .onAreaChange((oldArea, newArea) => {
            this.canvasWidth = newArea.width as number
            this.canvasHeight = newArea.height as number
          })
          .gesture(
            GestureGroup(GestureMode.Exclusive,
              PinchGesture({ fingers: 2 })
                .onActionStart(() => {
                  this.pinchStartScale = this.graphScale
                })
                .onActionUpdate((event: GestureEvent) => {
                  const s = this.pinchStartScale * event.scale
                  this.graphScale = Math.max(this.MIN_SCALE, Math.min(this.MAX_SCALE, s))
                  this.drawGraph()
                }),
              PanGesture()
                .onActionStart((event: GestureEvent) => {
                  this.isPanning = true
                  this.gestureStartX = event.offsetX
                  this.gestureStartY = event.offsetY
                  this.panStartX = this.panX
                  this.panStartY = this.panY
                })
                .onActionUpdate((event: GestureEvent) => {
                  if (!this.isPanning) return
                  this.panX = this.panStartX + (event.offsetX - this.gestureStartX)
                  this.panY = this.panStartY + (event.offsetY - this.gestureStartY)
                  this.drawGraph()
                })
                .onActionEnd(() => {
                  this.isPanning = false
                }),
              TapGesture({ count: 2 })
                .onAction(() => {
                  animateTo({ duration: 300, curve: Curve.EaseOut }, () => {
                    this.graphScale = 1.0
                    this.panX = 0
                    this.panY = 0
                  })
                  this.drawGraph()
                })
            )
          )
          .gesture(
            TapGesture({ count: 1 })
              .onAction((event: GestureEvent) => {
                if (this.isPanning) return
                const tapX = (event.offsetX - this.panX) / this.graphScale
                const tapY = (event.offsetY - this.panY) / this.graphScale
                this.handleNodeTap(tapX, tapY)
              })
          )

        Row() {
          Text(`${Math.round(this.graphScale * 100)}%`)
            .fontSize(10)
            .fontColor(COLOR_TEXT_TERTIARY)
            .padding({ left: 6, right: 6, top: 3, bottom: 3 })
            .backgroundColor('#00000040')
            .borderRadius(RADIUS_XL)
        }
        .position({ right: 14, bottom: 14 })

        if (this.graphScale !== 1.0 || this.panX !== 0 || this.panY !== 0) {
          Button() {
            Text('↺')
              .fontSize(14)
              .fontColor(COLOR_Q1)
          }
          .type(ButtonType.Circle)
          .width(32)
          .height(32)
          .backgroundColor('#FFFFFFE6')
          .position({ right: 12, top: 8 })
          .onClick(() => {
            animateTo({ duration: 300, curve: Curve.EaseOut }, () => {
              this.graphScale = 1.0
              this.panX = 0
              this.panY = 0
            })
            this.drawGraph()
          })
        }

        Button() {
          Text(this.isExpanded ? '⛶ 收起' : '⛶ 展开')
            .fontSize(11)
            .fontColor(COLOR_Q1)
        }
        .height(28)
        .backgroundColor('#FFFFFFE6')
        .borderRadius(14)
        .padding({ left: 10, right: 10 })
        .position({ left: 10, top: 8 })
        .shadow(SHADOW_SM)
        .onClick(() => {
          animateTo({ duration: DURATION_NORMAL, curve: Curve.EaseInOut }, () => {
            this.isExpanded = !this.isExpanded
          })
        })

        Column() {
          Text('双指缩放 · 单指拖动 · 双击重置 · 点击节点放大')
            .fontSize(9)
            .fontColor('#94A3B880')
        }
        .position({ left: 0, bottom: 0 })
        .width('100%')
        .padding(4)
      }
      .width('100%')
      .height(this.isExpanded ? 520 : 340)
      .clip(true)
      .margin({ left: 10, right: 10, bottom: 6 })
      .animation({ duration: DURATION_NORMAL, curve: Curve.EaseInOut })

      if (this.selectedNode) {
        Column() {
          Row() {
            Stack() {
              Column()
                .width(40)
                .height(40)
                .borderRadius(RADIUS_LG)
                .linearGradient({
                  angle: 225,
                  colors: [[this.levelColor(this.selectedNode.level), 0], [this.levelColor(this.selectedNode.level) + 'CC', 1]]
                })
                .shadow({ radius: 12, color: this.levelColor(this.selectedNode.level) + '40', offsetX: 0, offsetY: 4 })
              Text(this.selectedNode.label[0]?.toUpperCase() || '?')
                .fontSize(18)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FFFFFF')
            }
            .margin({ right: 12 })
            Column() {
              Text(this.selectedNode.label)
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT_PRIMARY)
              Text(`层级 ${this.selectedNode.level + 1}`)
                .fontSize(11)
                .fontColor(COLOR_TEXT_TERTIARY)
                .margin({ top: 2 })
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
          }
          .width('100%')
          .margin({ bottom: 10 })

          Text(this.selectedNode.description)
            .fontSize(13)
            .fontColor(COLOR_TEXT_SECONDARY)
            .lineHeight(20)
            .margin({ top: 4 })

          if (this.linkedMaterials.length > 0) {
            Divider().height(1).color('#E0E7FF').margin({ top: 14, bottom: 10 })
            Row() {
              Text(ICON_DOCUMENT)
                .fontSize(16)
                .fontColor(COLOR_Q1)
                .margin({ right: 6 })
              Text('关联资料')
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor(COLOR_TEXT_SECONDARY)
            }
            .width('100%')
            .margin({ bottom: 8 })
            ForEach(this.linkedMaterials, (mat: MaterialItem) => {
              Row() {
                Stack() {
                  Column()
                    .width(36)
                    .height(36)
                    .borderRadius(RADIUS_LG)
                    .backgroundColor(mat.source === 'ai_crawl' ? '#EEF2FF' : '#FEF3C7')
                  Text(mat.source === 'ai_crawl' ? ICON_AI : ICON_DOCUMENT)
                    .fontSize(18)
                    .fontColor(mat.source === 'ai_crawl' ? COLOR_Q1 : '#D97706')
                }
                .margin({ right: 10 })
                Text(mat.title)
                  .fontSize(12)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(COLOR_Q1)
                  .maxLines(2)
                  .layoutWeight(1)
              }
              .width('100%')
              .padding({ top: 8, bottom: 8, left: 8, right: 8 })
              .backgroundColor('#FFFFFF')
              .borderRadius(RADIUS_LG)
              .shadow(SHADOW_SM)
              .margin({ bottom: 8 })
            })
          }
        }
        .width('100%')
        .padding(18)
        .backgroundColor(COLOR_Q1_LIGHT)
        .borderRadius(RADIUS_XL)
        .margin({ left: 16, right: 16, bottom: 12 })
        .border({ width: 1, color: '#E0E7FF' })
      }
    }
    .width('100%')
    .backgroundColor(ThemeProvider.cardPremiumBg)
    .borderRadius(RADIUS_2XL)
    .shadow(SHADOW_CARD_PREMIUM)
    .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
    .margin({ left: 16, right: 16, bottom: 14 })
  }

  private handleNodeTap(tapX: number, tapY: number): void {
    for (const node of this.nodes) {
      const dx = tapX - node.x
      const dy = tapY - node.y
      const dist = Math.sqrt(dx * dx + dy * dy)
      if (dist <= this.nodeR + 10) {
        if (this.selectedNode?.id === node.id) {
          if (this.graphScale < this.MAX_SCALE) {
            const newScale = Math.min(this.graphScale * 2, this.MAX_SCALE)
            const targetPanX = this.canvasWidth / 2 - node.x * newScale
            const targetPanY = this.canvasHeight / 2 - node.y * newScale
            animateTo({ duration: DURATION_NORMAL, curve: Curve.EaseOut }, () => {
              this.graphScale = newScale
              this.panX = targetPanX
              this.panY = targetPanY
            })
          } else {
            this.selectedNode = null
            this.linkedMaterials = []
            animateTo({ duration: DURATION_NORMAL, curve: Curve.EaseOut }, () => {
              this.graphScale = 1.0
              this.panX = 0
              this.panY = 0
            })
          }
        } else {
          this.selectedNode = node
          this.linkedMaterials = this.materials.filter(m =>
            node.associatedMaterials.indexOf(m.id) !== -1
          )
          const targetScale = 2.0
          const targetPanX = this.canvasWidth / 2 - node.x * targetScale
          const targetPanY = this.canvasHeight / 2 - node.y * targetScale
          animateTo({ duration: DURATION_NORMAL, curve: Curve.EaseOut }, () => {
            this.graphScale = targetScale
            this.panX = targetPanX
            this.panY = targetPanY
          })
        }
        this.drawGraph()
        return
      }
    }
    this.selectedNode = null
    this.linkedMaterials = []
    animateTo({ duration: DURATION_NORMAL, curve: Curve.EaseOut }, () => {
      this.graphScale = 1.0
      this.panX = 0
      this.panY = 0
    })
    this.drawGraph()
  }

  private drawGraph(): void {
    this.ctx.clearRect(0, 0, this.canvasWidth * 2, this.canvasHeight * 2)
    this.ctx.save()
    this.ctx.translate(this.panX, this.panY)
    this.ctx.scale(this.graphScale, this.graphScale)

    for (const edge of this.edges) {
      const from = this.nodes.find(n => n.id === edge.fromId)
      const to = this.nodes.find(n => n.id === edge.toId)
      if (from && to) {
        const mx = (from.x + to.x) / 2
        this.ctx.beginPath()
        this.ctx.moveTo(from.x, from.y)
        this.ctx.quadraticCurveTo(mx, from.y + 35, to.x, to.y)
        this.ctx.strokeStyle = ThemeProvider.isDark ? '#4C1D95' : '#C7D2FE'
        this.ctx.lineWidth = 1.5
        this.ctx.stroke()

        const lx = (from.x + to.x) / 2
        const ly = (from.y + to.y) / 2 - 8
        this.ctx.fillStyle = ThemeProvider.isDark ? '#A78BFA' : '#818CF8'
        this.ctx.font = '10px sans-serif'
        this.ctx.textAlign = 'center'
        this.ctx.fillText(edge.label, lx, ly)
      }
    }

    for (const node of this.nodes) {
      const isSel = this.selectedNode?.id === node.id
      const color = this.levelColor(node.level)

      this.ctx.beginPath()
      this.ctx.arc(node.x, node.y, this.nodeR + 12, 0, 2 * Math.PI)
      this.ctx.fillStyle = isSel ? color + '30' : 'transparent'
      this.ctx.fill()

      this.ctx.beginPath()
      this.ctx.arc(node.x, node.y, this.nodeR, 0, 2 * Math.PI)
      const grad = this.ctx.createRadialGradient(
        node.x - 6, node.y - 6, 3,
        node.x, node.y, this.nodeR
      )
      const nodeFill = ThemeProvider.isDark ? '#1E293B' : '#FFFFFF'
      const nodeFillAlt = ThemeProvider.isDark ? '#312E81' : '#F0F4FF'
      grad.addColorStop(0, isSel ? color : nodeFill)
      grad.addColorStop(1, isSel ? color : nodeFillAlt)
      this.ctx.fillStyle = grad
      this.ctx.fill()
      this.ctx.strokeStyle = color
      this.ctx.lineWidth = isSel ? 3 : 2
      this.ctx.stroke()

      const labelColor = ThemeProvider.isDark ? '#CBD5E1' : '#374151'
      this.ctx.fillStyle = isSel ? color : labelColor
      const fontSize = node.level === 0 ? 12 : 11
      this.ctx.font = `${isSel ? 'bold ' : ''}${fontSize}px sans-serif`
      this.ctx.textAlign = 'center'
      this.ctx.fillText(node.label, node.x, node.y + this.nodeR + 18)
    }
    this.ctx.restore()
  }

  private levelColor(level: number): string {
    const colors = ['#6366F1', '#818CF8', '#A5B4FC', '#C7D2FE']
    return colors[level] ?? '#C7D2FE'
  }
}
