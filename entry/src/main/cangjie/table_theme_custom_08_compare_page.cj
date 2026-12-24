package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

/*
 * MarkdownTheme_custom对应的配置: 走MarkdownTheme旧API属性设置参数
 * 注意：仓颉同包内顶层函数名全局唯一，不能与 table_page.cj / table_theme_custom_compare_page.cj 中的配置函数重名
 */
func setCustomTableByMarkdownThemeFor08Compare(config: MarkdownConfiguration, context: StageContext): Unit {
    let theme = MarkdownTheme()
    theme.setStageContext(context)
    theme.setTableHeaderRowBackgroundColor(Color.ORANGE) // 表头背景: Orange
    theme.setTableTitleTextColor(Color.BLACK) // 表头文字: Black
    theme.setTableTextLineHeight(Float64(40))
    theme.setTableTitleTextSize(Float64(28))
    theme.setTableTitleLineHeight(Float64(44))
    theme.setTableContentTextColor(Color.BLUE) // 表体文字: Blue
    theme.setTableContentTextSize(Float64(22))
    theme.setTableContentTextLineHeight(Float64(30))
    theme.setTableRadius(Float64(20))
    theme.setTableMinTextWidth(Float64(30))
    theme.setTableMaxTextWidth(Float64(50))
    theme.setTableFirstColumnBold(true)
    theme.setTableScrollBarShow(true)
    theme.setTableScrollBarColor(Color.BLUE)
    theme.setTableOddRowBackgroundColor(Color.WHITE) // 表体奇数行背景: White
    theme.setTableBorderColor(Color.GRAY) // 表体边框: Gray
    theme.setTableBorderWidth(Float64(2))
    theme.setTableEvenRowBackgroundColor(Color.YELLOW) // 表体偶数行背景: Yellow
    theme.setTableCellPadding(Float64(10))
    config.setMarkdownTheme(theme)
}

/*
 * Table plugin custom configuration - 加载表格插件
 * 注意：仓颉同包内顶层函数名全局唯一，不能与 table_page.cj / table_theme_custom_compare_page.cj 中的插件函数重名
 */
func setTablePluginInTableThemeCustom08ForCompare(): Markdown {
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
 * MarkdownTheme_custom 对比用例-混合表格（表格主题自定义，走MarkdownTheme旧API属性设置参数）
 * 数据源: ImageCompare/Table/table_08.md（混合表格：单元格内链接/图片/列表/代码块/HTML/上下标/emoji/脚注）
 */
@HybridComponentEntry
@Component
class TableThemeCustom08ComparePage {
    @State
    var mdStr: String = ""
    var scroller: Scroller = Scroller()
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    var markdownPlugin: Markdown = setTablePluginInTableThemeCustom08ForCompare()

    protected override func aboutToAppear(): Unit {
        // 写死MarkdownTheme自定义主题配置（原地修改@State对象，对齐既有页面写法）
        if (let Some(stageCtx) <- GlobalContext.getContext()) {
            setCustomTableByMarkdownThemeFor08Compare(markdownConfiguration, stageCtx)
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
