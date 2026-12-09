import { titleComponent } from '../component/BaseComponent'
import { CJMarkdown,
  MarkdownConfiguration,
  MarkdownPlugin,
  MarkdownTheme,
  ParagraphTheme} from '@cangjie-tpc/markdown_arkui'
import { getFileContextStr } from '../utils/FileUtils'

/*
 * ParagraphTheme_custom_all对应的配置: 使用ParagraphTheme对象，整体属性生效
 * 对齐仓颉用例 setCustomParagraphByParagraphThemeForAll + setParagraphPluginInParagraph() + paragraph_01.md
 */
@Entry
@Component
struct ParagraphThemeCustomAllComparePage {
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
    // 写死加载 rawfile 下的段落对比用例（全量加载）
    this.content = getFileContextStr("ImageCompare/Paragraph/paragraph_01.md")
    this.markdownPlugin = this.setParagraphPluginInParagraph()
    this.markdownConfiguration = this.setCustomParagraphByParagraphThemeForAll()
  }

  build() {
    Column() {
      titleComponent(
        "段落主题自定义对比页面(写死配置)",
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
   * ParagraphTheme_custom_all对应的配置: 使用ParagraphTheme对象，整体属性生效
   */
  setCustomParagraphByParagraphThemeForAll(): MarkdownConfiguration {
    let themeParagraph = new ParagraphTheme()
    // 基础布局属性设置
    themeParagraph.setParagraphBackgroundColor(Color.Pink) // Pink
    themeParagraph.setParagraphMargin({ top: 10, right: 20, bottom: 10, left: 20 }) // 四边外边距
    themeParagraph.setParagraphMargin(30) // 统一外边距(后设置覆盖前面)
    themeParagraph.setParagraphPadding({ top: 5, right: 10, bottom: 5, left: 10 }) // 四边内边距
    themeParagraph.setParagraphPadding(30) // 统一内边距(后设置覆盖前面)
    themeParagraph.setParagraphTextFontColor(Color.Blue) // Blue
    themeParagraph.setParagraphTextFontSize(28) // 段落文本大小
    themeParagraph.setParagraphTextFontStyle(FontStyle.Italic) // 段落文本斜体
    themeParagraph.setParagraphTextFontWeight(FontWeight.Bold) // 段落文本加粗
    themeParagraph.setParagraphTextFontFamily("Hei") // 段落文本字体族: 无效字体走系统兜底
    themeParagraph.setParagraphTextLineHeight(32) // 段落文本行高
    themeParagraph.setParagraphTextLetterSpacing(5) // 段落文本字间距
    let theme = new MarkdownTheme()
    theme.setParagraphTheme(themeParagraph)
    let config = new MarkdownConfiguration()
    config.setMarkdownTheme(theme)
    return config
  }

  /*
   * paragraph plugin default configuration - 加载段落相关插件
   */
  setParagraphPluginInParagraph(): MarkdownPlugin {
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
