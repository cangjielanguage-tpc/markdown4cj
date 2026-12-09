import { titleComponent } from '../component/BaseComponent'
import { CJMarkdown,
  MarkdownConfiguration,
  MarkdownPlugin,
  MarkdownTheme} from '@cangjie-tpc/markdown_arkui'
import { getFileContextStr } from '../utils/FileUtils'

/*
 * MarkdownTheme_custom对应的配置: 走MarkdownTheme旧API属性设置参数
 * 对齐仓颉用例 setCustomTableByMarkdownThemeFor08Compare + setTablePluginInTable(true) + table_08.md
 */
@Entry
@Component
struct TableThemeCustom08ComparePage {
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
    // 写死加载 rawfile 下的表格对比用例（全量加载）
    this.content = getFileContextStr("ImageCompare/Table/table_08.md")
    this.markdownPlugin = this.setTablePluginInTable(true)
    this.markdownConfiguration = this.setCustomTableByMarkdownTheme()
  }

  build() {
    Column() {
      titleComponent(
        "表格主题自定义对比页面-混合表格(MarkdownTheme_custom)",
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
   * MarkdownTheme_custom对应的配置: 走MarkdownTheme旧API属性设置参数
   */
  setCustomTableByMarkdownTheme(): MarkdownConfiguration {
    let theme = new MarkdownTheme()
    theme.setTableHeaderRowBackgroundColor(Color.Orange) // 表头背景: Orange
    theme.setTableTitleTextColor(Color.Black) // 表头文字: Black
    theme.setTableTextLineHeight(40)
    theme.setTableTitleTextSize(28)
    theme.setTableTitleLineHeight(44)
    theme.setTableContentTextColor(Color.Blue) // 表体文字: Blue
    theme.setTableContentTextSize(22)
    theme.setTableContentTextLineHeight(30)
    theme.setTableRadius(20)
    theme.setTableMinTextWidth(30)
    theme.setTableMaxTextWidth(50)
    theme.setTableFirstColumnBold(true)
    theme.setTableScrollBarShow(true)
    theme.setTableScrollBarColor(Color.Blue)
    theme.setTableOddRowBackgroundColor(Color.White) // 表体奇数行背景: White
    theme.setTableBorderColor(Color.Gray) // 表体边框: Gray
    theme.setTableBorderWidth(2)
    theme.setTableEvenRowBackgroundColor(Color.Yellow) // 表体偶数行背景: Yellow
    theme.setTableCellPadding(10)
    let config = new MarkdownConfiguration()
    config.setMarkdownTheme(theme)
    return config
  }

  /*
   * Table plugin custom configuration - 加载表格插件
   */
  setTablePluginInTable(setIsTablePlugin: boolean): MarkdownPlugin {
    let plugin: MarkdownPlugin = new MarkdownPlugin()
    plugin.setIsTablePlugin(setIsTablePlugin) // 表格插件
    plugin.setIsHtmlPlugin(true) // Html插件
    plugin.setIsTaskListPlugin(true) // 任务列表插件
    plugin.setIsTocPlugin(true) // TOC插件
    plugin.setIsStrikethroughPlugin(true) // 删除线插件
    plugin.setIsBlockAudioPlugin(true) // 音频插件
    plugin.setIsBlockVideoPlugin(true) // 视频插件
    plugin.setIsCodeListPlugin(true) // 代码块列表
    plugin.setIsLatexMathPlugin(true) // 数学公式插件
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
