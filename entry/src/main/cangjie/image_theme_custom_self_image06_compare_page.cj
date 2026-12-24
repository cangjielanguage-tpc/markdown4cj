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
