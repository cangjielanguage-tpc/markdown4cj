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
