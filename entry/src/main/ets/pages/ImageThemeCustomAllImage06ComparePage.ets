import { titleComponent } from '../component/BaseComponent'
import { CJMarkdown,
  ImageTheme,
  MarkdownConfiguration,
  MarkdownPlugin,
  MarkdownTheme} from '@cangjie-tpc/markdown_arkui'
import { getFileContextStr } from '../utils/FileUtils'

/*
 * ImageTheme_custom_all对应的配置: 使用ImageTheme对象，整体属性生效，整体边距生效
 * 对齐ImageCompare用例 setCustomImageByImageThemeForAll + Image_06.md（本地相对路径图片）
 */
@Entry
@Component
struct ImageThemeCustomAllImage06ComparePage {
  // ---------- 通用
  scroller: Scroller = new Scroller() // 滑动控制器
  markdownScroller: Scroller = new Scroller() // Markdown的控制器
  @StorageProp('safeTop') // 顶部导航栏高度
  safeTop: number = 0
  @State // markdown文本
  content: string = ""
  @State // markdown配置
  markdownConfiguration: MarkdownConfiguration = new MarkdownConfiguration()
  @State // markdown插件
  markdownPlugin: MarkdownPlugin = new MarkdownPlugin()

  aboutToAppear(): void {
    // 写死加载 rawfile 下的行内图片对比用例（本地相对路径图片：./Image/../image_01.jpg）
    this.content = getFileContextStr("ImageCompare/ImageInLine/Image_06.md")
    this.markdownPlugin = this.setImageCommonPluginInImage()
    this.markdownConfiguration = this.setCustomImageByImageThemeForAll()
  }

  build() {
    Column() {
      titleComponent(
        "ImageTheme自定义对比-全属性生效-本地相对路径(写死配置)",
        0xFF317AFF,
        true,
        this.safeTop
      )
      Scroll(this.scroller) {
        Column() {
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
      }
      .align(Alignment.TopStart)
      .layoutWeight(1)
    }
    .alignItems(HorizontalAlign.Center)
    .backgroundColor(0xFFEAEAEA) // 对齐仓颉对比页外层灰色背景
  }

  /*
   * ImageTheme_custom_all对应的配置: 使用ImageTheme对象，整体属性生效，整体边距生效
   */
  setCustomImageByImageThemeForAll(): MarkdownConfiguration {
    let themeImage = new ImageTheme()
    themeImage.setImageMargin({ top: 10, right: 20, bottom: 10, left: 20 })
    themeImage.setImageMargin(20)
    themeImage.setImageBorderRadius({ topLeft: 5, topRight: 10, bottomLeft: 15, bottomRight: 20 })
    themeImage.setImageBorderRadius(20)
    themeImage.setImageBorderStyle(BorderStyle.Dashed)
    themeImage.setImageBorderWidth(3)
    themeImage.setImageBorderColor(Color.Red)
    themeImage.setImagePlaceholder($r('app.media.image_placeholder'))
    themeImage.setImageAutoResize(true)
    themeImage.setIsImageMixedLayout(false)
    themeImage.setImageMaximumWidth(1.5)
    themeImage.setImageFixedRatioWidth(0.8)
    themeImage.setImageMaxHeight(350)
    themeImage.setImageHeight(250)
    themeImage.setImageMaxWidth(250)
    themeImage.setImageWidth(200)
    themeImage.setImageFitType(ImageFit.Contain)
    themeImage.setImageBottomLayoutMarginTop(30)
    themeImage.setImageDownloadButtonVisible(true)
    themeImage.setImageDownloadButtonWidth(144)
    themeImage.setImageDownloadButtonHeight(32)
    themeImage.setImageDownloadButtonRadius({ topLeft: 10, topRight: 15, bottomLeft: 10, bottomRight: 15 })
    themeImage.setImageDownloadButtonRadius(15)
    themeImage.setImageDownloadButtonIcon($r('app.media.icon_download'))
    themeImage.setImageDownloadButtonIconWidth(16)
    themeImage.setImageDownloadButtonIconHeight(16)
    themeImage.setImageDownloadButtonIconTextGap(10)
    themeImage.setImageDownloadButtonBackgroundColor(Color.Green)
    themeImage.setImageDownloadButtonText("Download Image")
    themeImage.setImageDownloadButtonTextFontColor(Color.Blue)
    themeImage.setImageDownloadButtonTextFontSize(32)
    themeImage.setImageDownloadButtonTextFontStyle(FontStyle.Italic)
    themeImage.setImageDownloadButtonTextFontWeight(FontWeight.Lighter)
    themeImage.setImageDownloadButtonTextFontFamily("Hei")
    themeImage.setImageDownloadButtonTextLineHeight(24)

    let theme = new MarkdownTheme()
    theme.setImageTheme(themeImage)
    let config = new MarkdownConfiguration()
    config.setMarkdownTheme(theme)
    return config
  }

  /*
   * Image common plugin configuration
   */
  setImageCommonPluginInImage(): MarkdownPlugin {
    let plugin: MarkdownPlugin = new MarkdownPlugin()
    plugin.setIsHtmlPlugin(true) // Html插件
    plugin.setIsTaskListPlugin(true) // 任务列表插件
    plugin.setIsTocPlugin(true) // TOC插件
    plugin.setIsStrikethroughPlugin(true) // 删除线插件
    plugin.setIsTablePlugin(true) // 表格插件
    plugin.setIsLatexMathPlugin(true) // 数学公式插件
    plugin.setIsBlockAudioPlugin(true) // 音频插件
    plugin.setIsBlockVideoPlugin(true) // 视频插件
    plugin.setIsCodeListPlugin(true) // 代码块列表
    plugin.setIsLinkViewPlugin(true) // 链接单独块解析插件
    plugin.setIsLinkifyPlugin(true) // 自动链接插件
    plugin.setIsFootnotePlugin(true) // 脚注插件
    plugin.setIsImageCollectPlugin(true) // 图片视频url集合列表插件
    plugin.setIsImageStylePlugin(true) // 图片样式插件
    plugin.setIsImageSlidePlugin(true) // 图片banner插件
    plugin.setIsImageTextMixPlugin(true) // 图文不混排插件
    plugin.setIsDescListPlugin(true) // 描述列表插件
    plugin.setIsHeadIDPlugin(true) // 标题ID插件
    plugin.setIsSupPlugin(true) // 上标插件
    plugin.setIsSubPlugin(true) // 下标插件
    plugin.setIsEmojiPlugin(true, true) // emoji插件
    // NodeId插件与includeSourceSpans=2为ArkTS侧默认开启，无开关
    return plugin
  }
}
