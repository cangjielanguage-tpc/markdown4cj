package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

/*
 * MarkdownTheme_default对应的配置: 空设置（对齐ImageCompare用例 setDefaultHtmlByMarkdownTheme，场景case "not_load_HtmlPlugin"）
 * 注意：对齐OrderedListComparePage写法，原地修改传入的配置对象（整体替换@State引用可能导致子组件拿到旧配置）
 */
func setDefaultHtmlByMarkdownTheme(config: MarkdownConfiguration): Unit {
    let theme = MarkdownTheme()
    config.setMarkdownTheme(theme)
}

/*
 * Html plugin default configuration（对齐ImageCompare用例 setHtmlPluginInHtml，isHtmlPlugin=false时不加载HtmlPlugin）
 */
func setHtmlPluginInHtml(setIsHtmlPlugin: Bool): Markdown {
    let plugin = Markdown.builder()
    if (setIsHtmlPlugin) {
        plugin.usePlugin(HtmlPlugin.create())
    }
    plugin.usePlugin(BlockAudioPlugin.create())
    plugin.usePlugin(TaskListPlugin.create())
    plugin.usePlugin(TocPlugin.create())
    plugin.usePlugin(StrikethroughPlugin.create())
    plugin.usePlugin(TablePlugin.create())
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
 * HTML对比页面: 钉钉场景案例2数据源 dingding_04.md
 * 场景case "not_load_HtmlPlugin": 默认MarkdownTheme空配置 + 不加载HtmlPlugin，
 * 对比HTML内联标签(font)与HTML实体字符(&#8203;)未加载HtmlPlugin时的降级渲染效果
 */
@HybridComponentEntry
@Component
class HTMLComparePage {
    @State
    var mdStr: String = ""
    var scroller: Scroller = Scroller()
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    var markdownPlugin: Markdown = setHtmlPluginInHtml(false)

    protected override func aboutToAppear(): Unit {
        // 写死默认主题空配置（原地修改@State对象，对齐OrderedListComparePage写法）
        setDefaultHtmlByMarkdownTheme(markdownConfiguration)
        // 写死加载 rawfile 下的HTML用户场景对比用例（钉钉场景案例2）
        mdStr = loadRawfileText("ImageCompare/HTML/html_user/dingding_04.md")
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
