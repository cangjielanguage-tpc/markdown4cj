import { titleComponent } from '../component/BaseComponent'
import { CJMarkdown,
  FootnoteDefTheme,
  FootnoteRefTheme,
  MarkdownConfiguration,
  MarkdownPlugin,
  MarkdownTheme} from '@cangjie-tpc/markdown_arkui'
import { getFileContextStr } from '../utils/FileUtils'

/*
 * FootnoteDefTheme_FootnoteRefTheme_custom_all对应的配置: 通过FootnoteDefTheme/FootnoteRefTheme设置脚注参数
 * 对齐仓颉用例 setCustomFootnoteByFootnoteThemeForAll + setFootnotePluginInFootnote(true) + footnote_01.md
 */
@Entry
@Component
struct FootnoteThemeCustomAllComparePage {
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
    // 写死加载 rawfile 下的脚注对比用例（全量加载）
    this.content = getFileContextStr("ImageCompare/Footnote/footnote_01.md")
    this.markdownPlugin = this.setFootnotePluginInFootnote(true)
    this.markdownConfiguration = this.setCustomFootnoteByFootnoteThemeForAll()
  }

  build() {
    Column() {
      titleComponent(
        "脚注主题自定义对比页面(写死配置)",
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
   * FootnoteDefTheme_FootnoteRefTheme_custom_all对应的配置: 通过FootnoteDefTheme/FootnoteRefTheme设置脚注参数
   */
  setCustomFootnoteByFootnoteThemeForAll(): MarkdownConfiguration {
    let themeFootnoteDef = new FootnoteDefTheme()
    themeFootnoteDef.setFootnoteDefBackgroundColor(Color.Blue) // 脚注定义背景颜色: Blue
    themeFootnoteDef.setFootnoteDefMargin({ top: 10, right: 20, bottom: 10, left: 20 }) // 四边外边距
    themeFootnoteDef.setFootnoteDefMargin(15) // 统一外边距(后设置覆盖前面)
    themeFootnoteDef.setFootnoteDefPadding({ top: 5, right: 10, bottom: 5, left: 10 }) // 四边内边距
    themeFootnoteDef.setFootnoteDefPadding(8) // 统一内边距(后设置覆盖前面)
    let themeFootnoteRef = new FootnoteRefTheme()
    themeFootnoteRef.setFootnoteRefTextFontSize(14) // 脚注引用文本大小
    themeFootnoteRef.setFootnoteRefTextFontColor(Color.Blue) // 脚注引用文本颜色: Blue
    themeFootnoteRef.setFootnoteRefTextFontStyle(FontStyle.Italic) // 脚注引用文本斜体
    themeFootnoteRef.setFootnoteRefTextFontWeight(FontWeight.Bold) // 脚注引用文本加粗
    themeFootnoteRef.setFootnoteRefTextFontFamily("InvalidFont") // 脚注引用文本字体族: 无效字体走系统兜底
    themeFootnoteRef.setFootnoteRefTextLineHeight(20) // 脚注引用文本行高
    themeFootnoteRef.setFootnoteRefTextLetterSpacing(2) // 脚注引用文本字间距
    themeFootnoteRef.setFootnoteRefTextDecorationType(TextDecorationType.Underline) // 脚注引用文本下划线
    themeFootnoteRef.setFootnoteRefTextDecorationColor(Color.Red) // 脚注引用文本装饰颜色: Red
    themeFootnoteRef.setFootnoteRefTextDecorationStyle(TextDecorationStyle.DASHED) // 脚注引用文本装饰样式: DASHED
    themeFootnoteRef.setFootnoteRefTextBackgroundColor(Color.Yellow) // 脚注引用文本背景颜色: Yellow
    themeFootnoteRef.setFootnoteRefTextBackgroundRadius({ topLeft: 20, topRight: 20, bottomRight: 20, bottomLeft: 20 }) // 四角圆角
    themeFootnoteRef.setFootnoteRefTextBackgroundRadius(5) // 统一圆角(后设置覆盖前面)
    let theme = new MarkdownTheme()
    theme.setFootnoteDefTheme(themeFootnoteDef)
    theme.setFootnoteRefTheme(themeFootnoteRef)
    let config = new MarkdownConfiguration()
    config.setMarkdownTheme(theme)
    return config
  }

  /*
   * Footnote plugin default configuration - 加载脚注插件
   */
  setFootnotePluginInFootnote(isFootnotePlugin: boolean): MarkdownPlugin {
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
    plugin.setIsFootnotePlugin(isFootnotePlugin) // 脚注插件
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
