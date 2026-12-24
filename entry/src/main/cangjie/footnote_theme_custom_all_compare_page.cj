package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

/*
 * FootnoteDefTheme_FootnoteRefTheme_custom_all对应的配置: 通过FootnoteDefTheme/FootnoteRefTheme设置脚注参数
 * 注意：仓颉同包内顶层函数名全局唯一，不能与 footnote_page.cj 中的配置函数重名
 */
func setCustomFootnoteByFootnoteThemeForAllForCompare(config: MarkdownConfiguration, context: StageContext): Unit {
    let themeFootnoteDef = FootnoteDefTheme()
    themeFootnoteDef.setFootnoteDefBackgroundColor(Color.BLUE) // 脚注定义背景颜色: Blue
    themeFootnoteDef.setFootnoteDefMargin(top: Float64(10), right: Float64(20), bottom: Float64(10), left: Float64(20)) // 四边外边距
    themeFootnoteDef.setFootnoteDefMargin(Float64(15)) // 统一外边距(后设置覆盖前面)
    themeFootnoteDef.setFootnoteDefPadding(top: Float64(5), right: Float64(10), bottom: Float64(5), left: Float64(10)) // 四边内边距
    themeFootnoteDef.setFootnoteDefPadding(Float64(8)) // 统一内边距(后设置覆盖前面)
    let themeFootnoteRef = FootnoteRefTheme()
    themeFootnoteRef.setFootnoteRefTextFontSize(Float64(14)) // 脚注引用文本大小
    themeFootnoteRef.setFootnoteRefTextFontColor(Color.BLUE) // 脚注引用文本颜色: Blue
    themeFootnoteRef.setFootnoteRefTextFontStyle(FontStyle.Italic) // 脚注引用文本斜体
    themeFootnoteRef.setFootnoteRefTextFontWeight(FontWeight.Bold) // 脚注引用文本加粗
    themeFootnoteRef.setFootnoteRefTextFontFamily("InvalidFont") // 脚注引用文本字体族: 无效字体走系统兜底
    themeFootnoteRef.setFootnoteRefTextLineHeight(Float64(20)) // 脚注引用文本行高
    themeFootnoteRef.setFootnoteRefTextLetterSpacing(Float64(2)) // 脚注引用文本字间距
    themeFootnoteRef.setFootnoteRefTextDecorationType(TextDecorationType.Underline) // 脚注引用文本下划线
    themeFootnoteRef.setFootnoteRefTextDecorationColor(Color.RED) // 脚注引用文本装饰颜色: Red
    themeFootnoteRef.setFootnoteRefTextDecorationStyle(MarkdownTextDecorationStyle.DASHED) // 脚注引用文本装饰样式: DASHED
    themeFootnoteRef.setFootnoteRefTextBackgroundColor(Color.YELLOW) // 脚注引用文本背景颜色: Yellow
    themeFootnoteRef.setFootnoteRefTextBackgroundRadius(topLeft: Float64(20), topRight: Float64(20), bottomRight: Float64(20), bottomLeft: Float64(20)) // 四角圆角
    themeFootnoteRef.setFootnoteRefTextBackgroundRadius(Float64(5)) // 统一圆角(后设置覆盖前面)
    let theme = MarkdownTheme()
    theme.setFootnoteDefTheme(themeFootnoteDef)
    theme.setFootnoteRefTheme(themeFootnoteRef)
    theme.setStageContext(context)
    config.setMarkdownTheme(theme)
}

/*
 * Footnote plugin default configuration - 加载脚注插件
 * 注意：仓颉同包内顶层函数名全局唯一，不能与 footnote_page.cj 中的插件函数重名
 */
func setFootnotePluginInFootnoteForCompare(): Markdown {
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
 * FootnoteDefTheme_FootnoteRefTheme_custom_all 对比用例（脚注主题自定义）
 * 数据源: ImageCompare/Footnote/footnote_01.md（普通脚注+47条脚注定义）
 */
@HybridComponentEntry
@Component
class FootnoteThemeCustomAllComparePage {
    @State
    var mdStr: String = ""
    var scroller: Scroller = Scroller()
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    var markdownPlugin: Markdown = setFootnotePluginInFootnoteForCompare()

    protected override func aboutToAppear(): Unit {
        // 写死FootnoteDefTheme/FootnoteRefTheme自定义主题配置（原地修改@State对象，对齐既有页面写法）
        if (let Some(stageCtx) <- GlobalContext.getContext()) {
            setCustomFootnoteByFootnoteThemeForAllForCompare(markdownConfiguration, stageCtx)
        }
        // 写死加载 rawfile 下的脚注对比用例
        mdStr = loadRawfileText("ImageCompare/Footnote/footnote_01.md")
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
