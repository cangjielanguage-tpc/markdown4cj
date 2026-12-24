import { titleComponent } from '../component/BaseComponent'
import { CJMarkdown,
  MarkdownConfiguration,
  MarkdownPlugin,
  MarkdownTheme,
  TableTheme } from '@cangjie-tpc/markdown_arkui'
import { getFileContextStr } from '../utils/FileUtils'

/*
 * TableTheme_custom_self对应的配置: 使用TableTheme对象，各自边距生效
 * 对齐仓颉用例 setCustomTableByTableThemeForSelf + setTablePluginInTable(true) + table_08.md
 */
@Entry
@Component
struct TableThemeCustomSelfComparePage {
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
    this.markdownConfiguration = this.setCustomTableByTableThemeForSelf()
  }

  build() {
    Column() {
      titleComponent(
        "表格主题自定义对比页面-混合表格(TableTheme_custom_self)",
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
   * TableTheme_custom_self对应的配置: 使用TableTheme对象，各自边距生效
   */
  setCustomTableByTableThemeForSelf(): MarkdownConfiguration {
    let themeTable = new TableTheme()
    themeTable.setTableMargin(30) // 表格外边距
    themeTable.setTableMargin({ top: 10, right: 15, bottom: 20, left: 25 })
    themeTable.setTablePadding(10) // 表格内边距
    themeTable.setTablePadding({ top: 10, right: 15, bottom: 20, left: 25 })
    themeTable.setTableCellPadding(5) // 单元格内边距
    themeTable.setTableCellPadding({ top: 10, right: 15, bottom: 20, left: 25 })
    themeTable.setTableTitleBackgroundColor(Color.Orange) // 表头背景: Orange
    themeTable.setTableContentOddRowBackgroundColor(Color.Yellow) // 表体奇数行背景: Yellow
    themeTable.setTableContentEvenRowBackgroundColor(Color.White) // 表体行背景: White
    themeTable.setTableBorderStyle(BorderStyle.Solid)
    themeTable.setTableBorderColor(Color.Gray)
    themeTable.setTableBorderWidth(2)
    themeTable.setTableRadius(40) // 表格圆角
    themeTable.setTableRadius({ topLeft: 10, topRight: 15, bottomLeft: 20, bottomRight: 25 })
    themeTable.setTableScrollBarState(BarState.Off) // 滚动条状态
    themeTable.setTableScrollBarColor(Color.Black) // 滚动条颜色
    themeTable.setTableMinCellWidth(20) // 单元格最小宽度
    themeTable.setTableMaxCellWidth(50) // 单元格最大宽度
    themeTable.setTableFirstColumnIsBold(true) // 第一列加粗
    themeTable.setTableTitleTextFontColor(Color.Gray) // 表头文字颜色
    themeTable.setTableTitleTextFontSize(20) // 表头文字大小
    themeTable.setTableTitleTextFontStyle(FontStyle.Italic) // 表头文字样式
    themeTable.setTableTitleTextFontWeight(FontWeight.Lighter) // 表头文字粗细
    themeTable.setTableTitleTextFontFamily("Hei") // 表头文字字体族
    themeTable.setTableTitleTextLineHeight(30) // 表头文字行高
    themeTable.setTableTitleTextLetterSpacing(2) // 表头文字字间距
    themeTable.setTableContentTextFontColor(Color.Green) // 表体文字颜色
    themeTable.setTableContentTextFontSize(10) // 表体文字大小
    themeTable.setTableContentTextFontStyle(FontStyle.Italic) // 表体文字样式
    themeTable.setTableContentTextFontWeight(FontWeight.Bolder) // 表体文字粗细
    themeTable.setTableContentTextFontFamily("Hei") // 表体文字字体族
    themeTable.setTableContentTextLineHeight(20) // 表体文字行高
    themeTable.setTableContentTextLetterSpacing(3) // 表体文字字间距
    let theme = new MarkdownTheme()
    theme.setTableTheme(themeTable)
    let config = new MarkdownConfiguration()
    config.setMarkdownTheme(theme)
    return config
  }

  /*
   * Table plugin custom configuration - 加载表格插件
   * 对齐仓颉 setTablePluginInTable(true) 插件清单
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
