package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*
import ohos.hilog.*

/*
 * VideoTheme_custom_all对应的配置: 使用VideoTheme对象，整体属性生效，整体边距生效
 * 对齐VideoPage的写法：直接修改传入的配置对象（整体替换@State引用可能导致子组件拿到旧配置）
 */
func setCustomVideoByVideoThemeForAll(config: MarkdownConfiguration, context: StageContext): Unit {
    let themeVideo = VideoTheme()
    themeVideo.setVideoBackgroundColor(Color.ORANGE)
    themeVideo.setVideoMargin(top: Float64(10), right: Float64(20), bottom: Float64(10), left: Float64(20))
    themeVideo.setVideoMargin(Float64(20))
    themeVideo.setVideoPadding(top: Float64(10), right: Float64(15), bottom: Float64(10), left: Float64(15))
    themeVideo.setVideoPadding(Float64(15))
    themeVideo.setVideoBorderRadius(topLeft: Float64(5), topRight: Float64(10), bottomLeft: Float64(15), bottomRight: Float64(20))
    themeVideo.setVideoBorderRadius(Float64(10))
    themeVideo.setVideoBorderStyle(BorderStyle.Dashed)
    themeVideo.setVideoBorderWidth(Float64(3))
    themeVideo.setVideoBorderColor(Color.RED)
    themeVideo.setVideoPlaceholder(@r(app.media.place_holder))
    themeVideo.setVideoImageFitType(ImageFit.Contain)
    themeVideo.setVideoPlayIcon(@r(app.media.play_circle_fill))
    themeVideo.setVideoPlayIconWidth(Float64(220))
    themeVideo.setVideoPlayIconHeight(Float64(44))
    themeVideo.setVideoPlayIconFitType(ImageFit.Contain)
    themeVideo.setVideoTimeTextFontColor(Color.GREEN)
    themeVideo.setVideoTimeTextFontSize(Float64(28))
    themeVideo.setVideoTimeTextFontStyle(FontStyle.Normal)
    themeVideo.setVideoTimeTextFontWeight(FontWeight.W400)
    themeVideo.setVideoTimeTextFontFamily("Hei")
    themeVideo.setVideoTimeTextLineHeight(Float64(40))
    themeVideo.setVideoTimeTextMarginRight(Float64(20))
    themeVideo.setVideoTimeTextMarginBottom(Float64(20))
    themeVideo.setVideoBottomLayoutVisible(true)
    themeVideo.setVideoBottomLayoutMarginTop(Float64(20))
    themeVideo.setVideoReleaseButtonVisible(true)
    themeVideo.setVideoReleaseButtonBackgroundColor(Color.WHITE)
    themeVideo.setVideoReleaseButtonWidth(Float64(144))
    themeVideo.setVideoReleaseButtonHeight(Float64(44))
    themeVideo.setVideoReleaseButtonRadius(topLeft: Float64(5), topRight: Float64(10), bottomLeft: Float64(15), bottomRight: Float64(20))
    themeVideo.setVideoReleaseButtonRadius(Float64(10))
    themeVideo.setVideoReleaseButtonIconTextGap(Float64(20))
    themeVideo.setVideoReleaseButtonIcon(@r(app.media.video_release))
    themeVideo.setVideoReleaseButtonIconWidth(Float64(36))
    themeVideo.setVideoReleaseButtonIconHeight(Float64(36))
    themeVideo.setVideoReleaseButtonText("发布")
    themeVideo.setVideoReleaseButtonTextFontColor(Color.BLACK)
    themeVideo.setVideoReleaseButtonTextFontSize(Float64(32))
    themeVideo.setVideoReleaseButtonTextFontStyle(FontStyle.Italic)
    themeVideo.setVideoReleaseButtonTextFontWeight(FontWeight.W100)
    themeVideo.setVideoReleaseButtonTextFontFamily("Hei")
    themeVideo.setVideoReleaseButtonTextLineHeight(Float64(44))
    themeVideo.setVideoDownloadButtonVisible(true)
    themeVideo.setVideoDownloadButtonBackgroundColor(Color.WHITE)
    themeVideo.setVideoDownloadButtonWidth(Float64(144))
    themeVideo.setVideoDownloadButtonHeight(Float64(44))
    themeVideo.setVideoDownloadButtonRadius(topLeft: Float64(5), topRight: Float64(10), bottomLeft: Float64(15), bottomRight: Float64(20))
    themeVideo.setVideoDownloadButtonRadius(Float64(10))
    themeVideo.setVideoDownloadButtonIconTextGap(Float64(16))
    themeVideo.setVideoDownloadButtonIcon(@r(app.media.video_download))
    themeVideo.setVideoDownloadButtonIconWidth(Float64(36))
    themeVideo.setVideoDownloadButtonIconHeight(Float64(36))
    themeVideo.setVideoDownloadButtonText("下载")
    themeVideo.setVideoDownloadButtonTextFontColor(Color.BLACK)
    themeVideo.setVideoDownloadButtonTextFontSize(Float64(32))
    themeVideo.setVideoDownloadButtonTextFontStyle(FontStyle.Normal)
    themeVideo.setVideoDownloadButtonTextFontWeight(FontWeight.W500)
    themeVideo.setVideoDownloadButtonTextFontFamily("Hei")
    themeVideo.setVideoDownloadButtonTextLineHeight(Float64(44))
    let theme = MarkdownTheme.createDefault()
    theme.setVideoTheme(themeVideo)
    theme.setContext(context)
    config.setMarkdownTheme(theme)
    config.setVideoImageCallback(videoImageCallbackForImageCompare)
}

/*
 * 视频的图片替换回调（对齐ImageCompare用例）
 */
func videoImageCallbackForImageCompare(url: String, videoImageCallbackCallback: (String, Float64, Int64) -> Unit): Unit {
    videoImageCallbackCallback("https://img1.baidu.com/it/u=3379233618,2858127141&fm=253&fmt=auto&app=138&f=JPEG?w=500&h=765", 16.0 / 9.0, 200)
    Hilog.error(1, "videoCompare", "视频的图片替换回调: " + url)
}

/*
 * Video plugin default configuration
 */
func setVideoPluginInVideo(setIsBlockVideoPlugin: Bool): Markdown {
    let plugin = Markdown.builder()
    if (setIsBlockVideoPlugin) {
        plugin.usePlugin(BlockVideoPlugin.create())
    }
    plugin.usePlugin(HtmlPlugin.create())
    plugin.usePlugin(TaskListPlugin.create())
    plugin.usePlugin(TocPlugin.create())
    plugin.usePlugin(StrikethroughPlugin.create())
    plugin.usePlugin(TablePlugin.create())
    plugin.usePlugin(LatexMathPluginV2.create())
    plugin.usePlugin(BlockAudioPlugin.create())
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
class VideoComparePage {
    @State
    var mdStr: String = ""
    var scroller: Scroller = Scroller()
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    var markdownPlugin: Markdown = setVideoPluginInVideo(true)

    protected override func aboutToAppear(): Unit {
        // 写死的VideoTheme全量配置 + 视频图片替换回调（修改@State对象本身，对齐VideoPage写法）
        if (let Some(stageCtx) <- GlobalContext.getContext()) {
            setCustomVideoByVideoThemeForAll(markdownConfiguration, stageCtx)
        }
        // 写死加载 rawfile 下的视频对比用例
        mdStr = loadRawfileText("ImageCompare/Video/video_02.md")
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
