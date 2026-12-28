package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

/*
 * HTML行内标签对比页面: 数据源 font_01.md
 * 场景case "load_HtmlPlugin": 默认MarkdownTheme空配置 + 加载HtmlPlugin，
 * 与HTMLComparePage（不加载HtmlPlugin）互补，对比行内HTML标签(font)嵌套Markdown语法的解析渲染效果
 * 复用同包 html_compare_page.cj 中的 setDefaultHtmlByMarkdownTheme / setHtmlPluginInHtml（顶层函数，传Bool区分是否加载HtmlPlugin）
 */
@HybridComponentEntry
@Component
class HTMLInlineComparePage {
    @State
    var mdStr: String = ""
    var scroller: Scroller = Scroller()
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    var markdownPlugin: Markdown = setHtmlPluginInHtml(true)

    protected override func aboutToAppear(): Unit {
        // 写死默认主题空配置（原地修改@State对象，对齐OrderedListComparePage写法）
        setDefaultHtmlByMarkdownTheme(markdownConfiguration)
        // 写死加载 rawfile 下的HTML行内标签对比用例（font_01）
        mdStr = loadRawfileText("ImageCompare/HTML/html_Inline/font_01.md")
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
