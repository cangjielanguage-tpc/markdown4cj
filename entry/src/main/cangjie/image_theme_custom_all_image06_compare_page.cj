package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

/*
 * ImageTheme_custom_all对应的配置: 使用ImageTheme对象，整体属性生效，整体边距生效
 * 数据源: ImageCompare/ImageInLine/Image_06.md（./Image/../image_01.jpg 本地相对路径）
 */
func setCustomImageByImageThemeForAllImage06(config: MarkdownConfiguration, context: StageContext): Unit {
    let themeImage = ImageTheme()
    themeImage.setImageMargin(top: Float64(10), right: Float64(20), bottom: Float64(10), left: Float64(20))
    themeImage.setImageMargin(Float64(20))
    themeImage.setImageBorderRadius(topLeft: Float64(5), topRight: Float64(10), bottomLeft: Float64(15), bottomRight: Float64(20))
    themeImage.setImageBorderRadius(Float64(20))
    themeImage.setImageBorderStyle(BorderStyle.Dashed)
    themeImage.setImageBorderWidth(Float64(3))
    themeImage.setImageBorderColor(Color.RED)
    themeImage.setImagePlaceholder(@r(app.media.image_placeholder))
    themeImage.setImageAutoResize(true)
    themeImage.setIsImageMixedLayout(false)
    themeImage.setImageMaximumWidth(Float64(1.5))
    themeImage.setImageFixedRatioWidth(Float64(0.8))
    themeImage.setImageMaxHeight(Float64(350))
    themeImage.setImageHeight(Float64(250))
    themeImage.setImageMaxWidth(Float64(250))
    themeImage.setImageWidth(Float64(200))
    themeImage.setImageFitType(ImageFit.Contain)
    themeImage.setImageBottomLayoutMarginTop(Float64(30))
    themeImage.setImageDownloadButtonVisible(true)
    themeImage.setImageDownloadButtonWidth(Float64(144))
    themeImage.setImageDownloadButtonHeight(Float64(32))
    themeImage.setImageDownloadButtonRadius(topLeft: Float64(10), topRight: Float64(15), bottomLeft: Float64(10), bottomRight: Float64(15))
    themeImage.setImageDownloadButtonRadius(Float64(15))
    themeImage.setImageDownloadButtonIcon(@r(app.media.icon_download))
    themeImage.setImageDownloadButtonIconWidth(Float64(16))
    themeImage.setImageDownloadButtonIconHeight(Float64(16))
    themeImage.setImageDownloadButtonIconTextGap(Float64(10))
    themeImage.setImageDownloadButtonBackgroundColor(Color.GREEN)
    themeImage.setImageDownloadButtonText("Download Image")
    themeImage.setImageDownloadButtonTextFontColor(Color.BLUE)
    themeImage.setImageDownloadButtonTextFontSize(Float64(32))
    themeImage.setImageDownloadButtonTextFontStyle(FontStyle.Italic)
    themeImage.setImageDownloadButtonTextFontWeight(FontWeight.Lighter)
    themeImage.setImageDownloadButtonTextFontFamily("Hei")
    themeImage.setImageDownloadButtonTextLineHeight(Float64(24))

    let theme = MarkdownTheme()
    theme.setImageTheme(themeImage)
    theme.setStageContext(context)
    config.setMarkdownTheme(theme)
}

/*
 * Image common plugin configuration
 * 注意：仓颉同包内顶层函数名全局唯一，不能与其他页面文件的 setImageCommonPluginInImage 重名
 */
func setImageCommonPluginInImageCustomAllImage06(): Markdown {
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
class ImageThemeCustomAllImage06ComparePage {
    @State
    var mdStr: String = ""
    var scroller: Scroller = Scroller()
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    var markdownPlugin: Markdown = setImageCommonPluginInImageCustomAllImage06()

    protected override func aboutToAppear(): Unit {
        // 写死ImageTheme自定义主题配置（原地修改@State对象，对齐既有页面写法）
        if (let Some(stageCtx) <- GlobalContext.getContext()) {
            setCustomImageByImageThemeForAllImage06(markdownConfiguration, stageCtx)
        }
        // 写死加载 rawfile 下的行内图片对比用例（本地相对路径图片）
        mdStr = loadRawfileText("ImageCompare/ImageInLine/Image_06.md")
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
