package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

@HybridComponentEntry
@Component
class FootnotePage {
    @State
    var fileListStr: String = getGlobalString("fileList")
    @State
    var isExpanded1: Bool = false
    @State
    var isExpanded2: Bool = false
    @State
    var isExpanded3: Bool = false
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
    @State @Watch[onConfigChanged] var cfg_footnoteRefTextFontColor: String = "#FFFF0000"
    @State @Watch[onConfigChanged] var cfg_footnoteRefTextDecorationColor: String = "#FFFF0000"
    @State @Watch[onConfigChanged] var cfg_footnoteRefTextBackgroundColor: String = "#00000000"

    @State @Watch[onConfigChanged] var cfg_footnoteRefTextFontSize: String = "undefined"
    @State @Watch[onConfigChanged] var cfg_footnoteRefTextFontStyle: String = "undefined"
    @State @Watch[onConfigChanged] var cfg_footnoteRefTextFontWeight: String = "undefined"
    @State @Watch[onConfigChanged] var cfg_footnoteRefTextFontFamily: String = "undefined"
    @State @Watch[onConfigChanged] var cfg_footnoteRefTextLineHeight: String = "undefined"
    @State @Watch[onConfigChanged] var cfg_footnoteRefTextLetterSpacing: String = "undefined"
    @State @Watch[onConfigChanged] var cfg_footnoteRefTextDecorationType: String = "Underline"
    @State @Watch[onConfigChanged] var cfg_footnoteRefTextDecorationStyle: String = "SOLID"
    @State @Watch[onConfigChanged] var cfg_footnoteRefTextBackgroundRadiusTopLeft: String = "0"
    @State @Watch[onConfigChanged] var cfg_footnoteRefTextBackgroundRadiusTopRight: String = "0"
    @State @Watch[onConfigChanged] var cfg_footnoteRefTextBackgroundRadiusBottomLeft: String = "0"
    @State @Watch[onConfigChanged] var cfg_footnoteRefTextBackgroundRadiusBottomRight: String = "0"
    @State @Watch[onConfigChanged] var cfg_footnoteDefBackgroundColor: String = "undefined"
    @State @Watch[onConfigChanged] var cfg_footnoteDefMarginTop: String = "0"
    @State @Watch[onConfigChanged] var cfg_footnoteDefMarginRight: String = "0"
    @State @Watch[onConfigChanged] var cfg_footnoteDefMarginBottom: String = "0"
    @State @Watch[onConfigChanged] var cfg_footnoteDefMarginLeft: String = "0"
    @State @Watch[onConfigChanged] var cfg_footnoteDefPaddingTop: String = "0"
    @State @Watch[onConfigChanged] var cfg_footnoteDefPaddingRight: String = "0"
    @State @Watch[onConfigChanged] var cfg_footnoteDefPaddingBottom: String = "0"
    @State @Watch[onConfigChanged] var cfg_footnoteDefPaddingLeft: String = "0"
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

        let footnoteRefTheme = theme.getFootnoteRefTheme()
        if (cfg_footnoteRefTextFontColor != "undefined") {
            footnoteRefTheme.setFootnoteRefTextFontColor(parseColor(cfg_footnoteRefTextFontColor))
        }
        if (cfg_footnoteRefTextDecorationColor != "undefined") {
            footnoteRefTheme.setFootnoteRefTextDecorationColor(parseColor(cfg_footnoteRefTextDecorationColor))
        }
        if (cfg_footnoteRefTextBackgroundColor != "undefined") {
            footnoteRefTheme.setFootnoteRefTextBackgroundColor(parseColor(cfg_footnoteRefTextBackgroundColor))
        }
        if (cfg_footnoteRefTextFontSize != "undefined") {
            footnoteRefTheme.setFootnoteRefTextFontSize(parseFloat64(cfg_footnoteRefTextFontSize))
        }
        if (cfg_footnoteRefTextFontStyle != "undefined") {
            footnoteRefTheme.setFootnoteRefTextFontStyle(parseFontStyle(cfg_footnoteRefTextFontStyle))
        }
        if (cfg_footnoteRefTextFontWeight != "undefined") {
            footnoteRefTheme.setFootnoteRefTextFontWeight(parseFontWeight(cfg_footnoteRefTextFontWeight))
        }
        if (cfg_footnoteRefTextFontFamily != "undefined") {
            footnoteRefTheme.setFootnoteRefTextFontFamily(cfg_footnoteRefTextFontFamily)
        }
        if (cfg_footnoteRefTextLineHeight != "undefined") {
            footnoteRefTheme.setFootnoteRefTextLineHeight(parseFloat64(cfg_footnoteRefTextLineHeight))
        }
        if (cfg_footnoteRefTextLetterSpacing != "undefined") {
            footnoteRefTheme.setFootnoteRefTextLetterSpacing(parseFloat64(cfg_footnoteRefTextLetterSpacing))
        }
        footnoteRefTheme.setFootnoteRefTextDecorationType(parseTextDecorationType(cfg_footnoteRefTextDecorationType))
        footnoteRefTheme.setFootnoteRefTextDecorationStyle(parseTextDecorationStyle(cfg_footnoteRefTextDecorationStyle))
        footnoteRefTheme.setFootnoteRefTextBackgroundRadius(topLeft: parseFloat64(cfg_footnoteRefTextBackgroundRadiusTopLeft), topRight: parseFloat64(cfg_footnoteRefTextBackgroundRadiusTopRight), bottomLeft: parseFloat64(cfg_footnoteRefTextBackgroundRadiusBottomLeft), bottomRight: parseFloat64(cfg_footnoteRefTextBackgroundRadiusBottomRight))

