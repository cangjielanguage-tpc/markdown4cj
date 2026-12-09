import { titleComponent } from '../component/BaseComponent'
import { CJMarkdown,
  MarkdownConfiguration,
  MarkdownPlugin,
  MarkdownTheme} from '@cangjie-tpc/markdown_arkui'
import { getFileContextStr } from '../utils/FileUtils'

/*
 * MarkdownTheme_custom对应的配置: 走MarkdownTheme旧API属性设置参数
 * 对齐ImageCompare用例 setCustomImageByMarkdownTheme + Image_22.md
 */
@Entry
@Component
struct ImageInLineComparePage {
  // ---------- 通用
  scroller: Scroller = new Scroller() // 滑动控制器
  markdownScroller: Scroller = new Scroller() // Markdown的控制器
  @StorageProp('safeTop') // 顶部导航栏高度
  safeTop: number = 0
  @State // markdown文本
  content: string = ""
  @State // markdown配置
  markdownConfiguration: MarkdownConfiguration = new MarkdownConfiguration()
  @State // markdown插件
  markdownPlugin: MarkdownPlugin = new MarkdownPlugin()

  aboutToAppear(): void {
    // 写死加载 rawfile 下的行内图片对比用例（全量加载）
    this.content = getFileContextStr("ImageCompare/ImageInLine/Image_22.md")
    this.markdownPlugin = this.setImageCommonPluginInImage()
    this.markdownConfiguration = this.setCustomImageByMarkdownTheme()
  }

  build() {
    Column() {
      titleComponent(
        "行内图片对比页面(写死配置)",
        0xFF317AFF,
        true,
        this.safeTop
      )
      Scroll(this.scroller) {
        Column() {
          CJMarkdown({
            content: this.content,
            scroller: this.markdownScroller,
            config: this.markdownConfiguration,
            plugin: this.markdownPlugin
          })
        }
        .width('100%') // 对齐仓颉对比页内层Column width(100.percent)
        .padding(5) // 对齐仓颉对比页内层Column padding(5.0)：内容区两侧各收窄5，换行位置一致
        .backgroundColor(0xFFFFFFFF) // 对齐仓颉对比页内层白色背景
      }
      .align(Alignment.TopStart)
      .layoutWeight(1)
    }
    .alignItems(HorizontalAlign.Center)
    .backgroundColor(0xFFEAEAEA) // 对齐仓颉对比页外层灰色背景
  }

  /*
   * MarkdownTheme_custom对应的配置: 走MarkdownTheme旧API属性设置参数
   */
  setCustomImageByMarkdownTheme(): MarkdownConfiguration {
    let theme = new MarkdownTheme()
    theme.setImageResource($r('app.media.image_placeholder'))
    theme.setImageDownloadImage($r('app.media.icon_download'))
    theme.setImageFitType(ImageFit.Contain)
    theme.setImageMaximumWidth(2.0)
    theme.setImageFixedRatioWidth(0.5)
    theme.setImageMaxHeight(400)
    theme.setImageMaxWidth(200)
    theme.setImageBorderRadius(20)
    theme.setImageBorderWidth(3)
    theme.setImageBorderColor(Color.Green)
    theme.setIsAutoResize(true)
    theme.setImageMarginTop(30)
    theme.setImageMarginBottom(30)
    theme.setIsImageDownload(true)
    theme.setIsImageMixedLayout(false)
    theme.setImageDownloadImageWidthHeight(24)
    theme.setImageDownloadWidth(144)
    theme.setImageDownloadHeight(32)
    theme.setImageDownloadRadius(0)
    theme.setImageDownloadText("Download")
    theme.setImageDownloadTextSize(24)
    theme.setImageDownloadTextColor(Color.Blue)
    theme.setImageDownloadBackgroundColor(Color.Black)
    let config = new MarkdownConfiguration()
    config.setMarkdownTheme(theme)
    return config
  }

  /*
   * Image common plugin configuration
   */
  setImageCommonPluginInImage(): MarkdownPlugin {
    let plugin: MarkdownPlugin = new MarkdownPlugin()
    plugin.setIsHtmlPlugin(true) // Html插件
    plugin.setIsTaskListPlugin(true) // 任务列表插件
    plugin.setIsTocPlugin(true) // TOC插件
    plugin.setIsStrikethroughPlugin(true) // 删除线插件
    plugin.setIsTablePlugin(true) // 表格插件
    plugin.setIsLatexMathPlugin(true) // 数学公式插件
    plugin.setIsBlockAudioPlugin(true) // 音频插件
    plugin.setIsBlockVideoPlugin(true) // 视频插件
    plugin.setIsCodeListPlugin(true) // 代码块列表
    plugin.setIsLinkViewPlugin(true) // 链接单独块解析插件
    plugin.setIsLinkifyPlugin(true) // 自动链接插件
    plugin.setIsFootnotePlugin(true) // 脚注插件
    plugin.setIsImageCollectPlugin(true) // 图片视频url集合列表插件
    plugin.setIsImageStylePlugin(true) // 图片样式插件
    plugin.setIsImageSlidePlugin(true) // 图片banner插件
    plugin.setIsImageTextMixPlugin(true) // 图文不混排插件
    plugin.setIsDescListPlugin(true) // 描述列表插件
    plugin.setIsHeadIDPlugin(true) // 标题ID插件
    plugin.setIsSupPlugin(true) // 上标插件
    plugin.setIsSubPlugin(true) // 下标插件
    plugin.setIsEmojiPlugin(true, true) // emoji插件
    // NodeId插件与includeSourceSpans=2为ArkTS侧默认开启，无开关
    return plugin
  }
}
