import { router } from '@kit.ArkUI'
import { font } from '@kit.ArkUI'
import { setGlobalContext } from 'libohos_app_cangjie_entry.so'
import { getFileContextStr } from '../utils/FileUtils'

/**
 * 入口页面 - 直接使用 ArkUI 渲染列表（不再走 CJHybridComponentV2 互操作）
 * 参考 markdown4cj_hybrid_lite 的 IndexPage.ets 实现
 */
@Entry
@Component
struct IndexPage {
  @StorageProp('safeTop') safeTop: number = 0

  aboutToAppear(): void {
    font.registerFont({
      "familyName": "Hei",
      "familySrc": "font/myfont.ttf"
    })
    // 仍需保留 globalThis 上的全局回调，供仓颉页面调用
    globalThis.navigate = (page: string) => {
      if (page === 'demo') {
        router.pushUrl({ url: 'pages/DemoPage' })
      } else {
        router.pushUrl({ url: 'pages/' + page })
      }
    }
    globalThis.routerBack = (_: string) => {
      router.back()
    }
    globalThis.loadContent = (filePath: string) => {
      let content = getFileContextStr(filePath)
      globalThis.markdownContent = content
    }
    globalThis.safeTop = this.safeTop.toString()
    globalThis.aiChatIncremental = "false"
    globalThis.appResources = {
      "startIcon": $r('app.media.startIcon'),
      "app_icon": $r('app.media.app_icon'),
      "background": $r('app.media.background'),
      "you": $r('app.media.you'),
    }
    const hostContext = this.getUIContext().getHostContext()
    if (hostContext != undefined) {
      setGlobalContext(hostContext)
    }
  }

