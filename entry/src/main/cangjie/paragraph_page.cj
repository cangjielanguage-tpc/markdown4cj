package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

@HybridComponentEntry
@Component
class ParagraphPage {
    @State
    var fileListStr: String = getGlobalString("fileList")
    @State
    var isExpanded1: Bool = false
    @State
    var isExpanded2: Bool = false
    @State
    var mdStr: String = ""
    @State
    var isInputEnded: Bool = true
    @State
    var incrementalAnalysis: Bool = false
    @State
    var selectedFileName: String = ""
    @State var cfg_isFull: String = "true"
    @State var cfg_incrementalAnalysis: String = "false"
    @State @Watch[onConfigChanged] var cfg_enableParseThrottle: String = "false"
    @State @Watch[onConfigChanged] var cfg_parseThrottleMs: String = "200"
    @State var cfg_time: String = "50"
    @State var cfg_textNumber: String = "10"
    @State @Watch[onConfigChanged] var cfg_isMarkdownParserSync: String = "false"
    @State @Watch[onConfigChanged] var cfg_isOnCopy: String = "true"
    @State @Watch[onConfigChanged] var cfg_blockMarginTop: String = "0"
    @State @Watch[onConfigChanged] var cfg_blockMarginRight: String = "0"
    @State @Watch[onConfigChanged] var cfg_blockMarginBottom: String = "0"
    @State @Watch[onConfigChanged] var cfg_blockMarginLeft: String = "0"
    @State @Watch[onConfigChanged] var cfg_markdownBlockSpacing: String = "8"
    @State @Watch[onConfigChanged] var cfg_isLineBreak: String = "false"
    @State @Watch[onConfigChanged] var cfg_backgroundColor: String = "#00000000"
    @State var cfg_openGestureSwipeTest: String = "false"
    @State @Watch[onConfigChanged] var cfg_openGestureSwipe: String = "false"
    @State @Watch[onConfigChanged] var cfg_paragraphTextFontColor: String = "#FF191919"
    @State @Watch[onConfigChanged] var cfg_paragraphTextFontSize: String = "14"
    @State @Watch[onConfigChanged] var cfg_paragraphTextFontStyle: String = "Normal"
    @State @Watch[onConfigChanged] var cfg_paragraphTextFontWeight: String = "Normal"
    @State @Watch[onConfigChanged] var cfg_paragraphTextFontFamily: String = "HarmonyOS Sans"
    @State @Watch[onConfigChanged] var cfg_paragraphTextLineHeight: String = "22"
    @State @Watch[onConfigChanged] var cfg_paragraphTextLetterSpacing: String = "0"
    @State @Watch[onConfigChanged] var cfg_paragraphBackgroundColor: String = "undefined"
    @State @Watch[onConfigChanged] var cfg_paragraphMarginTop: String = "0"
    @State @Watch[onConfigChanged] var cfg_paragraphMarginRight: String = "0"
    @State @Watch[onConfigChanged] var cfg_paragraphMarginBottom: String = "0"
    @State @Watch[onConfigChanged] var cfg_paragraphMarginLeft: String = "0"
    @State @Watch[onConfigChanged] var cfg_paragraphPaddingTop: String = "0"
    @State @Watch[onConfigChanged] var cfg_paragraphPaddingRight: String = "0"
    @State @Watch[onConfigChanged] var cfg_paragraphPaddingBottom: String = "0"
    @State @Watch[onConfigChanged] var cfg_paragraphPaddingLeft: String = "0"
    @State var cfg_showHighlight: String = "true"
    @State @Watch[onConfigChanged] var cfg_beforeSelectedParagraphBackgroundColor: String = "undefined"
    @State @Watch[onConfigChanged] var cfg_selectedParagraphBackgroundColor: String = "undefined"
    @State @Watch[onConfigChanged] var cfg_paragraphHeadingAnimationEnabled: String = "false"
    @State @Watch[onConfigChanged] var cfg_paragraphHeadingAnimationDuration: String = "300"
    var arr: Array<Rune> = Array<Rune>()
    var scroller: Scroller = Scroller()
    var contentScroller: Scroller = Scroller() // 内容区滚动容器专用，用于增量加载时保持居底
    var loadGeneration: Int64 = 0 // 流式加载世代计数：切换文件时使旧的流式循环失效，防止旧内容追加到新文件内容上
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    var markdownPlugin: Markdown = Markdown
        .builder()
        .usePlugin(HtmlPlugin.create())
        .usePlugin(TaskListPlugin.create())
        .usePlugin(StrikethroughPlugin.create())
        .usePlugin(TablePlugin.create())
        .usePlugin(LatexMathPluginV2.create())
        .usePlugin(BlockAudioPlugin.create())
        .usePlugin(BlockVideoPlugin.create())
        .usePlugin(LinkifyPlugin.create([]))
        .usePlugin(ImageSlidePlugin.create())
        .usePlugin(ImageStylePlugin.create())
        .usePlugin(CodeListPlugin.create())
        .usePlugin(FootnotePlugin.create())
        .usePlugin(TocPlugin.create())
        .usePlugin(ImageCollectPlugin.create())
        .usePlugin(NodeIdPlugin.create())
        .includeSourceSpans(2) // 增量解析必需：记录SourceSpan供增量定位脏块，须最后添加
        .build()
    // 高度估算专用插件链：配置与渲染插件链一致，nodeId按内容哈希计算，与渲染结果一致
    // 主线程高度解析与worker渲染解析使用不同实例，避免并发共享插件内部状态导致解析树损坏闪退
    var markdownHeightPlugin: Markdown = Markdown
        .builder()
        .usePlugin(HtmlPlugin.create())
        .usePlugin(TaskListPlugin.create())
        .usePlugin(StrikethroughPlugin.create())
        .usePlugin(TablePlugin.create())
        .usePlugin(LatexMathPluginV2.create())
        .usePlugin(BlockAudioPlugin.create())
        .usePlugin(BlockVideoPlugin.create())
        .usePlugin(LinkifyPlugin.create([]))
        .usePlugin(ImageSlidePlugin.create())
        .usePlugin(ImageStylePlugin.create())
        .usePlugin(CodeListPlugin.create())
        .usePlugin(FootnotePlugin.create())
        .usePlugin(TocPlugin.create())
        .usePlugin(ImageCollectPlugin.create())
        .usePlugin(NodeIdPlugin.create())
        .build()
    @State
    var estimatedHeightByNode: Float64 = 0.0

