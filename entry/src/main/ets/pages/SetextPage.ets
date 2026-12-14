import { titleComponent } from '../component/BaseComponent'
import { getFileListStr } from '../utils/FileUtils'
import { router } from '@kit.ArkUI'
import { BaseTabComponent } from '../component/BaseTabComponent'
import { TypeEnum } from '../model/TypeEnum'
import { booleanListGeneralData } from '../model/GeneralData'
import { SetextData } from '../model/SetextData'

/**
 * Setext标题开关测试配置页
 * 选md文件 + 是否启用setext标题解析开关 → 跳详情页
 * 启用（默认）：下划线文本渲染为标题；关闭：下划线文本变段落（---下划线行变分隔线）
 */
@Entry
@Component
struct SetextPage {
  private scroller: Scroller = new Scroller() // 页面滚动控制器
  @StorageProp('safeTop') safeTop: number = 0
  rawFilePath: string = "041_Setext"
  @State folderList: Array<string> = []
  @State setextData: SetextData = new SetextData()
  @State isExpanded1: boolean = false // 控制展开/折叠状态
  @State isExpanded2: boolean = false // 控制展开/折叠状态

  // setext开关选项
  isSetextEnabledList: Array<boolean> = booleanListGeneralData
  @State isSetextEnabled: boolean = true

  aboutToAppear(): void {
    this.folderList = getFileListStr(`${this.rawFilePath}/`)
  }

  build() {
    Column() {
      titleComponent("Setext标题开关配置", 0xFF317AFF, true, this.safeTop)
      // md文档展示部分
      Column() {
        Scroll(this.scroller) {
          Grid() {
            ForEach(this.folderList, (item: string) => {
              GridItem() {
                Text(`${item}`)
                  .fontSize(12)
                  .fontColor('#FFFFFFFF')
                  .backgroundColor('#FF2196F3')
                  .height(25)
                  .padding(5)
                  .borderRadius(5)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Clip })
                  .onClick(() => {
                    // 组装入参：md路径 + setext开关，跳转详情页渲染
                    this.setextData._pagePath = `${this.rawFilePath}/${item}`
                    this.setextData._isSetextEnabled = this.isSetextEnabled
                    router.pushUrl({ url: "pages/SetextDetailsPage", params: this.setextData })
                  })
              }
            }, (item: string) => item)
          }
          .columnsGap(5)
          .rowsGap(5)
          .maxCount(5)
          .minCount(1)
          .cellLength(30)
          .layoutDirection(GridDirection.Row)
          .padding(5)
        }
        .constraintSize({ maxHeight: 200 })
        .width('100%')
        .backgroundColor(0xFFEAEAEA)
      }

      Scroll(this.scroller) {
        Column() {
          Column() {
            Row() {
              Text("Setext开关配置")
                .fontSize(16)
                .fontColor('#FFF5F5F5')
                .fontWeight(FontWeight.Bold)
                .layoutWeight(1)
              Text(this.isExpanded1 ? "▲" : "▼")
                .fontSize(16)
                .fontColor('#FFF5F5F5')
                .padding({ right: 20 })
                .onClick(() => {
                  this.isExpanded1 = !this.isExpanded1
                })
            }
            .width('100%')
            .padding(5)
            .margin(5)
            .onClick(() => {
              this.isExpanded1 = !this.isExpanded1
            })

            if (this.isExpanded1) {
              Column() {
                BaseTabComponent({
                  titleStr: "是否启用setext标题解析 - ",
                  typeEnum: TypeEnum.IS_BOOLEAN,
                  allListData: this.isSetextEnabledList,
                  allData: this.isSetextEnabled
                })
              }
              .width('100%')
              .padding({ bottom: 5, left: 5, right: 5 })
              .margin({ bottom: 5, left: 5, right: 5 })
            }
          }
          .width('100%')
          .margin(5)
          .borderRadius(5)
          .backgroundColor(0xFF317AFF)

          Column() {
            Row() {
              Text("使用说明")
                .fontSize(16)
                .fontColor('#FFF5F5F5')
                .fontWeight(FontWeight.Bold)
                .layoutWeight(1)
              Text(this.isExpanded2 ? "▲" : "▼")
                .fontSize(16)
                .fontColor('#FFF5F5F5')
                .padding({ right: 20 })
                .onClick(() => {
                  this.isExpanded2 = !this.isExpanded2
                })
            }
            .width('100%')
            .padding(5)
            .margin(5)
            .onClick(() => {
              this.isExpanded2 = !this.isExpanded2
            })

            if (this.isExpanded2) {
              Column() {
                Text("1. 选md文件进入详情页，顶部提示条实时显示当前setext模式\n2. 启用=true下划线文本渲染为标题；关闭=false下划线文本变段落（---下划线行变分隔线）\n3. 001=ATX/Setext混合基础用例；002=多行标题/单字符下划线/引用块/列表后段落等边界用例\n4. ATX标题（#开头）不受开关影响")
                  .fontSize(12)
                  .fontColor('#FFFFFFFF')
                  .width('100%')
                  .padding({ top: 4, bottom: 4 })
              }
              .width('100%')
              .padding({ bottom: 5, left: 5, right: 5 })
              .margin({ bottom: 5, left: 5, right: 5 })
            }
          }
          .width('100%')
          .margin(5)
          .borderRadius(5)
          .backgroundColor(0xFF317AFF)
        }
      }
      .layoutWeight(1)
      .align(Alignment.TopStart)
    }
    .backgroundColor('#FFEAEAEA')
    .height("100%")
  }
}
