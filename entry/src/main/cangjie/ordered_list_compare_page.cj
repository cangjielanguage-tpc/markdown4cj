package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

/*
 * MarkdownTheme_default对应的配置: 空设置（对齐ImageCompare用例 setDefaultOrderedListByMarkdownTheme）
 */
func setDefaultOrderedListByMarkdownTheme(config: MarkdownConfiguration): Unit {
    let theme = MarkdownTheme()
    config.setMarkdownTheme(theme)
}

/*
 * TaskList plugin default configuration（对齐ImageCompare用例 setTaskListPluginInOrderedList，isTaskListPlugin=false）
 */
func setTaskListPluginInOrderedList(isTaskListPlugin: Bool): Markdown {
    let plugin = Markdown.builder()
    plugin.usePlugin(HtmlPlugin.create())
    if (isTaskListPlugin) {
        plugin.usePlugin(TaskListPlugin.create())
    }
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
class OrderedListComparePage {
    @State
    var mdStr: String = ""
    var scroller: Scroller = Scroller()
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    var markdownPlugin: Markdown = setTaskListPluginInOrderedList(false)

    protected override func aboutToAppear(): Unit {
        // 写死默认主题空配置（原地修改@State对象，对齐VideoPage写法）
        setDefaultOrderedListByMarkdownTheme(markdownConfiguration)
        // 写死加载 rawfile 下的有序列表对比用例
        mdStr = loadRawfileText("ImageCompare/OrderedList/OList_13.md")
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
