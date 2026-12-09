import { titleComponent } from '../component/BaseComponent'
import { CJMarkdown,
  MarkdownConfiguration,
  MarkdownPlugin,
  MarkdownTheme,
  VideoTheme} from '@cangjie-tpc/markdown_arkui'
import { getFileContextStr } from '../utils/FileUtils'
import hilog from '@ohos.hilog'

/*
 * VideoTheme_custom_all对应的配置: 使用VideoTheme对象，整体属性生效，整体边距生效
 * 对齐ImageCompare用例 setCustomVideoByVideoThemeForAll
 */
@Entry
@Component
struct VideoComparePage {
  // ---------- 通用
  scroller: Scroller = new Scroller() // 滑动控制器
  markdownScroller: Scroller = new Scroller() // Markdown的控制器
  @StorageProp('safeTop') // 顶部导航栏高度
  safeTop: number = 0
  @State // markdown文本
  content: string = ""
  @State // markdown配置
  markdownConfiguration: MarkdownConfiguration = new MarkdownConfiguration()
  @State // markdown主题
  markdownTheme: MarkdownTheme = new MarkdownTheme()
  @State // markdown插件
  markdownPlugin: MarkdownPlugin = new MarkdownPlugin()

  aboutToAppear(): void {
    // 写死加载 rawfile 下的视频对比用例（全量加载）
    this.content = getFileContextStr("ImageCompare/Video/video_02.md")
    this.markdownPlugin = this.setVideoPluginInVideo(true)
    this.markdownConfiguration = this.setCustomVideoByVideoThemeForAll()
  }

  build() {
    Column() {
      titleComponent(
        "视频对比页面(写死配置)",
        0xFF317AFF,
        true,
        this.safeTop
      )
      Scroll(this.scroller) {
        Column() {
          CJMarkdown({
            content: this.content,
            scroller: this.markdownScroller,
            config: this.markdownConfiguration,
            plugin: this.markdownPlugin
          })
        }
        .width('100%') // 对齐仓颉对比页内层Column width(100.percent)
        .padding(5) // 对齐仓颉对比页内层Column padding(5.0)：内容区两侧各收窄5，换行位置一致
        .backgroundColor(0xFFFFFFFF) // 对齐仓颉对比页内层白色背景
      }
      .align(Alignment.TopStart)
      .layoutWeight(1)
    }
    .alignItems(HorizontalAlign.Center)
    .backgroundColor(0xFFEAEAEA) // 对齐仓颉对比页外层灰色背景
  }

