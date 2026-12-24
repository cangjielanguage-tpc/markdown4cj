package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

/*
 * ImageTheme_default对应的配置: 默认设置（对齐ImageCompare用例 setDefaultImageByImageTheme）
 * 注意：对齐OrderedListComparePage写法，原地修改传入的配置对象（整体替换@State引用可能导致子组件拿到旧配置）
 */
func setDefaultImageByImageTheme(config: MarkdownConfiguration): Unit {
    let themeImage = ImageTheme()
    let theme = MarkdownTheme()
    theme.setImageTheme(themeImage)
    config.setMarkdownTheme(theme)
}

/*
 * Image plugin default configuration（对齐ImageCompare用例 setImagePluginInImage）
 * setIsImageCollectPlugin=false时不加载ImageCollectPlugin（not_load_ImageCollectPlugin场景）
 * 注意：仓颉同包内顶层函数名全局唯一，不能与其他页面文件的插件函数重名
 */
func setImagePluginInImage(setIsImageTextMixPlugin: Bool, setIsImageStylePlugin: Bool, setIsImageCollectPlugin: Bool): Markdown {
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
    if (setIsImageCollectPlugin) {
        plugin.usePlugin(ImageCollectPlugin.create())
    }
    if (setIsImageStylePlugin) {
        plugin.usePlugin(ImageStylePlugin.create())
    }
    plugin.usePlugin(ImageSlidePlugin.create())
    if (setIsImageTextMixPlugin) {
        plugin.usePlugin(ImageTextMixPlugin.create())
    }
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
 * not_load_ImageCollectPlugin 对比用例
 * 场景case "not_load_ImageCollectPlugin": ImageTheme默认设置 + setImagePluginInImage(true, true, false)不加载ImageCollectPlugin，
 * 对比网络图片带style样式（Net_14.md）在未加载图片集合插件时的渲染效果
 */
@HybridComponentEntry
@Component
class NotLoadImageCollectComparePage {
    @State
    var mdStr: String = ""
    var scroller: Scroller = Scroller()
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    var markdownPlugin: Markdown = setImagePluginInImage(true, true, false)

    protected override func aboutToAppear(): Unit {
        // 写死ImageTheme默认配置（ImageTheme_default场景：默认ImageTheme对象，原地修改@State对象）
        setDefaultImageByImageTheme(markdownConfiguration)
        // 写死加载 rawfile 下的网络图片带style样式对比用例
        mdStr = loadRawfileText("ImageCompare/ImageStyleNet/Net_14.md")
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
