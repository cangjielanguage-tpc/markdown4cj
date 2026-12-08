package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

/*
 * 有序列表TaskList对比用例（对齐 ImageCompare 用例 case "MarkdownTheme_default"）：
 * 数据源 OList_20.md（嵌套图片style）+ 空主题 config + TaskListPlugin(true) plugin
 * 注意：config/plugin 构造函数与 ordered_list_compare_page.cj 同包复用，不重复定义（同包顶层函数名全局唯一）
 */
@HybridComponentEntry
@Component
class OrderedListTaskListComparePage {
    @State
    var mdStr: String = ""
    var scroller: Scroller = Scroller()
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    var markdownPlugin: Markdown = setTaskListPluginInOrderedList(true)

    protected override func aboutToAppear(): Unit {
        // 写死默认主题空配置（原地修改@State对象，对齐OrderedListComparePage写法）
        setDefaultOrderedListByMarkdownTheme(markdownConfiguration)
        // 写死加载 rawfile 下的有序列表TaskList对比用例
        mdStr = loadRawfileText("ImageCompare/OrderedList/OList_20.md")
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
