import { Animator, AnimatorResult } from '@kit.ArkUI'

export interface BarrageStyle {
  fontSize?: number
  fontWeight?: string | number | FontWeight
  fontColor?: ResourceStr
}

export interface BarrageItem extends BarrageStyle {
  id: string | number
  text: string | number
}

interface ActiveBarrageItem extends BarrageItem {
  translateY?: number
  duration?: number,
  delay?: number
}

export class BarrageController {
  play: () => void = () => {
  }
  pause: () => void = () => {
  }
}

const DefaultStyle: BarrageStyle = {
  fontSize: 16,
  fontColor: $r('app.color.barrage_default_color'),
  fontWeight: 500
}

@Component
export struct Barrage {
  // Init
  controller: BarrageController | undefined = undefined
  autoPlay: boolean = true
  total: number = 0
  delayTimes: number = 0
  // Prop
  @Prop gutter: number = 10
  @Prop rows: number = 5
  @Prop duration: number = 5000
  @Prop delay: number = 250
  @Prop barrageStyle: BarrageStyle = DefaultStyle
  // Link
  @Link @Watch('updateActiveBarrageItems') barrageItems: BarrageItem[]
  // State
  @State wrapperWidth: number = 0
  @State activeBarrageItems: ActiveBarrageItem[] = []
  @State play: boolean = true

  // Builder
  @Builder
  DefaultBuilder() {
    Row()
      .width('100%')
      .aspectRatio(16 / 9)
      .backgroundColor($r('app.color.barrage_default_bg'))
  }

  @BuilderParam
  VideoBuilder: () => void = this.DefaultBuilder

  aboutToAppear(): void {
    this.play = this.autoPlay
    this.updateActiveBarrageItems()
    if (this.controller) {
      this.controller.play = () => {
        this.play = true
      }
      this.controller.pause = () => {
        this.play = false
      }
    }
  }

  updateActiveBarrageItems() {
    const map = new Map(this.activeBarrageItems.map(item => [item.id, item]))
    this.barrageItems.forEach((item) => {
      if (map.has(item.id)) {
        map.delete(item.id)
      } else {
        this.total++
        this.activeBarrageItems.push({
          id: item.id,
          text: item.text,
          fontSize: item.fontSize || this.barrageStyle.fontSize,
          fontColor: item.fontColor || this.barrageStyle.fontColor,
          fontWeight: item.fontWeight || this.barrageStyle.fontWeight,
          translateY: (this.total - 1) % this.rows * (this.gutter + this.barrageStyle.fontSize!) + this.gutter,
          duration: this.duration,
          delay: this.delay * this.delayTimes
        })
        this.delayTimes++
      }
    })
    map.forEach(item => {
      const index = this.activeBarrageItems.findIndex(comp => comp.id === item.id)
      if (index > -1) {
        this.activeBarrageItems.splice(index, 1)
      }
    })
    if (this.play) {
      this.delayTimes = 0
    }
  }

  build() {
    Stack({ alignContent: Alignment.TopEnd }) {
      // 视频
      this.VideoBuilder()
      if (this.wrapperWidth) {
        // 弹幕
        ForEach(this.activeBarrageItems, (item: BarrageItem) => {
          BarrageItemComp({
            item,
            wrapperWidth: this.wrapperWidth,
            autoPlay: this.autoPlay,
            play: this.play,
            onAnimationEnd: () => {
              this.barrageItems = this.barrageItems.filter(bar => bar.id !== item.id)
            },
          })
        }, (item: BarrageItem) => item.id.toString())
      }
    }
    .onAreaChange((_o, n) => {
      this.wrapperWidth = n.width as number
    })
  }
}

@Component
struct BarrageItemComp {
  // Init
  item: ActiveBarrageItem = {} as ActiveBarrageItem
  autoPlay: boolean = true
  wrapperWidth: number = 0
  animator: AnimatorResult | undefined = undefined
  // State
  @State translateX: string | number = '100%'
  @State startTime: number = 0
  // Prop
  @Prop @Watch('onStatusChange') play: boolean
  // Callback
  onAnimationEnd: () => void = () => {
  }

  onStatusChange() {
    if (this.play) {
      this.animator?.play()
    } else {
      this.animator?.pause()
    }
  }

  createAnimator(begin: number) {
    this.animator = Animator.create({
      duration: this.item.duration,
      easing: 'linear',
      delay: this.item.delay,
      fill: 'forwards',
      direction: 'normal',
      iterations: 1,
      begin: begin,
      end: -(this.wrapperWidth + begin)
    })
    this.animator.onfinish = () => {
      this.onAnimationEnd()
    }
    this.animator.onframe = (value) => {
      this.translateX = value
    }
  }

  aboutToDisappear(): void {
    this.onAnimationEnd()
    this.animator = undefined
  }

  build() {
    Text(this.item.text.toString())
      .fontSize(this.item.fontSize)
      .fontWeight(this.item.fontWeight)
      .fontColor(this.item.fontColor)
      .translate({ x: this.translateX, y: this.item.translateY })
      .textShadow(
        {
          offsetX: 2,
          offsetY: 2,
          color: $r('app.color.barrage_shadow_color'),
          radius: 2,
        }
      )
      .onAreaChange((_o, n) => {
        this.createAnimator(n.width as number)
        if (this.autoPlay || this.play) {
          this.animator?.play()
        }
      })
  }
}