    protected override func aboutToAppear(): Unit {
        markdownConfiguration.setMarkdownTheme(MarkdownTheme.createDefault())
        updateConfig()
    }

    func onConfigChanged(): Unit {
        updateConfig()
    }

    func getFileList(): Array<String> {
        if (fileListStr == "") {
            return []
        }
        return fileListStr.split(",")
    }

    func loadFile(item: String) {
        let rawFilePath = getGlobalString("rawFilePath")
        let fullPath = rawFilePath + "/" + item
        callGlobalFunc("loadContent", fullPath)
        let fullContent = getGlobalString("markdownContent")
        selectedFileName = item
        let isFull = parseBool(cfg_isFull)
        let textNumber = parseInt64(cfg_textNumber)
        let timeMs = parseInt64(cfg_time)
        let incremental = parseBool(cfg_incrementalAnalysis)
        incrementalAnalysis = incremental
        arr = fullContent.toRuneArray()
        // 世代计数：无论哪种模式都使进行中的流式循环失效，防止旧文件内容继续追加
        loadGeneration += 1
        if (isFull) {
            isInputEnded = true
            mdStr = fullContent
            // 高度估算异步化：避免全量解析阻塞UI线程
            estimateHeightByNodeAsync(fullContent, markdownConfiguration, markdownHeightPlugin, getMarkdownComponentWidth(paddingH: 5.0)) { estimatedHeight: Float64 =>
                estimatedHeightByNode = estimatedHeight
            }
        } else {
            isInputEnded = false
            mdStr = ""
            let number = textNumber
            let time = timeMs
            let total = arr.size
            let generation = loadGeneration
            spawn {
                for (i in 0..total : number) {
                    if (generation != loadGeneration) {
                        break // 文件已切换，终止旧的流式追加
                    }
                    sleep(Duration.millisecond * time)
                    launch {
                        if (generation != loadGeneration) {
                            return // 文件已切换，丢弃过期的追加任务
                        }
                        let size = if (total > i + number) {
                            i + number
                        } else {
                            total
                        }
                        mdStr += String(arr[i..size])
                        contentScroller.scrollEdge(Edge.Bottom)
                        if (size >= total) {
                            isInputEnded = true
                        }
                    }
                }
            }
        }
    }

