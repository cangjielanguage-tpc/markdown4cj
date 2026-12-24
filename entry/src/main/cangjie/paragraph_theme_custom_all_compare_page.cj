package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

/*
 * ParagraphTheme_custom_all对应的配置: 使用ParagraphTheme对象，整体属性生效
 * 注意：仓颉同包内顶层函数名全局唯一，不能与 paragraph_page.cj 中的配置函数重名
 */
func setCustomParagraphByParagraphThemeForAllForCompare(config: MarkdownConfiguration, context: StageContext): Unit {
    let themeParagraph = ParagraphTheme()
    // 基础布局属性设置
    themeParagraph.setParagraphBackgroundColor(Color.PINK) // Pink
    themeParagraph.setParagraphMargin(top: Float64(10), right: Float64(20), bottom: Float64(10), left: Float64(20))
    themeParagraph.setParagraphMargin(Float64(30)) // 统一外边距(后设置覆盖前面)
    themeParagraph.setParagraphPadding(top: Float64(5), right: Float64(10), bottom: Float64(5), left: Float64(10))
    themeParagraph.setParagraphPadding(Float64(30)) // 统一内边距(后设置覆盖前面)
    themeParagraph.setParagraphTextFontColor(Color.BLUE) // Blue
    themeParagraph.setParagraphTextFontSize(Float64(28))
    themeParagraph.setParagraphTextFontStyle(FontStyle.Italic)
    themeParagraph.setParagraphTextFontWeight(FontWeight.Bold)
    themeParagraph.setParagraphTextFontFamily("Hei")
    themeParagraph.setParagraphTextLineHeight(Float64(32))
    themeParagraph.setParagraphTextLetterSpacing(Float64(5))
    let theme = MarkdownTheme()
    theme.setParagraphTheme(themeParagraph)
    theme.setStageContext(context)
    config.setMarkdownTheme(theme)
}

/*
 * paragraph plugin default configuration
 * 注意：仓颉同包内顶层函数名全局唯一，不能与 paragraph_page.cj 中的插件函数重名
 */
func setParagraphPluginInParagraphForCompare(): Markdown {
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
 * ParagraphTheme_custom_all 对比用例（段落主题整体自定义）
 * 数据源: ImageCompare/Paragraph/paragraph_01.md（长段落含斜体/下划线混排）
 */
@HybridComponentEntry
@Component
class ParagraphThemeCustomAllComparePage {
    @State
    var mdStr: String = ""
    var scroller: Scroller = Scroller()
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    var markdownPlugin: Markdown = setParagraphPluginInParagraphForCompare()

    protected override func aboutToAppear(): Unit {
        // 写死ParagraphTheme整体自定义主题配置（原地修改@State对象，对齐既有页面写法）
        if (let Some(stageCtx) <- GlobalContext.getContext()) {
            setCustomParagraphByParagraphThemeForAllForCompare(markdownConfiguration, stageCtx)
        }
        // 写死加载 rawfile 下的段落对比用例
        mdStr = loadRawfileText("ImageCompare/Paragraph/paragraph_01.md")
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
