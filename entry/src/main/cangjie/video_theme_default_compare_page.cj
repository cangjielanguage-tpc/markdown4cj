package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

/*
 * VideoTheme_default对应的配置: 默认设置
 * 注意：仓颉同包内顶层函数名全局唯一，插件直接复用 video_compare_page.cj 中的 setVideoPluginInVideo
 */
func setDefaultVideoByVideoTheme(): MarkdownConfiguration {
    let themeVideo = VideoTheme()
    themeVideo.setVideoPlaceholder(@r(app.media.video_placeholder))
    themeVideo.setVideoPlayIcon(@r(app.media.video_play_circle_fill))
    let theme = MarkdownTheme()
    theme.setVideoTheme(themeVideo)
    let config = MarkdownConfiguration()
    config.setMarkdownTheme(theme)
    return config
}

/*
 * VideoTheme_default 对比用例（视频默认VideoTheme）
 * 数据源: ImageCompare/Video/video_23.md（无HTML原生视频写法-标题下方）
 */
@HybridComponentEntry
@Component
class VideoThemeDefaultComparePage {
    @State
    var mdStr: String = ""
    var scroller: Scroller = Scroller()
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    var markdownPlugin: Markdown = setVideoPluginInVideo(true)

    protected override func aboutToAppear(): Unit {
        // VideoTheme_default默认设置（aboutToAppear阶段首帧前赋值@State，安全）
        markdownConfiguration = setDefaultVideoByVideoTheme()
        // 写死加载 rawfile 下的视频对比用例
        mdStr = loadRawfileText("ImageCompare/Video/video_23.md")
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
