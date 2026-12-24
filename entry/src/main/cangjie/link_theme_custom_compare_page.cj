package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

/*
 * MarkdownTheme_custom_linkImage对应的配置: 通过MarkdownTheme设置链接图片参数
 */
func setCustomLinkImageByMarkdownTheme(config: MarkdownConfiguration, context: StageContext): Unit {
    let theme = MarkdownTheme()
    theme.setStageContext(context)
    theme.setIsLinkStyle(true) // 链接以图片方式显示
    theme.setLinkCircleImageBackgroundColor(Color.RED) // 圆形链接主题背景颜色: Red
    theme.setLinkCircleImageButtonBackgroundColor(Color.GREEN) // 圆形链接控件背景颜色: Green
    theme.setLinkCircleImageTextSize(Float64(16)) // 圆形链接文字大小
    theme.setLinkCircleImageTextColor(Color.WHITE) // 圆形链接文字颜色: White
    theme.setLinkCircleImageRadius(Float64(25)) // 圆形链接半径
    theme.setLinkCircleImageMargin(Float64(8)) // 圆形链接左右外边距
    config.setMarkdownTheme(theme)
}

/*
 * Link plugin default configuration
 * 注意：仓颉同包内顶层函数名全局唯一，不能与 link_compare_page.cj 中的 setLinkPluginInLinkImage 重名
 */
func setLinkPluginInLinkThemeCustom(): Markdown {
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
 * MarkdownTheme_custom_linkImage 对比用例（链接图片主题自定义）
 * 数据源: ImageCompare/Link/Link_04.md（图片链接，图片可点击跳转）
 */
@HybridComponentEntry
@Component
class LinkThemeCustomComparePage {
    @State
    var mdStr: String = ""
    var scroller: Scroller = Scroller()
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    var markdownPlugin: Markdown = setLinkPluginInLinkThemeCustom()

    protected override func aboutToAppear(): Unit {
        // 写死MarkdownTheme链接图片自定义主题配置（原地修改@State对象，对齐既有页面写法）
        if (let Some(stageCtx) <- GlobalContext.getContext()) {
            setCustomLinkImageByMarkdownTheme(markdownConfiguration, stageCtx)
        }
        // 写死加载 rawfile 下的图片链接对比用例
        mdStr = loadRawfileText("ImageCompare/Link/Link_04.md")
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
