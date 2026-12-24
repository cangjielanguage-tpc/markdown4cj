package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

/*
 * TableTheme_custom_self对应的配置: 使用TableTheme对象，各自边距生效
 * 注意：仓颉同包内顶层函数名全局唯一，不能与 table_page.cj / table_theme_custom_compare_page.cj /
 * table_theme_custom_08_compare_page.cj 中的配置函数重名
 */
func setCustomTableByTableThemeForSelfCompare(config: MarkdownConfiguration, context: StageContext): Unit {
    let themeTable = TableTheme()
    themeTable.setTableMargin(Float64(30))
    themeTable.setTableMargin(top: Float64(10), right: Float64(15), bottom: Float64(20), left: Float64(25))
    themeTable.setTablePadding(Float64(10))
    themeTable.setTablePadding(top: Float64(10), right: Float64(15), bottom: Float64(20), left: Float64(25))
    themeTable.setTableCellPadding(Float64(5))
    themeTable.setTableCellPadding(top: Float64(10), right: Float64(15), bottom: Float64(20), left: Float64(25))
    themeTable.setTableTitleBackgroundColor(Color.ORANGE) // 表头背景: Orange
    themeTable.setTableContentOddRowBackgroundColor(Color.YELLOW) // 表体奇数行背景: Yellow
    themeTable.setTableContentEvenRowBackgroundColor(Color.WHITE) // 表体行背景: White
    themeTable.setTableBorderStyle(BorderStyle.Solid)
    themeTable.setTableBorderColor(Color.GRAY)
    themeTable.setTableBorderWidth(Float64(2))
    themeTable.setTableRadius(Float64(40))
    themeTable.setTableRadius(topLeft: Float64(10), topRight: Float64(15), bottomLeft: Float64(20), bottomRight: Float64(25))
    themeTable.setTableScrollBarState(BarState.Off)
    themeTable.setTableScrollBarColor(Color.BLACK)
    themeTable.setTableMinCellWidth(Float64(20))
    themeTable.setTableMaxCellWidth(Float64(50))
    themeTable.setTableFirstColumnIsBold(true)
    themeTable.setTableTitleTextFontColor(Color.GRAY)
    themeTable.setTableTitleTextFontSize(Float64(20))
    themeTable.setTableTitleTextFontStyle(FontStyle.Italic)
    themeTable.setTableTitleTextFontWeight(FontWeight.Lighter)
    themeTable.setTableTitleTextFontFamily("Hei")
    themeTable.setTableTitleTextLineHeight(Float64(30))
    themeTable.setTableTitleTextLetterSpacing(Float64(2))
    themeTable.setTableContentTextFontColor(Color.GREEN)
    themeTable.setTableContentTextFontSize(Float64(10))
    themeTable.setTableContentTextFontStyle(FontStyle.Italic)
    themeTable.setTableContentTextFontWeight(FontWeight.Bolder)
    themeTable.setTableContentTextFontFamily("Hei")
    themeTable.setTableContentTextLineHeight(Float64(20))
    themeTable.setTableContentTextLetterSpacing(Float64(3))

    let theme = MarkdownTheme()
    theme.setTableTheme(themeTable)
    theme.setContext(context)
    config.setMarkdownTheme(theme)
}

/*
 * Table plugin custom configuration - 加载表格插件（启用表格）
 * 注意：仓颉同包内顶层函数名全局唯一，不能与其他页面文件中的插件函数重名
 */
func setTablePluginInTableThemeCustomSelfForCompare(): Markdown {
    let plugin = Markdown.builder()
    plugin.usePlugin(TablePlugin.create())
    plugin.usePlugin(HtmlPlugin.create())
    plugin.usePlugin(TaskListPlugin.create())
    plugin.usePlugin(TocPlugin.create())
    plugin.usePlugin(StrikethroughPlugin.create())
    plugin.usePlugin(BlockAudioPlugin.create())
    plugin.usePlugin(BlockVideoPlugin.create())
    plugin.usePlugin(CodeListPlugin.create())
    plugin.usePlugin(LatexMathPluginV2.create())
    plugin.usePlugin(LinkViewPlugin.create())
    plugin.usePlugin(LinkifyPlugin.create([]))
    plugin.usePlugin(FootnotePlugin.create())
    plugin.usePlugin(ImageCollectPlugin.create())
    plugin.usePlugin(ImageStylePlugin.create())
    plugin.usePlugin(ImageSlidePlugin.create())
    plugin.usePlugin(ImageTextMixPlugin.create())
    plugin.usePlugin(DescListPlugin.create())
    plugin.usePlugin(IdHeadingPlugin.create())
    plugin.usePlugin(SupPlugin.create())
    plugin.usePlugin(SubPlugin.create())
    plugin.usePlugin(EmojiPlugin.create(true))
    plugin.usePlugin(NodeIdPlugin.create())
    plugin.includeSourceSpans(2)
    return plugin.build()
}

/*
 * TableTheme_custom_self 对比用例-混合表格（TableTheme对象自定义主题）
 * 数据源: ImageCompare/Table/table_08.md（混合表格：单元格内链接/图片/列表/代码块/HTML/上下标/emoji/脚注）
 */
@HybridComponentEntry
@Component
class TableThemeCustomSelfComparePage {
    @State
    var mdStr: String = ""
    var scroller: Scroller = Scroller()
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    var markdownPlugin: Markdown = setTablePluginInTableThemeCustomSelfForCompare()

    protected override func aboutToAppear(): Unit {
        // 写死TableTheme自定义主题配置（原地修改@State对象，对齐既有页面写法）
        if (let Some(stageCtx) <- GlobalContext.getContext()) {
            setCustomTableByTableThemeForSelfCompare(markdownConfiguration, stageCtx)
        }
        // 写死加载 rawfile 下的表格对比用例
        mdStr = loadRawfileText("ImageCompare/Table/table_08.md")
    }

    protected override func aboutToDisappear(): Unit {
        // 兜底：桥接层卸载链 unloadFunc() 不传 id，宏生成的 removeHybridPage(id) 失效，
        // 页面实例永久留在 CJPageEntry.entries_ 进程级注册表（实测 ~2.5MB/页，GC 0 回收）。
        // 注册 key 即本页面实例的 id()（宏生成 load() 的返回值），销毁时主动移除自己防整页对象图被钉住。
        CJPageEntry.getInstance().removeHybridPage(this.id())
    }

    public func build() {
        Column {
            Scroll(this.scroller) {
                Column {
                    MarkdownComponent(
                        output: mdStr,
                        isInputEnded: true,
                        incrementalAnalysis: false,
                        scroller: scroller,
                        markdownConfiguration: markdownConfiguration,
                        markdownPlugin: markdownPlugin
                    )
                }
                .width(100.percent)
                .padding(5.0)
                .backgroundColor(0xFFFFFFFF)
            }
            .scrollable(ScrollDirection.Vertical)
            .align(Alignment.Top)
            .layoutWeight(1)
        }
        .width(100.percent)
        .layoutWeight(1)
        .backgroundColor(0xFFEAEAEA)
        .justifyContent(FlexAlign.Start)
    }
}
