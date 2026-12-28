package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

/*
 * MarkdownTheme_custom对应的配置: 代码块图标/颜色/行号/全屏等自定义（对齐ArkUI侧CodeListComparePage + ColdeList_01.md）
 * 注意：仓颉同包内顶层函数名全局唯一，不能与既有页面配置函数重名
 */
func setCustomCodeBlockByMarkdownThemeForCodeListCompare(config: MarkdownConfiguration, context: StageContext): Unit {
    let theme = MarkdownTheme()
    theme.setStageContext(context) // 上下文
    theme.setIsDark(true) // 深色模式
    theme.setCodeFullScreenIcon(@r(app.media.icon_CodeFullscreen))
    theme.setCodeCopyIcon(@r(app.media.icon_CodeCopy))
    theme.setIsCodeBlockParserSync(true) // 围栏代码块代码高亮同步解析
    theme.setCodeBlockTextColor(Color.BLUE) // 代码文本颜色: Blue
    theme.setCodeBlockTypeTextColor(Color.RED) // 代码块类型文本颜色: Red
    theme.setCodeBlockTypeTextStr("codeType") // 代码块类型显示文本
    theme.setCodeBlockTypeTextPadding(Float64(10)) // 代码块类型文本内边距
    theme.setIconWidthAndHeight(Float64(60)) // 代码块全屏、复制按钮宽高
    theme.setCodeBlockIconTextHide(false) // 代码块图标文本显示（浅色模式）
    theme.setCodeBlockLineNumberHide(false) // 代码块行号显示
    theme.setCodeBlockBackgroundColor(Color.ORANGE) // 代码块背景颜色: Orange
    theme.setCodeMultilineMargin(Float64(16)) // 多行代码块外边距
    theme.setCodeBlockTypeface("Hei") // 代码块字体
    theme.setCodeBlockTextSize(Float64(26)) // 代码块文本尺寸
    theme.setCodeBlockLineHeight(Float64(44)) // 代码块文本行高
    theme.setCodeBlockRadius(Float64(16)) // 代码块圆角
    theme.setIsCodeFullScreen(true) // 单独代码块全屏显示
    theme.setCodeMultilineRightMargin(Float64(25)) // 多行代码块右边距
    config.setMarkdownTheme(theme)
}

/*
 * CodeBlock common plugin configuration（对齐ArkUI侧CodeListComparePage公共插件配置）
 */
func setCodeBlockPluginInCodeBlockForCodeListCompare(): Markdown {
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

@HybridComponentEntry
@Component
class CodeListComparePage {
    @State
    var mdStr: String = ""
    var scroller: Scroller = Scroller()
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    var markdownPlugin: Markdown = setCodeBlockPluginInCodeBlockForCodeListCompare()

    protected override func aboutToAppear(): Unit {
        // 写死MarkdownTheme自定义主题配置（原地修改@State对象，对齐既有对比页写法）
        if (let Some(stageCtx) <- GlobalContext.getContext()) {
            setCustomCodeBlockByMarkdownThemeForCodeListCompare(markdownConfiguration, stageCtx)
        }
        // 写死加载 rawfile 下的组合代码块对比用例
        mdStr = loadRawfileText("ImageCompare/CodeList/ColdeList_01.md")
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
