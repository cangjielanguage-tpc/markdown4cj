package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

/*
 * MarkdownTheme_custom对应的配置: 走MarkdownTheme属性设置有序列表参数 (旧API)
 * 对齐ImageCompare用例 setCustomOrderedListByMarkdownTheme
 * 注意：仓颉同包内顶层函数名全局唯一，setTaskListPluginInOrderedList 复用 ordered_list_compare_page.cj 中的定义，不重复声明
 */
func setCustomOrderedListByMarkdownTheme(config: MarkdownConfiguration, context: StageContext): Unit {
    let theme = MarkdownTheme()
    theme.setStageContext(context)
    theme.setBlockLeftMargin(Float64(30))
    theme.setBlockRightMargin(Float64(30))
    theme.setBlockOrderedAndBulletTopAndBottomMargins(Float64(30))
    theme.setOrderedListItemPrefixBold(true)
    theme.setOrderedListItemColor(Color.GREEN) // 有序列表前缀颜色: Green（对齐 transColorStrToNumber("Green")）
    theme.setOrderedListItemSize(Float64(32))
    theme.setOrderedListItemLineHeight(Float64(48))
    config.setMarkdownTheme(theme)
}

/*
 * 有序列表主题自定义对比用例（对齐 ImageCompare 用例 case "MarkdownTheme_custom"）：
 * 数据源 OList_10.md（嵌套图片Banner）+ MarkdownTheme旧API自定义主题 config + TaskListPlugin(true) plugin
 */
@HybridComponentEntry
@Component
class OrderedListThemeCustomComparePage {
    @State
    var mdStr: String = ""
    var scroller: Scroller = Scroller()
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    var markdownPlugin: Markdown = setTaskListPluginInOrderedList(true)

    protected override func aboutToAppear(): Unit {
        // 写死MarkdownTheme有序列表自定义主题配置（原地修改@State对象，对齐LatexMathComparePage写法）
        if (let Some(stageCtx) <- GlobalContext.getContext()) {
            setCustomOrderedListByMarkdownTheme(markdownConfiguration, stageCtx)
        }
        // 写死加载 rawfile 下的有序列表主题自定义对比用例
        mdStr = loadRawfileText("ImageCompare/OrderedList/OList_10.md")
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
