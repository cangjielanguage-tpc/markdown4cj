package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*
import ohos.hilog.*

/*
 * BlockQuoteTheme_custom_self对应的配置: 使用BlockQuoteTheme对象，各自属性生效
 * 注意：仓颉同包内顶层函数名全局唯一，不能与其他页面文件的配置函数重名
 */
func setCustomBlockQuoteByBlockQuoteThemeForSelf(context: StageContext): MarkdownConfiguration {
    let themeBlockQuote = BlockQuoteTheme()
    themeBlockQuote.setBlockQuoteBackgroundColor(Color.RED) // 引用块背景颜色: Red
    themeBlockQuote.setBlockQuoteMargin(Float64(30)) // 统一外边距
    themeBlockQuote.setBlockQuoteMargin(top: Float64(10), right: Float64(20), bottom: Float64(10), left: Float64(20)) // 四边外边距(后设置覆盖前面)
    themeBlockQuote.setBlockQuotePadding(Float64(20)) // 统一内边距
    themeBlockQuote.setBlockQuotePadding(top: Float64(5), right: Float64(10), bottom: Float64(5), left: Float64(10)) // 四边内边距(后设置覆盖前面)
    themeBlockQuote.setBlockQuoteRadius(Float64(90)) // 统一圆角
    themeBlockQuote.setBlockQuoteRadius(topLeft: Float64(0), topRight: Float64(20), bottomLeft: Float64(30), bottomRight: Float64(90)) // 四角圆角(后设置覆盖前面)
    themeBlockQuote.setBlockQuoteLeftBorderWidth(Float64(4)) // 引用块左侧边框宽度
    themeBlockQuote.setBlockQuoteLeftBorderColor(Color.BLUE) // 引用块左侧边框颜色: Blue
    themeBlockQuote.setBlockQuoteChildSpacing(Int64(15.0)) // 引用块子项间距
    let theme = MarkdownTheme()
    theme.setBlockQuoteTheme(themeBlockQuote)
    theme.setStageContext(context)
    let config = MarkdownConfiguration()
    config.setMarkdownTheme(theme)
    return config
}

/*
 * BlockQuote plugin default configuration
 * 注意：仓颉同包内顶层函数名全局唯一，不能与其他页面文件的插件函数重名
 */
func setBlockQuotePluginInBlockQuoteInBlockQuoteInBlockQuote(): Markdown {
    Hilog.error(123, "setBlockQuotePluginInBlockQuoteInBlockQuoteInBlockQuote", "setBlockQuotePluginInBlockQuoteInBlockQuoteInBlockQuote: 开始加载公共插件")
    let plugin = Markdown.builder()
    plugin.usePlugin(HtmlPlugin.create())
    plugin.usePlugin(TaskListPlugin.create())
    plugin.usePlugin(TocPlugin.create())
    plugin.usePlugin(StrikethroughPlugin.create())
    plugin.usePlugin(TablePlugin.create())
    plugin.usePlugin(LatexMathPluginV2.create())
    plugin.usePlugin(BlockAudioPlugin.create())
    plugin.usePlugin(BlockVideoPlugin.create())
    plugin.usePlugin(CodeListPlugin.create())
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
 * BlockQuoteTheme_custom_self 对比用例（块引用主题自定义）
 * 数据源: ImageCompare/BlockQuote/BQ_06.md（引用内分段，硬分段，中间空行）
 */
@HybridComponentEntry
@Component
class BlockQuoteThemeCustomSelfComparePage {
    @State
    var mdStr: String = ""
    var scroller: Scroller = Scroller()
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    var markdownPlugin: Markdown = setBlockQuotePluginInBlockQuoteInBlockQuoteInBlockQuote()

    protected override func aboutToAppear(): Unit {
        // 写死BlockQuoteTheme自定义主题配置
        if (let Some(stageCtx) <- GlobalContext.getContext()) {
            markdownConfiguration = setCustomBlockQuoteByBlockQuoteThemeForSelf(stageCtx)
        }
        // 写死加载 rawfile 下的块引用对比用例
        mdStr = loadRawfileText("ImageCompare/BlockQuote/BQ_06.md")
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
