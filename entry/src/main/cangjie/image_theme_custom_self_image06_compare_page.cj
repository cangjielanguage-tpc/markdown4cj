package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

/*
 * ImageTheme_custom_self 对比用例（本地相对路径图片数据源）
 * 配置与插件复用 image_theme_custom_self_compare_page.cj 中的同名顶层函数（同包直接可见）
 * 数据源: ImageCompare/ImageInLine/Image_06.md（./Image/../image_01.jpg 本地相对路径）
 */
@HybridComponentEntry
@Component
class ImageThemeCustomSelfImage06ComparePage {
    @State
    var mdStr: String = ""
    var scroller: Scroller = Scroller()
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    var markdownPlugin: Markdown = setImageCommonPluginInImageCustomSelf()

    protected override func aboutToAppear(): Unit {
        // 写死ImageTheme自定义主题配置（原地修改@State对象，对齐既有页面写法）
        if (let Some(stageCtx) <- GlobalContext.getContext()) {
            setCustomImageByImageThemeForSelf(markdownConfiguration, stageCtx)
        }
        // 写死加载 rawfile 下的行内图片对比用例（本地相对路径图片）
        mdStr = loadRawfileText("ImageCompare/ImageInLine/Image_06.md")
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
