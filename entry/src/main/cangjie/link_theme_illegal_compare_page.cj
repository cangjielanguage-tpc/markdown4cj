package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

/*
 * MarkdownTheme_custom_illegal_linkImage对应的配置: 非法参数
 * 对齐测试侧同用例写法：负值参数（字号-16/半径-25/外边距-8）验证非法值兜底行为
 * 注意：仓颉端 @State 配置对象必须在 aboutToAppear 中原地修改，禁止整体替换引用
 * （子组件以普通 var 持有该对象、仅在构造时绑定一次，替换引用会导致配置静默失效）
 */
func setCustomIllegalLinkImageByMarkdownTheme(config: MarkdownConfiguration, context: StageContext): Unit {
    let theme = MarkdownTheme()
    theme.setStageContext(context)
    theme.setIsLinkStyle(true) // 链接以图片方式显示
    theme.setLinkCircleImageBackgroundColor(Color.RED) // 圆形链接主题背景颜色: Red
    theme.setLinkCircleImageButtonBackgroundColor(Color.GREEN) // 圆形链接控件背景颜色: Green
    theme.setLinkCircleImageTextSize(Float64(-16)) // 圆形链接文字大小: 非法
    theme.setLinkCircleImageTextColor(Color.WHITE) // 圆形链接文字颜色: White
    theme.setLinkCircleImageRadius(Float64(-25)) // 圆形链接半径: 非法
    theme.setLinkCircleImageMargin(Float64(-8)) // 圆形链接左右外边距: 非法
    config.setMarkdownTheme(theme)
}

/*
 * MarkdownTheme_custom_illegal_linkImage 对比用例（链接图片主题非法参数）
 * 数据源: ImageCompare/Link/Link_01.md（链接全覆盖：行内/带标题等）
 * 插件链复用 link_compare_page.cj 中同名的 setLinkPluginInLinkImage（仓颉同包函数名全局唯一，不重复定义）
 */
@HybridComponentEntry
@Component
class LinkThemeIllegalComparePage {
    @State
    var mdStr: String = ""
    var scroller: Scroller = Scroller()
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    var markdownPlugin: Markdown = setLinkPluginInLinkImage()

    protected override func aboutToAppear(): Unit {
        // 写死MarkdownTheme链接图片非法参数配置（原地修改@State对象，对齐既有页面写法）
        if (let Some(stageCtx) <- GlobalContext.getContext()) {
            setCustomIllegalLinkImageByMarkdownTheme(markdownConfiguration, stageCtx)
        }
        // 写死加载 rawfile 下的链接全覆盖对比用例
        mdStr = loadRawfileText("ImageCompare/Link/Link_01.md")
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