  build() {
    Column() {
      // 顶部标题栏
      Column() {
        Text("")
          .height(this.safeTop)
          .width('100%')
        Row() {
          Text("Markdown测试用例")
            .height(40)
            .layoutWeight(1)
            .fontColor(0xFFFFFFFF)
            .align(Alignment.Center)
            .textAlign(TextAlign.Center)
            .fontSize(18)
        }
      }
      .backgroundColor(0xFFFF0000)

      // 列表
      Scroll() {
        List() {
          ListItem() {
            Button("0、演示样例")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/DemoPage' }))
          }

          ListItem() {
            Button("1、标题")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/TitlePage' }))
          }

          ListItem() {
            Button("2、段落")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/ParagraphPage' }))
          }

          ListItem() {
            Button("3、分割线")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/ThematicPage' }))
          }

          ListItem() {
            Button("4、软换行")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/LineBreakPage' }))
          }

          ListItem() {
            Button("5、数学公式")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/LatexMathPage' }))
          }

          ListItem() {
            Button("6、表格")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/TablePage' }))
          }

          ListItem() {
            Button("7、链接")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/LinkPage' }))
          }

          ListItem() {
            Button("8、块引用")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/QuotePage' }))
          }

          ListItem() {
            Button("9、有序列表")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/OrderedListPage' }))
          }

          ListItem() {
            Button("10、无序列表")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/UnorderedListPage' }))
          }

          ListItem() {
            Button("11、任务列表")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/TaskListPage' }))
          }

          ListItem() {
            Button("12、内联代码")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/CodeLinePage' }))
          }

          ListItem() {
            Button("13、代码块")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/CodeBlockPage' }))
          }

          ListItem() {
            Button("14、组合代码块")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/CodeListPage' }))
          }

          ListItem() {
            Button("15、单独代码块")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/CodeSeparatePage' }))
          }

          ListItem() {
            Button("16、音频")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/AudioPage' }))
          }

          ListItem() {
            Button("17、视频")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/VideoPage' }))
          }

          ListItem() {
            Button("18、图片")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/ImagePage' }))
          }

          ListItem() {
            Button("19、加粗")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/BoldPage' }))
          }

          ListItem() {
            Button("20、斜体")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/ItalicPage' }))
          }

          ListItem() {
            Button("21、删除线")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/StrikethroughPage' }))
          }

          ListItem() {
            Button("22、图片style")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/ImageStylePage' }))
          }

          ListItem() {
            Button("23、Toc目录")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/TocPage' }))
          }

          ListItem() {
            Button("24、脚注")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/FootnotePage' }))
          }

          ListItem() {
            Button("25、定义列表")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/DescListPage' }))
          }

          ListItem() {
            Button("26、标题ID")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/HeadIDPage' }))
          }

          ListItem() {
            Button("27、HTML")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/HTMLPage' }))
          }

          ListItem() {
            Button("28、下标")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/SubPage' }))
          }

          ListItem() {
            Button("29、上标")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/SupPage' }))
          }

          ListItem() {
            Button("30、Emoji")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/EmojiPage' }))
          }

          ListItem() {
            Button("31、Banner")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/BannerPage' }))
          }

          ListItem() {
            Button("32、高亮文本")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/HighlightPage' }))
          }

          ListItem() {
            Button("33、综合")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/AllPage' }))
          }

          ListItem() {
            Button("34、超大数据")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/BigDataPage' }))
          }

          ListItem() {
            Button("35、自定义卡片")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/CustomCardPage' }))
          }

          ListItem() {
            Button("36、全局文本复制")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/AllPageCopyPage' }))
          }

          ListItem() {
            Button("37、链接曝光功能")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/LinkExposurePage' }))
          }

          ListItem() {
            Button("38、段落高亮")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/HighlightParagraphPage' }))
          }

          ListItem() {
            Button("39、文本全量切换")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/SwitchDataPage' }))
          }

          ListItem() {
            Button("41、AB方案")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/ABCustomPage' }))
          }

          ListItem() {
            Button("42、AI聊天全量加载")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/AIChatDetailsPage' }))
          }

          ListItem() {
            Button("43、AI聊天懒加载")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/AIChatLazyDetailsPage' }))
          }

          ListItem() {
            Button("44、AI聊天表格吸顶")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/AIChatTableStickyPage' }))
          }

          ListItem() {
            Button("45、AI聊天表格吸顶懒加载")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/AIChatTableStickyLazyPage' }))
          }

          ListItem() {
            Button("46、预计算高度")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/HeightPage' }))
          }

          ListItem() {
            Button("46、预计算高度 - 默认值")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF0000)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/HeightDefPage' }))
          }

          ListItem() {
            Button("1、视频对比(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/VideoComparePage' }))
          }

          ListItem() {
            Button("2、有序列表对比(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/OrderedListComparePage' }))
          }

          ListItem() {
            Button("3、链接图片化对比(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/LinkComparePage' }))
          }

          ListItem() {
            Button("4、行内图片对比(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/ImageInLineComparePage' }))
          }

          ListItem() {
            Button("5、Banner对比(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/BannerComparePage' }))
          }

          ListItem() {
            Button("6、HTML对比(不加载HtmlPlugin)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/HTMLComparePage' }))
          }

          ListItem() {
            Button("7、围栏代码无高亮对比(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/CodeBlockFencedNotSyntaxHighlightComparePage' }))
          }

          ListItem() {
            Button("8、ImageTheme自定义对比(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/ImageThemeCustomSelfComparePage' }))
          }

          ListItem() {
            Button("9、ImageTheme自定义对比-本地相对路径(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/ImageThemeCustomSelfImage06ComparePage' }))
          }

          ListItem() {
            Button("10、链接图片主题自定义对比(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/LinkThemeCustomComparePage' }))
          }

          ListItem() {
            Button("11、链接默认主题对比(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/LinkThemeDefaultComparePage' }))
          }

          ListItem() {
            Button("12、有序列表TaskList对比(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/OrderedListTaskListComparePage' }))
          }

          ListItem() {
            Button("13、数学公式主题自定义对比(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/LatexMathComparePage' }))
          }

          ListItem() {
            Button("14、图片网络图默认主题对比(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/ImageStyleNetComparePage' }))
          }

          ListItem() {
            Button("15、ImageTheme自定义对比-全属性生效(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/ImageThemeCustomAllComparePage' }))
          }

          ListItem() {
            Button("16、脚注主题自定义对比(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/FootnoteThemeCustomAllComparePage' }))
          }

          ListItem() {
            Button("17、BlockQuote主题自定义对比(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/BlockQuoteThemeCustomSelfComparePage' }))
          }

          ListItem() {
            Button("18、表格默认主题对比(MarkdownTheme_default)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/TableDefaultComparePage' }))
          }

          ListItem() {
            Button("19、段落主题自定义对比(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/ParagraphThemeCustomAllComparePage' }))
          }

          ListItem() {
            Button("20、视频默认主题对比(MarkdownTheme_default)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/VideoDefaultComparePage' }))
          }

          ListItem() {
            Button("21、表格主题自定义对比(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/TableThemeCustomComparePage' }))
          }

          ListItem() {
            Button("22、图片对比-不加载ImageCollectPlugin(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/NotLoadImageCollectComparePage' }))
          }

          ListItem() {
            Button("23、有序列表主题自定义对比(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/OrderedListThemeCustomComparePage' }))
          }

          ListItem() {
            Button("24、ImageTheme自定义对比-全属性生效-本地相对路径(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/ImageThemeCustomAllImage06ComparePage' }))
          }

          ListItem() {
            Button("25、视频VideoTheme默认对比(VideoTheme_default)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/VideoThemeDefaultComparePage' }))
          }

          ListItem() {
            Button("26、表格主题自定义对比-混合表格(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/TableThemeCustom08ComparePage' }))
          }

          ListItem() {
            Button("27、表格主题自定义对比-TableTheme对象-混合表格(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/TableThemeCustomSelfComparePage' }))
          }

          ListItem() {
            Button("28、ImageTheme自定义对比-全属性生效-网络图片多style(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/ImageThemeCustomAllNet12ComparePage' }))
          }

          ListItem() {
            Button("29、围栏代码有高亮对比(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/CodeBlockFencedSyntaxHighlightComparePage' }))
          }

          ListItem() {
            Button("30、链接图片主题非法参数对比(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/LinkThemeIllegalComparePage' }))
          }

          ListItem() {
            Button("31、HTML行内标签对比(加载HtmlPlugin)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/HTMLInlineComparePage' }))
          }

          ListItem() {
            Button("32、组合代码块对比(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/CodeListComparePage' }))
          }

          ListItem() {
            Button("33、链接曝光Threshold0对比(写死配置)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFFFF9800)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/LinkExposureThreshold0ComparePage' }))
          }

          ListItem() {
            // OOM 泄漏本地验证入口（临时验证用，验证后随整组页面一起删除）
            Button("1、链接图片压测(泄漏验证)")
              .height(40)
              .width('80%')
              .type(ButtonType.Capsule)
              .fontColor(0xFFFFFFFF)
              .backgroundColor(0xFF9C27B0)
              .margin({ top: 5, bottom: 5 })
              .fontSize(16)
              .onClick(() => router.pushUrl({ url: 'pages/LinkImageStressTestPage' }))
          }

        }
        .alignListItem(ListItemAlign.Center)
      }
      .padding({ bottom: 100 })
      .scrollable(ScrollDirection.Vertical)
      .layoutWeight(1)
    }
    .height('100%')
    .width('100%')
  }
}
