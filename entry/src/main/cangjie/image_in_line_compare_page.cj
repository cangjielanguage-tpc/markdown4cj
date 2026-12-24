package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

/*
 * MarkdownTheme_custom对应的配置: 走MarkdownTheme旧API属性设置参数（对齐ImageCompare用例 setCustomImageByMarkdownTheme）
 */
func setCustomImageByMarkdownTheme(config: MarkdownConfiguration, context: StageContext): Unit {
    let theme = MarkdownTheme()
    theme.setStageContext(context)
    theme.setImageResource(@r(app.media.image_placeholder))
    theme.setImageDownloadImage(@r(app.media.icon_download))
    theme.setImageFitType(ImageFit.Contain)
    theme.setImageMaximumWidth(2.0)
    theme.setImageFixedRatioWidth(0.5)
    theme.setImageMaxHeight(400.0)
    theme.setImageMaxWidth(200.0)
    theme.setImageBorderRadius(20.0)
    theme.setImageBorderWidth(3.0)
    theme.setImageBorderColor(Color.GREEN)
    theme.setIsAutoResize(true)
    theme.setImageMarginTop(30.0)
    theme.setImageMarginBottom(30.0)
    theme.setIsImageDownload(true)
    theme.setIsImageMixedLayout(false)
    theme.setImageDownloadImageWidthHeight(24.0)
    theme.setImageDownloadWidth(144.0)
    theme.setImageDownloadHeight(32.0)
    theme.setImageDownloadRadius(0.0)
    theme.setImageDownloadText("Download")
    theme.setImageDownloadTextSize(24.0)
    theme.setImageDownloadTextColor(Color.BLUE)
    theme.setImageDownloadBackgroundColor(Color.BLACK)
    config.setMarkdownTheme(theme)
}

/*
 * Image common plugin configuration（对齐ImageCompare用例 setImageCommonPluginInImage）
 */
func setImageCommonPluginInImage(): Markdown {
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
class ImageInLineComparePage {
    @State
    var mdStr: String = ""
    var scroller: Scroller = Scroller()
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    var markdownPlugin: Markdown = setImageCommonPluginInImage()

    protected override func aboutToAppear(): Unit {
        // 写死图片自定义主题配置（原地修改@State对象，对齐OrderedListComparePage写法）
        if (let Some(stageCtx) <- GlobalContext.getContext()) {
            setCustomImageByMarkdownTheme(markdownConfiguration, stageCtx)
        }
        // 写死加载 rawfile 下的行内图片对比用例
        mdStr = loadRawfileText("ImageCompare/ImageInLine/Image_22.md")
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
