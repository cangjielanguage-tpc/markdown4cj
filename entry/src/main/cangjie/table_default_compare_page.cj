package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

/*
 * MarkdownTheme_default对应的配置: 空设置（仅设置默认主题）
 * 注意：仓颉同包内顶层函数名全局唯一，不能与 table_page.cj 中的配置函数重名
 */
func setDefaultTableByMarkdownThemeForCompare(config: MarkdownConfiguration, context: StageContext): Unit {
    let theme = MarkdownTheme()
    theme.setStageContext(context)
    config.setMarkdownTheme(theme)
}

/*
 * Table plugin default configuration - 加载表格插件
 * 注意：仓颉同包内顶层函数名全局唯一，不能与 table_page.cj 中的插件函数重名
 */
func setTablePluginInTableForCompare(): Markdown {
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
 * MarkdownTheme_default 对比用例（表格默认主题）
 * 数据源: ImageCompare/Table/table_09.md（表格单元格内行内图片+脚注定义）
 */
@HybridComponentEntry
@Component
class TableDefaultComparePage {
    @State
    var mdStr: String = ""
    var scroller: Scroller = Scroller()
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    var markdownPlugin: Markdown = setTablePluginInTableForCompare()

    protected override func aboutToAppear(): Unit {
        // 写死MarkdownTheme默认主题配置（原地修改@State对象，对齐既有页面写法）
        if (let Some(stageCtx) <- GlobalContext.getContext()) {
            setDefaultTableByMarkdownThemeForCompare(markdownConfiguration, stageCtx)
        }
        // 写死加载 rawfile 下的表格对比用例
        mdStr = loadRawfileText("ImageCompare/Table/table_09.md")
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