  /*
   * VideoTheme_custom_all对应的配置: 使用VideoTheme对象，整体属性生效，整体边距生效
   */
  setCustomVideoByVideoThemeForAll(): MarkdownConfiguration {
    let theme = new MarkdownTheme()
    let themeVideo = new VideoTheme()
    themeVideo.setVideoBackgroundColor(Color.Orange)
    themeVideo.setVideoMargin({top: 10, right: 20, bottom: 10, left: 20})
    themeVideo.setVideoPadding({top: 10, right: 15, bottom: 10, left: 15})
    themeVideo.setVideoBorderRadius({topLeft: 5, topRight: 10, bottomLeft: 15, bottomRight: 20})
    themeVideo.setVideoBorderStyle(BorderStyle.Dashed)
    themeVideo.setVideoBorderWidth(3)
    themeVideo.setVideoBorderColor(Color.Red)
    themeVideo.setVideoPlaceholder($r('app.media.place_holder'))
    themeVideo.setVideoImageFitType(ImageFit.Contain)
    themeVideo.setVideoPlayIcon($r('app.media.play_circle_fill'))
    themeVideo.setVideoPlayIconWidth(220)
    themeVideo.setVideoPlayIconHeight(44)
    themeVideo.setVideoPlayIconFitType(ImageFit.Contain)
    themeVideo.setVideoTimeTextFontColor(Color.Green)
    themeVideo.setVideoTimeTextFontSize(28)
    themeVideo.setVideoTimeTextFontStyle(FontStyle.Normal)
    themeVideo.setVideoTimeTextFontWeight(FontWeight.Regular)
    themeVideo.setVideoTimeTextFontFamily("Hei")
    themeVideo.setVideoTimeTextLineHeight(40)
    themeVideo.setVideoTimeTextMarginRight(20)
    themeVideo.setVideoTimeTextMarginBottom(20)
    themeVideo.setVideoBottomLayoutVisible(true)
    themeVideo.setVideoBottomLayoutMarginTop(20)
    themeVideo.setVideoReleaseButtonVisible(true)
    themeVideo.setVideoReleaseButtonBackgroundColor(Color.White)
    themeVideo.setVideoReleaseButtonWidth(144)
    themeVideo.setVideoReleaseButtonHeight(44)
    themeVideo.setVideoReleaseButtonRadius({topLeft: 5, topRight: 10, bottomLeft: 15, bottomRight: 20})
    themeVideo.setVideoReleaseButtonIconTextGap(20)
    themeVideo.setVideoReleaseButtonIcon($r('app.media.video_release'))
    themeVideo.setVideoReleaseButtonIconWidth(36)
    themeVideo.setVideoReleaseButtonIconHeight(36)
    themeVideo.setVideoReleaseButtonText("发布")
    themeVideo.setVideoReleaseButtonTextFontColor(Color.Black)
    themeVideo.setVideoReleaseButtonTextFontSize(32)
    themeVideo.setVideoReleaseButtonTextFontStyle(FontStyle.Italic)
    themeVideo.setVideoReleaseButtonTextFontWeight(FontWeight.Lighter)
    themeVideo.setVideoReleaseButtonTextFontFamily("Hei")
    themeVideo.setVideoReleaseButtonTextLineHeight(44)
    themeVideo.setVideoDownloadButtonVisible(true)
    themeVideo.setVideoDownloadButtonBackgroundColor(Color.White)
    themeVideo.setVideoDownloadButtonWidth(144)
    themeVideo.setVideoDownloadButtonHeight(44)
    themeVideo.setVideoDownloadButtonRadius({topLeft: 5, topRight: 10, bottomLeft: 15, bottomRight: 20})
    themeVideo.setVideoDownloadButtonIconTextGap(16)
    themeVideo.setVideoDownloadButtonIcon($r('app.media.video_download'))
    themeVideo.setVideoDownloadButtonIconWidth(36)
    themeVideo.setVideoDownloadButtonIconHeight(36)
    themeVideo.setVideoDownloadButtonText("下载")
    themeVideo.setVideoDownloadButtonTextFontColor(Color.Black)
    themeVideo.setVideoDownloadButtonTextFontSize(32)
    themeVideo.setVideoDownloadButtonTextFontStyle(FontStyle.Normal)
    themeVideo.setVideoDownloadButtonTextFontWeight(FontWeight.Medium)
    themeVideo.setVideoDownloadButtonTextFontFamily("Hei")
    themeVideo.setVideoDownloadButtonTextLineHeight(44)
    theme.setVideoTheme(themeVideo)
    let config = new MarkdownConfiguration()
    config.setMarkdownTheme(theme)
    config.setVideoImageCallback(this.videoImageCallbackForImageCompare) // 视频占位图和宽高比和视频时长的回调
    return config
  }

  /*
   * Video plugin default configuration
   */
  setVideoPluginInVideo(setIsBlockVideoPlugin: boolean): MarkdownPlugin {
    let plugin: MarkdownPlugin = new MarkdownPlugin()
    plugin.setIsBlockVideoPlugin(setIsBlockVideoPlugin) // 视频插件
    plugin.setIsHtmlPlugin(true) // Html插件
    plugin.setIsTaskListPlugin(true) // 任务列表插件
    plugin.setIsTocPlugin(true) // TOC插件
    plugin.setIsStrikethroughPlugin(true) // 删除线插件
    plugin.setIsTablePlugin(true) // 表格插件
    plugin.setIsLatexMathPlugin(true) // 数学公式插件
    plugin.setIsBlockAudioPlugin(true) // 音频插件
    plugin.setIsCodeListPlugin(true) // 代码块列表
    plugin.setIsLinkViewPlugin(true) // 链接单独块解析插件
    plugin.setIsLinkifyPlugin(true) // 自动链接插件
    plugin.setIsFootnotePlugin(true) // 脚注插件
    plugin.setIsImageCollectPlugin(true) // 图片视频url集合列表插件
    plugin.setIsImageStylePlugin(true) // 图片样式插件
    plugin.setIsImageSlidePlugin(true) // 图片banner插件
    plugin.setIsImageTextMixPlugin(true) // 图文不混排插件
    return plugin
  }

  // 视频的图片替换回调（对齐ImageCompare用例 setVideoImageCallbackForImageCompare）
  videoImageCallbackForImageCompare(url: string, videoImageCallbackCallback: (imageUrl: string, aspectRatio: number, time: number) => void): void {
    videoImageCallbackCallback("https://img1.baidu.com/it/u=3379233618,2858127141&fm=253&fmt=auto&app=138&f=JPEG?w=500&h=765", 16 / 9, 200)
    hilog.error(1, "videoCompare", `视频的图片替换回调: ${url}`)
  }
}
