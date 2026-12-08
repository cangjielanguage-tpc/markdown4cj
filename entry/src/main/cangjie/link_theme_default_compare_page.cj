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
