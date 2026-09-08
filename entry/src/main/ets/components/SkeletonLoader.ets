import {
  COLOR_SURFACE, SKELETON_BASE_LIGHT, SKELETON_SHINE_LIGHT,
  SKELETON_BASE_DARK, SKELETON_SHINE_DARK
} from '../common/constants'
import { ThemeProvider } from '../common/ThemeProvider'

@Component
export struct SkeletonLoader {
  @Prop type: string = 'card'
  @Prop count: number = 3
  @State shimmerOffset: number = -200
  @State entranceOpacity: number = 0
  private timer: number = 0

  aboutToAppear(): void {
    this.timer = setInterval(() => {
      this.shimmerOffset = this.shimmerOffset >= 400 ? -200 : this.shimmerOffset + 16
    }, 25)
    animateTo({ duration: 300, curve: Curve.EaseOut }, () => {
      this.entranceOpacity = 1
    })
  }

  aboutToDisappear(): void {
    if (this.timer) {
      clearInterval(this.timer)
    }
  }

  private getSkeletonBase(): string {
    return ThemeProvider.isDark ? SKELETON_BASE_DARK : SKELETON_BASE_LIGHT
  }

  private getSkeletonShine(): string {
    return ThemeProvider.isDark ? SKELETON_SHINE_DARK : SKELETON_SHINE_LIGHT
  }

  build() {
    if (this.type === 'card') {
      Column() {
        ForEach(Array.from({ length: this.count }), (_: undefined, i: number) => {
          Column() {
            Row() {
              this.ShimmerBlock(60, 20, 8)
              Blank()
              this.ShimmerBlock(40, 12, 6)
            }
            .width('100%')

            Row() {
              this.ShimmerBlock(160, 20, 8)
            }
            .width('100%')
            .margin({ top: 14 })

            Row() {
              this.ShimmerBlock(50, 18, 6)
              this.ShimmerBlock(40, 18, 6)
              this.ShimmerBlock(60, 18, 6)
            }
            .width('100%')
            .margin({ top: 8 })

            Divider().height(1).color('#F3F4F6').margin({ top: 12, bottom: 10 })
            Row() {
              this.ShimmerBlock(70, 14, 6)
              Blank()
              this.ShimmerBlock(28, 28, 14)
            }
            .width('100%')
          }
          .width('100%')
          .padding({ left: 18, right: 18, top: 16, bottom: 16 })
          .backgroundColor(COLOR_SURFACE)
          .borderRadius(16)
          .shadow({ radius: 8, color: '#00000008', offsetX: 0, offsetY: 4 })
          .margin({ bottom: 12 })
        })
      }
    } else if (this.type === 'graph') {
      Column() {
        Row() {
          this.ShimmerBlock(140, 16, 8)
          Blank()
          this.ShimmerBlock(24, 24, 12)
        }
        .width('100%')
        .margin({ bottom: 14 })

        Row() {
          this.ShimmerBlock(320, 300, 12)
        }
        .margin({ bottom: 10 })

        Row() {
          this.ShimmerBlock(320, 100, 12)
        }
      }
      .width('100%')
      .padding(16)
      .backgroundColor(COLOR_SURFACE)
      .borderRadius(16)
    } else if (this.type === 'text') {
      Column() {
        Row() {
          this.ShimmerBlock(200, 16, 8)
        }
        .margin({ bottom: 12 })

        Row() {
          this.ShimmerBlock(340, 12, 6)
        }
        .margin({ bottom: 6 })

        Row() {
          this.ShimmerBlock(320, 12, 6)
        }
        .margin({ bottom: 6 })

        Row() {
          this.ShimmerBlock(280, 12, 6)
        }
        .margin({ bottom: 6 })

        Row() {
          this.ShimmerBlock(300, 12, 6)
        }
      }
      .width('100%')
      .padding(16)
    } else if (this.type === 'detail') {
      Column() {
        Row() {
          this.ShimmerBlock(280, 160, 16)
        }
        .margin({ bottom: 12 })

        Row() {
          this.ShimmerBlock(280, 230, 16)
        }
        .margin({ bottom: 12 })

        ForEach(Array.from({ length: 3 }), (_: undefined) => {
          Column() {
            Row() {
              this.ShimmerBlock(160, 14, 8)
            }
            .margin({ bottom: 8 })

            Row() {
              this.ShimmerBlock(280, 12, 6)
            }
            .margin({ bottom: 4 })

            Row() {
              this.ShimmerBlock(260, 12, 6)
            }
            .margin({ bottom: 4 })

            Row() {
              this.ShimmerBlock(240, 12, 6)
            }
          }
          .width('100%')
          .padding(16)
          .backgroundColor(COLOR_SURFACE)
          .borderRadius(16)
          .margin({ bottom: 10 })
        })
      }
    } else if (this.type === 'circle') {
      Column() {
        this.ShimmerBlock(100, 100, 50)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Center)
      .padding(20)
    } else if (this.type === 'hero') {
      Column() {
        this.ShimmerBlock(320, 160, 20)
      }
      .width('100%')
      .padding(16)
      .backgroundColor(COLOR_SURFACE)
      .borderRadius(16)
    } else {
      // 'list' type
      Column() {
        ForEach(Array.from({ length: this.count }), (_: undefined) => {
          Row() {
            this.ShimmerBlock(40, 40, 12)
            Column() {
              Row() {
                this.ShimmerBlock(160, 14, 6)
              }
              .margin({ bottom: 4 })
              Row() {
                this.ShimmerBlock(100, 11, 6)
              }
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            .margin({ left: 10 })
            Blank()
            this.ShimmerBlock(30, 14, 6)
          }
          .width('100%')
          .padding(12)
          .backgroundColor(COLOR_SURFACE)
          .borderRadius(12)
          .margin({ bottom: 8 })
        })
      }
    }
  }

  @Builder
  ShimmerBlock(w: number, h: number, r: number) {
    Row()
      .width(w)
      .height(h)
      .borderRadius(r)
      .linearGradient({
        direction: GradientDirection.Left,
        colors: [
          [this.getSkeletonBase(), 0],
          [this.getSkeletonShine(), 0.5],
          [this.getSkeletonBase(), 1]
        ]
      })
  }
}
