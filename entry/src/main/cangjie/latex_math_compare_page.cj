package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

/*
 * MarkdownTheme_custom对应的配置: 走MarkdownTheme属性设置数学公式参数 (旧API)
 * 注意：仓颉同包内顶层函数名全局唯一，不能与 latex_math_page.cj 中的配置函数重名
 */
func setCustomLatexMathByMarkdownThemeForCompare(config: MarkdownConfiguration, context: StageContext): Unit {
    let theme = MarkdownTheme()
    theme.setStageContext(context)
    theme.setLatexDefaultText(true) // 未加载状态是否显示文字
    theme.setLatexMathTextSize(Float64(32)) // 数学公式文本大小
    theme.setLatexMathBackgroundColor(Color.PINK) // 数学公式背景颜色: Pink
    theme.setLatexMathTextColor(Color.GREEN) // 数学公式文本颜色: Green
    theme.setLatexMathColorFormat(LatexMathColorFormat.COLOR_FORMAT_BGRA_8888) // 生成图片格式: BGRA_8888
    theme.setLatexMathBlockCenter(true) // 块结构数学公式居中
    theme.setLatexMathResStr('/data/storage/el1/bundle/entry/resources/resfile/res') // 数学公式资源路径
    config.setMarkdownTheme(theme)
}

/*
 * LatexMath plugin default configuration - 加载数学公式插件
 * 注意：仓颉同包内顶层函数名全局唯一，不能与 latex_math_page.cj 中的插件函数重名
 */
func setLatexMathPluginInLatexMathForCompare(): Markdown {
    let plugin = Markdown.builder()
    plugin.usePlugin(HtmlPlugin.create())
    plugin.usePlugin(TaskListPlugin.create())
    plugin.usePlugin(TocPlugin.create())
    plugin.usePlugin(StrikethroughPlugin.create())
    plugin.usePlugin(TablePlugin.create())
    plugin.usePlugin(LatexMathPluginV2.create())
    plugin.usePlugin(BlockAudioPlugin.create())
    plugin.usePlugin(BlockVideoPlugin.create())
    plugin.usePlugin(CodeListPlugin.create())
    plugin.usePlugin(LinkViewPlugin.create())
    plugin.usePlugin(LinkifyPlugin.create([]))
    plugin.usePlugin(FootnotePlugin.create())
    plugin.usePlugin(ImageCollectPlugin.create())
    plugin.usePlugin(ImageStylePlugin.create())
    plugin.usePlugin(ImageSlidePlugin.create())
    plugin.usePlugin(ImageTextMixPlugin.create())
    plugin.usePlugin(DescListPlugin.create())
    plugin.usePlugin(IdHeadingPlugin.create())
    plugin.usePlugin(SupPlugin.create())
    plugin.usePlugin(SubPlugin.create())
    plugin.usePlugin(EmojiPlugin.create(true))
    plugin.usePlugin(NodeIdPlugin.create())
    plugin.includeSourceSpans(2)
    return plugin.build()
}

/*
 * MarkdownTheme_custom 对比用例（数学公式主题自定义）
 * 数据源: ImageCompare/Latex/latex_04.md（文本样式嵌套行内公式）
 */
@HybridComponentEntry
@Component
class LatexMathComparePage {
    @State
    var mdStr: String = ""
    var scroller: Scroller = Scroller()
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    var markdownPlugin: Markdown = setLatexMathPluginInLatexMathForCompare()

    protected override func aboutToAppear(): Unit {
        // 写死MarkdownTheme数学公式自定义主题配置（原地修改@State对象，对齐既有页面写法）
        if (let Some(stageCtx) <- GlobalContext.getContext()) {
            setCustomLatexMathByMarkdownThemeForCompare(markdownConfiguration, stageCtx)
        }
        // 写死加载 rawfile 下的数学公式对比用例
        mdStr = loadRawfileText("ImageCompare/Latex/latex_04.md")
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