    func updateConfig() {
        let theme = markdownConfiguration.getMarkdownTheme()
        let globalTheme = theme.getGlobalTheme()
        globalTheme.blockMarginTop = parseFloat64(cfg_blockMarginTop)
        globalTheme.blockMarginRight = parseFloat64(cfg_blockMarginRight)
        globalTheme.blockMarginBottom = parseFloat64(cfg_blockMarginBottom)
        globalTheme.blockMarginLeft = parseFloat64(cfg_blockMarginLeft)
        globalTheme.markdownBlockSpacing = parseInt64(cfg_markdownBlockSpacing)
        globalTheme.isLineBreak = parseBool(cfg_isLineBreak)
        globalTheme.isOnCopy = parseBool(cfg_isOnCopy)
        globalTheme.isMarkdownParserSync = parseBool(cfg_isMarkdownParserSync)
        globalTheme.openGestureSwipe = parseBool(cfg_openGestureSwipe)
        globalTheme.enableParseThrottle = parseBool(cfg_enableParseThrottle)
        globalTheme.parseThrottleMs = parseInt64(cfg_parseThrottleMs)
        if (cfg_backgroundColor != "undefined") {
            globalTheme.backgroundColor = parseColor(cfg_backgroundColor)
        }

        let paragraphTheme = theme.getParagraphTheme()
        if (cfg_paragraphTextFontColor != "undefined") {
            paragraphTheme.setParagraphTextFontColor(parseColor(cfg_paragraphTextFontColor))
        }
        if (cfg_paragraphTextFontSize != "undefined") {
            paragraphTheme.setParagraphTextFontSize(parseFloat64(cfg_paragraphTextFontSize))
        }
        paragraphTheme.setParagraphTextFontStyle(parseFontStyle(cfg_paragraphTextFontStyle))
        paragraphTheme.setParagraphTextFontWeight(parseFontWeight(cfg_paragraphTextFontWeight))
        if (cfg_paragraphTextFontFamily != "undefined") {
            paragraphTheme.setParagraphTextFontFamily(cfg_paragraphTextFontFamily)
        }
        if (cfg_paragraphTextLineHeight != "undefined") {
            paragraphTheme.setParagraphTextLineHeight(parseFloat64(cfg_paragraphTextLineHeight))
        }
        if (cfg_paragraphTextLetterSpacing != "undefined") {
            paragraphTheme.setParagraphTextLetterSpacing(parseFloat64(cfg_paragraphTextLetterSpacing))
        }
        if (cfg_paragraphBackgroundColor != "undefined") {
            paragraphTheme.setParagraphBackgroundColor(parseColor(cfg_paragraphBackgroundColor))
        }
        paragraphTheme.setParagraphMargin(top: parseFloat64(cfg_paragraphMarginTop), right: parseFloat64(cfg_paragraphMarginRight), bottom: parseFloat64(cfg_paragraphMarginBottom), left: parseFloat64(cfg_paragraphMarginLeft))
        paragraphTheme.setParagraphPadding(top: parseFloat64(cfg_paragraphPaddingTop), right: parseFloat64(cfg_paragraphPaddingRight), bottom: parseFloat64(cfg_paragraphPaddingBottom), left: parseFloat64(cfg_paragraphPaddingLeft))
        globalTheme.setParagraphHeadingAnimationEnabled(parseBool(cfg_paragraphHeadingAnimationEnabled))
        globalTheme.setParagraphHeadingAnimationDuration(Int32(parseInt64(cfg_paragraphHeadingAnimationDuration)))

        let highlightParagraph = markdownConfiguration.getMarkdownHighlightParagraph()
        if (cfg_beforeSelectedParagraphBackgroundColor != "undefined") {
            highlightParagraph.setBeforeSelectedParagraphBackgroundColor(parseColor(cfg_beforeSelectedParagraphBackgroundColor))
        } else {
            highlightParagraph.setBeforeSelectedParagraphBackgroundColor(Option<Color>.None)
        }
        if (cfg_selectedParagraphBackgroundColor != "undefined") {
            highlightParagraph.setSelectedParagraphBackgroundColor(parseColor(cfg_selectedParagraphBackgroundColor))
        } else {
            highlightParagraph.setSelectedParagraphBackgroundColor(Option<Color>.None)
        }
    }

