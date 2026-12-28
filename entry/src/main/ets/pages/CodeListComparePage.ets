import { titleComponent } from '../component/BaseComponent'
import { CJMarkdown,
  MarkdownConfiguration,
  MarkdownPlugin,
  MarkdownTheme} from '@cangjie-tpc/markdown_arkui'
import { getFileContextStr } from '../utils/FileUtils'

/*
 * MarkdownTheme_custom对应的配置: 代码块图标/颜色/行号/全屏等自定义（对齐仓颉codelist_compare_page + ColdeList_01.md）
 */
@Entry
@Component
struct CodeListComparePage {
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
    // 写死加载 rawfile 下的组合代码块对比用例（全量加载）
    this.content = getFileContextStr("ImageCompare/CodeList/ColdeList_01.md")
    this.markdownPlugin = this.setCodeBlockPluginInCodeBlock()
    this.markdownConfiguration = this.setCustomCodeBlockByMarkdownTheme(getContext(this))
  }

  build() {
    Column() {
      titleComponent(
        "组合代码块对比页面(写死配置)",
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
    .width('100%')
    .height('100%')
    .backgroundColor(0xFFEAEAEA) // 对齐仓颉对比页外层灰色背景
  }

  /*
   * MarkdownTheme_custom对应的配置: 走MarkdownTheme属性设置参数 (旧API)
   */
  setCustomCodeBlockByMarkdownTheme(context: Context): MarkdownConfiguration {
    let theme: MarkdownTheme = new MarkdownTheme()
    theme.setContext(context) // 上下文
    theme.setIsDark(true) // 深色模式
    theme.setCodeFullScreenIcon($r('app.media.icon_CodeFullscreen'))
    theme.setCodeCopyIcon($r('app.media.icon_CodeCopy'))
    theme.setIsCodeBlockParserSync(true) // 围栏代码块代码高亮同步解析
    theme.setCodeBlockTextColor(Color.Blue) // 代码文本颜色: Blue
    theme.setCodeBlockTypeTextColor(Color.Red) // 代码块类型文本颜色: Red
    theme.setCodeBlockTypeTextStr("codeType") // 代码块类型显示文本
    theme.setCodeBlockTypeTextPadding(10) // 代码块类型文本内边距
    theme.setIconWidthAndHeight(60) // 代码块全屏、复制按钮宽高
    theme.setCodeBlockIconTextHide(false) // 代码块图标文本显示（浅色模式）
    theme.setCodeBlockLineNumberHide(false) // 代码块行号显示
    theme.setCodeBlockBackgroundColor(Color.Orange) // 代码块背景颜色: Orange
    theme.setCodeMultilineMargin(16) // 多行代码块外边距
    theme.setCodeBlockTypeface("Hei") // 代码块字体
    theme.setCodeBlockTextSize(26) // 代码块文本尺寸
    theme.setCodeBlockLineHeight(44) // 代码块文本行高
    theme.setCodeBlockRadius(16) // 代码块圆角
    theme.setIsCodeFullScreen(true) // 单独代码块全屏显示
    theme.setCodeMultilineRightMargin(25) // 多行代码块右边距
    let config = new MarkdownConfiguration()
    config.setMarkdownTheme(theme)
    return config
  }

  /*
   * CodeBlock common plugin configuration
   */
  setCodeBlockPluginInCodeBlock(): MarkdownPlugin {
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
    plugin.setIsLinkifyPlugin(true, []) // 自动链接插件
    plugin.setIsFootnotePlugin(true) // 脚注插件
    plugin.setIsImageCollectPlugin(true) // 图片视频url集合列表插件
    plugin.setIsImageStylePlugin(true) // 图片样式插件
    plugin.setIsImageSlidePlugin(true) // 图片banner插件
    plugin.setIsImageTextMixPlugin(true) // 图文不混排插件
    plugin.setIsDescListPlugin(true) // 定义列表插件
    plugin.setIsHeadIDPlugin(true) // 标题ID插件
    plugin.setIsSupPlugin(true) // 上标插件
    plugin.setIsSubPlugin(true) // 下标插件
    plugin.setIsEmojiPlugin(true, true) // Emoji插件（精简emoji表情）
    return plugin
  }
}
