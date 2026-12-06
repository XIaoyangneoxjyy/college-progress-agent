import { HdsTabs, hdsMaterial, BlurStrategy } from '@kit.UIDesignKit';

/**
 * 最小可运行的 HdsTabs 悬浮 Dock 示例。
 *
 * 说明：
 * - four pages are placeholders; replace them with your own @Builder / @Component.
 * - `bottomInset` should be updated from the window safe-area listener.
 * - icons use the app's default media resource; replace with your own.
 */
@Entry
@Component
struct HdsFloatingDock {
  @State tab: number = 0;
  @State dark: boolean = true;
  @State bottomInset: number = 0;

  @Builder
  dockItem(index: number, label: string, icon: ResourceStr) {
    Column({ space: 4 }) {
      Stack({ alignContent: Alignment.Center }) {
        Image(icon)
          .width(24)
          .height(24)
          .fillColor(this.tab === index
            ? (this.dark ? '#F2F7F3' : '#0E1B14')
            : (this.dark ? '#8FA39A' : '#7C8C84'))
      }
      .width(34)
      .height(34)
      .borderRadius(12)
      // 不透明选中底，压住 HDS 默认浅色选中块
      .backgroundColor(this.tab === index
        ? (this.dark ? '#FF143027' : '#FFFFFFFF')
        : Color.Transparent)

      Text(label)
        .fontSize(10)
        .fontColor(this.tab === index
          ? (this.dark ? '#F2F7F3' : '#0E1B14')
          : (this.dark ? '#8FA39A' : '#7C8C84'))
        .maxLines(1)

      Row()
        .width(this.tab === index ? 16 : 0)
        .height(2)
        .borderRadius(1)
        .backgroundColor(this.dark ? '#7DE3C0' : '#18A487')
    }
    .width(84)
    .height(60)
    .justifyContent(FlexAlign.Center)
    .backgroundColor(Color.Transparent)
  }

  @Builder
  pagePlaceholder(title: string) {
    Column() {
      Text(title)
        .fontSize(24)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.dark ? '#F2F7F3' : '#0E1B14')
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor(this.dark ? '#07100D' : '#F7FAF5')
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      HdsTabs({ index: this.tab }) {
        TabContent() {
          this.pagePlaceholder('首页')
        }.tabBar(this.dockItem(0, '首页', $r('app.media.icon')))

        TabContent() {
          this.pagePlaceholder('圈子')
        }.tabBar(this.dockItem(1, '圈子', $r('app.media.icon')))

        TabContent() {
          this.pagePlaceholder('搜索')
        }.tabBar(this.dockItem(2, '搜索', $r('app.media.icon')))

        TabContent() {
          this.pagePlaceholder('我的')
        }.tabBar(this.dockItem(3, '我的', $r('app.media.icon')))
      }
      .width('100%')
      .height('100%')
      .barPosition(BarPosition.End)
      .barMode(BarMode.Fixed)
      .barOverlap(true)
      .barHeight(60)
      .barBackgroundColor(this.dark ? '#FF07100D' : '#FFF7FAF5')
      .barBackgroundStyle({
        maskColor: this.dark ? '#FF07100D' : '#FFF7FAF5',
        maskHeight: 170
      })
      .blurStrategy(BlurStrategy.DISABLE)
      .scrollable(false)
      .animationDuration(380)
      .barFloatingStyle({
        barSideMargin: 14,
        barBottomMargin: Math.max(28, 8 + this.bottomInset),
        thermoCtrl: false,
        barOpacity: 1,
        lightColor: this.dark ? '#00000000' : '#33FFFFFF',
        systemMaterialEffect: {
          materialType: this.dark
            ? hdsMaterial.MaterialType.ADAPTIVE
            : hdsMaterial.MaterialType.IMMERSIVE,
          materialLevel: this.dark
            ? hdsMaterial.MaterialLevel.GENTLE
            : hdsMaterial.MaterialLevel.EXQUISITE
        }
      })
      .onChange((index: number) => {
        this.tab = index;
      })
    }
    .width('100%')
    .height('100%')
  }
}