    protected override func aboutToDisappear(): Unit {
        // 兜底：桥接层卸载链 unloadFunc() 不传 id，宏生成的 removeHybridPage(id) 失效，
        // 页面实例永久留在 CJPageEntry.entries_ 进程级注册表（实测 ~2.5MB/页，GC 0 回收）。
        // 注册 key 即本页面实例的 id()（宏生成 load() 的返回值），销毁时主动移除自己防整页对象图被钉住。
        CJPageEntry.getInstance().removeHybridPage(this.id())
    }

    public func build() {
        Column {
            Text("点击文件名加载:")
                .fontSize(14.0)
                .margin(top: 5.0)

            Scroll {
            Flex(FlexOptions(direction: FlexDirection.Row, wrap: FlexWrap.Wrap)) {
                ForEach(
                    getFileList(),
                    itemGeneratorFunc: {
                        item: String, _: Int64 =>
                            Text(item)
                                .fontSize(12.0)
                                .fontColor(0xFFFFFFFF)
                                .backgroundColor(0xFF2196F3)
                                .height(25.0)
                                .padding(5.0)
                                .borderRadius(5.0)
                                .maxLines(1)
                                .textOverflow(TextOverflow.Clip)
                                .margin(2.0)
                                .onClick {evt => loadFile(item)}
                    }
                )
            }
            .padding(5.0)
            .width(100.percent)
            .backgroundColor(0xFFEAEAEA)
            }
            .width(100.percent)
            .constraintSize(maxHeight: 200.0)
            .scrollable(ScrollDirection.Vertical)
            .scrollBar(BarState.Auto)

            Scroll(contentScroller) {
                Column {

                    Column {
                        Row {
                            Text("通用样式配置")
                                .fontSize(16.0)
                                .fontColor(0xFFF5F5F5)
                                .fontWeight(FontWeight.Bold)
                                .layoutWeight(1)
                            Text(if (isExpanded1) { "▲" } else { "▼" })
                                .fontSize(16.0)
                                .fontColor(0xFFF5F5F5)
                                .padding(right: 20.0)
                                .onClick {
                                    evt => isExpanded1 = !isExpanded1
                                }
                        }
                        .width(100.percent)
                        .padding(5.0)
                        .margin(5.0)
                        .onClick {
                            evt => isExpanded1 = !isExpanded1
                        }

                        if (isExpanded1) {
                            Column {
                                ConfigTabSelector(title: "是否全量加载 - ", options: booleanList, defaultValue: "true", configKey: "", currentValue: cfg_isFull, onSelect: { v => cfg_isFull = v })
                                ConfigTabSelector(title: "是否增量解析 - ", options: booleanList, defaultValue: "false", configKey: "", currentValue: cfg_incrementalAnalysis, onSelect: { v => cfg_incrementalAnalysis = v })
                                ConfigTabSelector(title: "是否启用解析节流 - ", options: booleanList, defaultValue: "false", configKey: "", currentValue: cfg_enableParseThrottle, onSelect: { v => cfg_enableParseThrottle = v })
                                ConfigTabSelector(title: "解析节流间隔(ms) - ", options: timeList, defaultValue: "200", configKey: "", currentValue: cfg_parseThrottleMs, onSelect: { v => cfg_parseThrottleMs = v })
                                ConfigTabSelector(title: "增量加载间隔时间 - ", options: timeList, defaultValue: "50", configKey: "", currentValue: cfg_time, onSelect: { v => cfg_time = v })
                                ConfigTabSelector(title: "增量文本数量 - ", options: textNumberList, defaultValue: "10", configKey: "", currentValue: cfg_textNumber, onSelect: { v => cfg_textNumber = v })
                                ConfigTabSelector(title: "是否同步解析 - ", options: booleanList, defaultValue: "false", configKey: "", currentValue: cfg_isMarkdownParserSync, onSelect: { v => cfg_isMarkdownParserSync = v })
                                ConfigTabSelector(title: "长按复制粘贴 - ", options: booleanList, defaultValue: "true", configKey: "", currentValue: cfg_isOnCopy, onSelect: { v => cfg_isOnCopy = v })
                                ConfigTabSelector(title: "全局上外边距 - ", options: marginList, defaultValue: "0", configKey: "", currentValue: cfg_blockMarginTop, onSelect: { v => cfg_blockMarginTop = v })
                                ConfigTabSelector(title: "全局右外边距 - ", options: marginList, defaultValue: "0", configKey: "", currentValue: cfg_blockMarginRight, onSelect: { v => cfg_blockMarginRight = v })
                                ConfigTabSelector(title: "全局下外边距 - ", options: marginList, defaultValue: "0", configKey: "", currentValue: cfg_blockMarginBottom, onSelect: { v => cfg_blockMarginBottom = v })
                                ConfigTabSelector(title: "全局左外边距 - ", options: marginList, defaultValue: "0", configKey: "", currentValue: cfg_blockMarginLeft, onSelect: { v => cfg_blockMarginLeft = v })
                                ConfigTabSelector(title: "模块间间距 - ", options: marginList, defaultValue: "8", configKey: "", currentValue: cfg_markdownBlockSpacing, onSelect: { v => cfg_markdownBlockSpacing = v })
                                ConfigTabSelector(title: "软换行是否换行 - ", options: booleanList, defaultValue: "false", configKey: "", currentValue: cfg_isLineBreak, onSelect: { v => cfg_isLineBreak = v })
                                ConfigTabSelector(title: "背景颜色 - ", options: colorList, defaultValue: "#00000000", configKey: "", currentValue: cfg_backgroundColor, onSelect: { v => cfg_backgroundColor = v })
                                ConfigTabSelector(title: "响应滑动测试 - ", options: booleanList, defaultValue: "false", configKey: "", currentValue: cfg_openGestureSwipeTest, onSelect: { v => cfg_openGestureSwipeTest = v })
                                ConfigTabSelector(title: "控件响应滑动 - ", options: booleanList, defaultValue: "false", configKey: "", currentValue: cfg_openGestureSwipe, onSelect: { v => cfg_openGestureSwipe = v })
                            }
                            .width(100.percent)
                            .padding(bottom: 5.0, left: 5.0, right: 5.0)
                            .margin(bottom: 5.0, left: 5.0, right: 5.0)
                        }
                    }
                    .width(100.percent)
                    .margin(5.0)
                    .borderRadius(5.0)
                    .backgroundColor(0xFF317AFF)

                    Column {
                        Row {
                            Text("专有样式配置")
                                .fontSize(16.0)
                                .fontColor(0xFFF5F5F5)
                                .fontWeight(FontWeight.Bold)
                                .layoutWeight(1)
                            Text(if (isExpanded2) { "▲" } else { "▼" })
                                .fontSize(16.0)
                                .fontColor(0xFFF5F5F5)
                                .padding(right: 20.0)
                                .onClick {
                                    evt => isExpanded2 = !isExpanded2
                                }
                        }
                        .width(100.percent)
                        .padding(5.0)
                        .margin(5.0)
                        .onClick {
                            evt => isExpanded2 = !isExpanded2
                        }

                        if (isExpanded2) {
                            Column {
                                ConfigTabSelector(title: "段落文本颜色 - ", options: colorList, defaultValue: "#FF191919", configKey: "", currentValue: cfg_paragraphTextFontColor, onSelect: { v => cfg_paragraphTextFontColor = v })
                                ConfigTabSelector(title: "段落文本尺寸 - ", options: textSizeList, defaultValue: "14", configKey: "", currentValue: cfg_paragraphTextFontSize, onSelect: { v => cfg_paragraphTextFontSize = v })
                                ConfigTabSelector(title: "段落文本字体样式 - ", options: fontStyleList, defaultValue: "Normal", configKey: "", currentValue: cfg_paragraphTextFontStyle, onSelect: { v => cfg_paragraphTextFontStyle = v })
                                ConfigTabSelector(title: "段落文本字体粗细 - ", options: fontWeightList, defaultValue: "Normal", configKey: "", currentValue: cfg_paragraphTextFontWeight, onSelect: { v => cfg_paragraphTextFontWeight = v })
                                ConfigTabSelector(title: "段落文本字体 - ", options: textTypefaceList, defaultValue: "HarmonyOS Sans", configKey: "", currentValue: cfg_paragraphTextFontFamily, onSelect: { v => cfg_paragraphTextFontFamily = v })
                                ConfigTabSelector(title: "段落文本行高 - ", options: textLineHeightList, defaultValue: "22", configKey: "", currentValue: cfg_paragraphTextLineHeight, onSelect: { v => cfg_paragraphTextLineHeight = v })
                                ConfigTabSelector(title: "段落文本字符间距 - ", options: textWordSpaceList, defaultValue: "0", configKey: "", currentValue: cfg_paragraphTextLetterSpacing, onSelect: { v => cfg_paragraphTextLetterSpacing = v })
                                ConfigTabSelector(title: "段落背景颜色 - ", options: colorList, defaultValue: "undefined", configKey: "", currentValue: cfg_paragraphBackgroundColor, onSelect: { v => cfg_paragraphBackgroundColor = v })
                                ConfigTabSelector(title: "段落上外边距 - ", options: marginList, defaultValue: "0", configKey: "", currentValue: cfg_paragraphMarginTop, onSelect: { v => cfg_paragraphMarginTop = v })
                                ConfigTabSelector(title: "段落右外边距 - ", options: marginList, defaultValue: "0", configKey: "", currentValue: cfg_paragraphMarginRight, onSelect: { v => cfg_paragraphMarginRight = v })
                                ConfigTabSelector(title: "段落下外边距 - ", options: marginList, defaultValue: "0", configKey: "", currentValue: cfg_paragraphMarginBottom, onSelect: { v => cfg_paragraphMarginBottom = v })
                                ConfigTabSelector(title: "段落左外边距 - ", options: marginList, defaultValue: "0", configKey: "", currentValue: cfg_paragraphMarginLeft, onSelect: { v => cfg_paragraphMarginLeft = v })
                                ConfigTabSelector(title: "段落上内边距 - ", options: paddingList, defaultValue: "0", configKey: "", currentValue: cfg_paragraphPaddingTop, onSelect: { v => cfg_paragraphPaddingTop = v })
                                ConfigTabSelector(title: "段落右内边距 - ", options: paddingList, defaultValue: "0", configKey: "", currentValue: cfg_paragraphPaddingRight, onSelect: { v => cfg_paragraphPaddingRight = v })
                                ConfigTabSelector(title: "段落下内边距 - ", options: paddingList, defaultValue: "0", configKey: "", currentValue: cfg_paragraphPaddingBottom, onSelect: { v => cfg_paragraphPaddingBottom = v })
                                ConfigTabSelector(title: "段落左内边距 - ", options: paddingList, defaultValue: "0", configKey: "", currentValue: cfg_paragraphPaddingLeft, onSelect: { v => cfg_paragraphPaddingLeft = v })
                                ConfigTabSelector(title: "长按未触发弹窗时段落的背景色 - ", options: colorList, defaultValue: "undefined", configKey: "", currentValue: cfg_beforeSelectedParagraphBackgroundColor, onSelect: { v => cfg_beforeSelectedParagraphBackgroundColor = v })
                                ConfigTabSelector(title: "长按放手后选中文字的背景色 - ", options: colorList, defaultValue: "undefined", configKey: "", currentValue: cfg_selectedParagraphBackgroundColor, onSelect: { v => cfg_selectedParagraphBackgroundColor = v })
                                ConfigTabSelector(title: "标题段落加载动画启用 - ", options: booleanList, defaultValue: "false", configKey: "", currentValue: cfg_paragraphHeadingAnimationEnabled, onSelect: { v => cfg_paragraphHeadingAnimationEnabled = v })
                                ConfigTabSelector(title: "标题段落加载动画时长(ms) - ", options: timeList, defaultValue: "300", configKey: "", currentValue: cfg_paragraphHeadingAnimationDuration, onSelect: { v => cfg_paragraphHeadingAnimationDuration = v })
                            }
                            .width(100.percent)
                            .padding(bottom: 5.0, left: 5.0, right: 5.0)
                            .margin(bottom: 5.0, left: 5.0, right: 5.0)
                        }
                    }
                    .width(100.percent)
                    .margin(5.0)
                    .borderRadius(5.0)
                    .backgroundColor(0xFF317AFF)

                    if (mdStr != "") {
                        Text("预览: " + selectedFileName)
                            .fontSize(14.0)
                            .fontColor(0xFF333333)
                            .margin(top: 10.0, left: 5.0)
                        Column {
                            Text("preMarkwonHeightByNode 估算: " + estimatedHeightByNode.toString() + " vp")
                                .fontSize(12.0)
                                .fontColor(0xFF666666)
                                .margin(top: 3.0, left: 5.0)
                            MarkdownComponent(
                                output: mdStr,
                                isInputEnded: isInputEnded,
                                incrementalAnalysis: incrementalAnalysis,
                                scroller: scroller,
                                markdownConfiguration: markdownConfiguration,
                                markdownPlugin: markdownPlugin
                            )
                        }
                        .width(100.percent)
                        .padding(5.0)
                        .backgroundColor(0xFFFFFFFF)
                    }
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
