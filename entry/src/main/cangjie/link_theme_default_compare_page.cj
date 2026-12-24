package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

/*
 * MarkdownTheme_default 对比用例（链接默认主题空配置，对齐ImageCompare用例 MarkdownTheme_default）
 * config/plugin 复用 link_compare_page.cj 中的 setDefaultLinkImageByMarkdownTheme + setLinkPluginInLinkImage
 * （仓颉同包顶层函数名全局唯一，禁止重复定义）
 * 数据源: ImageCompare/Link/Link_11.md（链接嵌套在列表等混合结构中）
 */
@HybridComponentEntry
@Component
class LinkThemeDefaultComparePage {
    @State
    var mdStr: String = ""
    var scroller: Scroller = Scroller()
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    var markdownPlugin: Markdown = setLinkPluginInLinkImage()

    protected override func aboutToAppear(): Unit {
        // 写死默认主题空配置 + 链接图片化（原地修改@State对象，对齐LinkComparePage写法）
        setDefaultLinkImageByMarkdownTheme(markdownConfiguration)
        // 写死加载 rawfile 下的链接混合嵌套对比用例
        mdStr = loadRawfileText("ImageCompare/Link/Link_11.md")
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
