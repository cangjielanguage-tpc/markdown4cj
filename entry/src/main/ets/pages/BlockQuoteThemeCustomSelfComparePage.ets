import { titleComponent } from '../component/BaseComponent'
import { CJMarkdown,
  BlockQuoteTheme,
  MarkdownConfiguration,
  MarkdownPlugin,
  MarkdownTheme} from '@cangjie-tpc/markdown_arkui'
import { getFileContextStr } from '../utils/FileUtils'

/*
 * BlockQuoteTheme_custom_self对应的配置: 使用BlockQuoteTheme对象，各自属性生效
 * 对齐BlockQuote用例 setCustomBlockQuoteByBlockQuoteThemeForSelf + BQ_06.md
 */
@Entry
@Component
struct BlockQuoteThemeCustomSelfComparePage {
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
    // 写死加载 rawfile 下的块引用对比用例（引用内分段，硬分段，中间空行）
    this.content = getFileContextStr("ImageCompare/BlockQuote/BQ_06.md")
    this.markdownPlugin = this.setBlockQuotePluginInBlockQuote()
    this.markdownConfiguration = this.setCustomBlockQuoteByBlockQuoteThemeForSelf()
  }

  build() {
    Column() {
      titleComponent(
        "BlockQuote主题自定义对比页面(写死配置)",
        0xFF317AFF,
        true,
        this.safeTop
      )
      Scroll(this.scroller) {
        Column() {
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
      }
      .align(Alignment.TopStart)
      .layoutWeight(1)
    }
    .alignItems(HorizontalAlign.Center)
    .backgroundColor(0xFFEAEAEA) // 对齐仓颉对比页外层灰色背景
  }

  /*
   * BlockQuoteTheme_custom_self对应的配置: 使用BlockQuoteTheme对象，各自属性生效
   */
  setCustomBlockQuoteByBlockQuoteThemeForSelf(): MarkdownConfiguration {
    let themeBlockQuote = new BlockQuoteTheme()
    themeBlockQuote.setBlockQuoteBackgroundColor(Color.Red) // 引用块背景颜色: Red
    themeBlockQuote.setBlockQuoteMargin(30) // 统一外边距
    themeBlockQuote.setBlockQuoteMargin({ top: 10, right: 20, bottom: 10, left: 20 }) // 四边外边距(后设置覆盖前面)
    themeBlockQuote.setBlockQuotePadding(20) // 统一内边距
    themeBlockQuote.setBlockQuotePadding({ top: 5, right: 10, bottom: 5, left: 10 }) // 四边内边距(后设置覆盖前面)
    themeBlockQuote.setBlockQuoteRadius(90) // 统一圆角
    themeBlockQuote.setBlockQuoteRadius({ topLeft: 0, topRight: 20, bottomLeft: 30, bottomRight: 90 }) // 四角圆角(后设置覆盖前面)
    themeBlockQuote.setBlockQuoteLeftBorderWidth(4) // 引用块左侧边框宽度
    themeBlockQuote.setBlockQuoteLeftBorderColor(Color.Blue) // 引用块左侧边框颜色: Blue
    themeBlockQuote.setBlockQuoteChildSpacing(15) // 引用块子项间距

    let theme = new MarkdownTheme()
    theme.setBlockQuoteTheme(themeBlockQuote)
    let config = new MarkdownConfiguration()
    config.setMarkdownTheme(theme)
    return config
  }

  /*
   * BlockQuote plugin default configuration
   */
  setBlockQuotePluginInBlockQuote(): MarkdownPlugin {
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
