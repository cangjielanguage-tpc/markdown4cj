package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

/*
 * MarkdownTheme_default对应的配置: 空设置（代码块默认主题，对齐ImageCompare用例 setDefaultCodeBlockByMarkdownTheme）
 */
func setDefaultCodeBlockByMarkdownTheme(config: MarkdownConfiguration): Unit {
    let theme = MarkdownTheme()
    config.setMarkdownTheme(theme)
}

/*
 * CodeBlock plugin default configuration（对齐ImageCompare用例 setCodeBlockPluginInCodeBlock）
 */
func setCodeBlockPluginInCodeBlock(): Markdown {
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

@HybridComponentEntry
@Component
class CodeBlockFencedNotSyntaxHighlightComparePage {
    @State
    var mdStr: String = ""
    var scroller: Scroller = Scroller()
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    var markdownPlugin: Markdown = setCodeBlockPluginInCodeBlock()

    protected override func aboutToAppear(): Unit {
        // 写死默认主题空配置（原地修改@State对象，对齐LinkComparePage写法）
        setDefaultCodeBlockByMarkdownTheme(markdownConfiguration)
        // 写死加载 rawfile 下的围栏代码无代码类型对比用例
        mdStr = loadRawfileText("ImageCompare/CodeBlockFencedNotSyntaxHighlight/FNSH_08.md")
    }

    public func build() {
        Column {
            Scroll {
                Column {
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
                .justifyContent(FlexAlign.Start)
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
