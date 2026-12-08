package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

/*
 * MarkdownTheme_default对应的配置: 空设置（对齐ImageCompare用例 setDefaultImageByMarkdownTheme）
 * 注意：仓颉同包内顶层函数名全局唯一，不能与其他页面文件的 setImageCommonPluginInImage 重名
 */
func setDefaultImageStyleNetByMarkdownTheme(config: MarkdownConfiguration): Unit {
    let theme = MarkdownTheme()
    config.setMarkdownTheme(theme)
}

/*
 * Image common plugin configuration（对齐ImageCompare用例 setImageCommonPluginInImage）
 * 注意：仓颉同包内顶层函数名全局唯一，不能与其他页面文件的 setImageCommonPluginInImage 重名
 */
func setImageCommonPluginInImageStyleNet(): Markdown {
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
 * MarkdownTheme_default 对比用例（图片网络图默认主题）
 * 数据源: ImageCompare/ImageStyleNet/Net_01.md（网络图片默认渲染）
 */
@HybridComponentEntry
@Component
class ImageStyleNetComparePage {
    @State
    var mdStr: String = ""
    var scroller: Scroller = Scroller()
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    var markdownPlugin: Markdown = setImageCommonPluginInImageStyleNet()

    protected override func aboutToAppear(): Unit {
        // 写死空主题配置（MarkdownTheme_default场景：空的MarkdownTheme对象）
        setDefaultImageStyleNetByMarkdownTheme(markdownConfiguration)
        // 写死加载 rawfile 下的网络图片对比用例
        mdStr = loadRawfileText("ImageCompare/ImageStyleNet/Net_01.md")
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
