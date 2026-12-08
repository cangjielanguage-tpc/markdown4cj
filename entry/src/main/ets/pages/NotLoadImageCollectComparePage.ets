import { CJHybridComponentV2 } from '@cangjie/cjhybridview'
import { router } from '@kit.ArkUI'

/*
 * 图片对比页面（宿主页，仅承载仓颉组件）
 * 用例: not_load_ImageCollectPlugin（ImageTheme_default + setImagePluginInImage(true, true, false)）+ Net_14.md
 */
@Entry
@Component
struct NotLoadImageCollectComparePage {
  // ---------- 通用
  @StorageProp('safeTop') // 顶部导航栏高度
  safeTop: number = 0

  build() {
    Column() {
      Row() {
        Text("‹")
          .fontSize(24)
          .fontColor(Color.White)
          .margin({ left: 15, right: 15 })
          .onClick(() => router.back())
        Text("图片对比页面(不加载ImageCollectPlugin)")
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
        component: 'NotLoadImageCollectComparePage'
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
