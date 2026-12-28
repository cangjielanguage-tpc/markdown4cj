import { CJHybridComponentV2 } from '@cangjie/cjhybridview'
import { router } from '@kit.ArkUI'

/*
 * OOM 泄漏本地验证-链接图片压测目标页（宿主壳，临时验证用页面，验证后整组删除）
 * 承载仓颉组件 LinkImageStressTargetPage；进入 1.5 秒后自动 router.back()，
 * 由驱动页（LinkImageStressTestPage）onPageShow 再次推入，形成自动进出循环。
 */
@Entry
@Component
struct LinkImageStressTargetPage {
  @StorageProp('safeTop') // 顶部导航栏高度
  safeTop: number = 0
  // 自动返回定时器句柄（aboutToDisappear 中清理，防止手动返回后定时器仍触发）
  private backTimerId: number = -1

  aboutToAppear(): void {
    // 把驱动页选择的渲染模式透传给仓颉组件（AppStorage → globalThis → getGlobalString）
    globalThis.linkImageABMode = AppStorage.get<string>('linkImageABMode') ?? 'md'
    // 停留 1.5s 保证渲染完成后自动返回（驱动页 onPageShow 接力推入下一轮）
    this.backTimerId = setTimeout(() => {
      router.back()
    }, 1500)
  }

  aboutToDisappear(): void {
    if (this.backTimerId !== -1) {
      clearTimeout(this.backTimerId)
      this.backTimerId = -1
    }
  }

  build() {
    Column() {
      Row() {
        Text("‹")
          .fontSize(24)
          .fontColor(Color.White)
          .margin({ left: 15, right: 15 })
          .onClick(() => router.back())
        Text("链接图片压测目标页(自动返回)")
          .fontSize(18)
          .fontColor(Color.White)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
        Text("")
          .width(24)
          .margin({ left: 15, right: 15 })
      }
      .height(44 + this.safeTop)
      .padding({ top: this.safeTop })
      .backgroundColor(0xFF317AFF)

      CJHybridComponentV2({
        library: 'ohos_app_cangjie_entry',
        component: 'LinkImageStressTargetPage'
      })
        .layoutWeight(1)
        .width('100%')
    }
    .height('100%')
    .width('100%')
    .justifyContent(FlexAlign.Start)
    .alignItems(HorizontalAlign.Start)
  }
}