        let footnoteDefTheme = theme.getFootnoteDefTheme()
        if (cfg_footnoteDefBackgroundColor != "undefined") {
            footnoteDefTheme.setFootnoteDefBackgroundColor(parseColor(cfg_footnoteDefBackgroundColor))
        }
        footnoteDefTheme.setFootnoteDefPadding(top: parseFloat64(cfg_footnoteDefPaddingTop), right: parseFloat64(cfg_footnoteDefPaddingRight), bottom: parseFloat64(cfg_footnoteDefPaddingBottom), left: parseFloat64(cfg_footnoteDefPaddingLeft))
        footnoteDefTheme.setFootnoteDefMargin(top: parseFloat64(cfg_footnoteDefMarginTop), right: parseFloat64(cfg_footnoteDefMarginRight), bottom: parseFloat64(cfg_footnoteDefMarginBottom), left: parseFloat64(cfg_footnoteDefMarginLeft))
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
                            Text("脚注定义")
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
                                ConfigTabSelector(title: "脚注定义背景颜色 - ", options: colorList, defaultValue: "undefined", configKey: "", currentValue: cfg_footnoteDefBackgroundColor, onSelect: { v => cfg_footnoteDefBackgroundColor = v })
                                ConfigTabSelector(title: "脚注定义上外边距 - ", options: marginList, defaultValue: "0", configKey: "", currentValue: cfg_footnoteDefMarginTop, onSelect: { v => cfg_footnoteDefMarginTop = v })
                                ConfigTabSelector(title: "脚注定义右外边距 - ", options: marginList, defaultValue: "0", configKey: "", currentValue: cfg_footnoteDefMarginRight, onSelect: { v => cfg_footnoteDefMarginRight = v })
                                ConfigTabSelector(title: "脚注定义下外边距 - ", options: marginList, defaultValue: "0", configKey: "", currentValue: cfg_footnoteDefMarginBottom, onSelect: { v => cfg_footnoteDefMarginBottom = v })
                                ConfigTabSelector(title: "脚注定义左外边距 - ", options: marginList, defaultValue: "0", configKey: "", currentValue: cfg_footnoteDefMarginLeft, onSelect: { v => cfg_footnoteDefMarginLeft = v })
                                ConfigTabSelector(title: "脚注定义上内边距 - ", options: paddingList, defaultValue: "0", configKey: "", currentValue: cfg_footnoteDefPaddingTop, onSelect: { v => cfg_footnoteDefPaddingTop = v })
                                ConfigTabSelector(title: "脚注定义右内边距 - ", options: paddingList, defaultValue: "0", configKey: "", currentValue: cfg_footnoteDefPaddingRight, onSelect: { v => cfg_footnoteDefPaddingRight = v })
                                ConfigTabSelector(title: "脚注定义下内边距 - ", options: paddingList, defaultValue: "0", configKey: "", currentValue: cfg_footnoteDefPaddingBottom, onSelect: { v => cfg_footnoteDefPaddingBottom = v })
                                ConfigTabSelector(title: "脚注定义左内边距 - ", options: paddingList, defaultValue: "0", configKey: "", currentValue: cfg_footnoteDefPaddingLeft, onSelect: { v => cfg_footnoteDefPaddingLeft = v })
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
                            Text("脚注引用")
                                .fontSize(16.0)
                                .fontColor(0xFFF5F5F5)
                                .fontWeight(FontWeight.Bold)
                                .layoutWeight(1)
                            Text(if (isExpanded3) { "▲" } else { "▼" })
                                .fontSize(16.0)
                                .fontColor(0xFFF5F5F5)
                                .padding(right: 20.0)
                                .onClick {
                                    evt => isExpanded3 = !isExpanded3
                                }
                        }
                        .width(100.percent)
                        .padding(5.0)
                        .margin(5.0)
                        .onClick {
                            evt => isExpanded3 = !isExpanded3
                        }

                        if (isExpanded3) {
                            Column {
                                ConfigTabSelector(title: "脚注引用文本颜色 - ", options: colorList, defaultValue: "#FFFF0000", configKey: "", currentValue: cfg_footnoteRefTextFontColor, onSelect: { v => cfg_footnoteRefTextFontColor = v })
                                ConfigTabSelector(title: "脚注引用下划线颜色 - ", options: colorList, defaultValue: "#FFFF0000", configKey: "", currentValue: cfg_footnoteRefTextDecorationColor, onSelect: { v => cfg_footnoteRefTextDecorationColor = v })
                                ConfigTabSelector(title: "脚注引用背景颜色 - ", options: colorList, defaultValue: "#00000000", configKey: "", currentValue: cfg_footnoteRefTextBackgroundColor, onSelect: { v => cfg_footnoteRefTextBackgroundColor = v })
                                ConfigTabSelector(title: "脚注引用文本尺寸 - ", options: textSizeList, defaultValue: "undefined", configKey: "", currentValue: cfg_footnoteRefTextFontSize, onSelect: { v => cfg_footnoteRefTextFontSize = v })
                                ConfigTabSelector(title: "脚注引用文本字体样式 - ", options: fontStyleList, defaultValue: "undefined", configKey: "", currentValue: cfg_footnoteRefTextFontStyle, onSelect: { v => cfg_footnoteRefTextFontStyle = v })
                                ConfigTabSelector(title: "脚注引用文本字体粗细 - ", options: fontWeightList, defaultValue: "undefined", configKey: "", currentValue: cfg_footnoteRefTextFontWeight, onSelect: { v => cfg_footnoteRefTextFontWeight = v })
                                ConfigTabSelector(title: "脚注引用文本字体 - ", options: textTypefaceList, defaultValue: "undefined", configKey: "", currentValue: cfg_footnoteRefTextFontFamily, onSelect: { v => cfg_footnoteRefTextFontFamily = v })
                                ConfigTabSelector(title: "脚注引用文本行高 - ", options: textLineHeightList, defaultValue: "undefined", configKey: "", currentValue: cfg_footnoteRefTextLineHeight, onSelect: { v => cfg_footnoteRefTextLineHeight = v })
                                ConfigTabSelector(title: "脚注引用文本字符间距 - ", options: textWordSpaceList, defaultValue: "undefined", configKey: "", currentValue: cfg_footnoteRefTextLetterSpacing, onSelect: { v => cfg_footnoteRefTextLetterSpacing = v })
                                ConfigTabSelector(title: "脚注引用文本装饰类型 - ", options: textDecorationTypeList, defaultValue: "Underline", configKey: "", currentValue: cfg_footnoteRefTextDecorationType, onSelect: { v => cfg_footnoteRefTextDecorationType = v })
                                ConfigTabSelector(title: "脚注引用文本装饰样式 - ", options: textDecorationStyleList, defaultValue: "SOLID", configKey: "", currentValue: cfg_footnoteRefTextDecorationStyle, onSelect: { v => cfg_footnoteRefTextDecorationStyle = v })
                                ConfigTabSelector(title: "脚注引用文本背景左上圆角 - ", options: radiusList, defaultValue: "0", configKey: "", currentValue: cfg_footnoteRefTextBackgroundRadiusTopLeft, onSelect: { v => cfg_footnoteRefTextBackgroundRadiusTopLeft = v })
                                ConfigTabSelector(title: "脚注引用文本背景右上圆角 - ", options: radiusList, defaultValue: "0", configKey: "", currentValue: cfg_footnoteRefTextBackgroundRadiusTopRight, onSelect: { v => cfg_footnoteRefTextBackgroundRadiusTopRight = v })
                                ConfigTabSelector(title: "脚注引用文本背景左下圆角 - ", options: radiusList, defaultValue: "0", configKey: "", currentValue: cfg_footnoteRefTextBackgroundRadiusBottomLeft, onSelect: { v => cfg_footnoteRefTextBackgroundRadiusBottomLeft = v })
                                ConfigTabSelector(title: "脚注引用文本背景右下圆角 - ", options: radiusList, defaultValue: "0", configKey: "", currentValue: cfg_footnoteRefTextBackgroundRadiusBottomRight, onSelect: { v => cfg_footnoteRefTextBackgroundRadiusBottomRight = v })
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
