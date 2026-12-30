/**
 * Created on 2026/7/22
 */
package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

@HybridComponentEntry
@Component
class HighlightParagraphPage {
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
    // 长按复制按压背景色：长按未触发弹窗时段落前的背景色（undefined=不设置，用库默认值）
    @State @Watch[onConfigChanged] var cfg_beforeSelectedBackgroundColor: String = "undefined"
    // 长按复制按压背景色：长按放手后选中文字的背景色（undefined=不设置，用库默认值）
    @State @Watch[onConfigChanged] var cfg_selectedBackgroundColor: String = "undefined"
    // 自定义高亮实例注入：开启时创建独立实例经 setMarkdownHighlightParagraph 注入配置，验证配置注入链路
    @State @Watch[onConfigChanged] var cfg_customHighlightInstance: String = "false"
    @State var cfg_openGestureSwipeTest: String = "false"
    @State @Watch[onConfigChanged] var cfg_openGestureSwipe: String = "false"
    @State @Watch[onConfigChanged] var cfg_isDark: String = "false"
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
    var markdownHighlightParagraph: MarkdownHighlightParagraph = MarkdownHighlightParagraph.create()
    var allParagraphNodeHashList: ArrayList<String> = ArrayList<String>() // 存放所有段落的nodehash
    var nodeHashIndex: Int64 = -1
    var defaultHighlightParagraph: ?MarkdownHighlightParagraph = None // 原默认高亮实例（aboutToAppear捕获，关闭注入时恢复）
    var isCustomHighlightInjected: Bool = false // 当前是否已注入自定义实例（仅在开关翻转时切换，避免其他配置变更重建实例丢失状态）

    protected override func aboutToAppear(): Unit {
        // 捕获配置自带的默认高亮实例，供关闭注入时恢复
        defaultHighlightParagraph = markdownConfiguration.getMarkdownHighlightParagraph()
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
        // 长按复制按压背景色配置（对齐ArkTS侧ParagraphDetailsPage）：
        // undefined 传 None 恢复库默认；否则应用所选颜色（内部写入Registry静态供渲染侧读取）
        let highlightParagraph = markdownConfiguration.getMarkdownHighlightParagraph()
        if (cfg_beforeSelectedBackgroundColor == "undefined") {
            highlightParagraph.setBeforeSelectedParagraphBackgroundColor(Option<Color>.None)
        } else {
            highlightParagraph.setBeforeSelectedParagraphBackgroundColor(parseColor(cfg_beforeSelectedBackgroundColor))
        }
        if (cfg_selectedBackgroundColor == "undefined") {
            highlightParagraph.setSelectedParagraphBackgroundColor(Option<Color>.None)
        } else {
            highlightParagraph.setSelectedParagraphBackgroundColor(parseColor(cfg_selectedBackgroundColor))
        }
        // 自定义高亮实例注入用例（覆盖 MarkdownConfiguration.setMarkdownHighlightParagraph）：
        // 仅在开关翻转时执行，避免其他配置变更触发updateConfig时重建实例、丢失已累积的高亮集合状态；
        // 注入后各按钮/查询经getMarkdownHighlightParagraph()拿到的即注入实例（选中集合独立，验证实例隔离）
        let wantCustomInstance = parseBool(cfg_customHighlightInstance)
        if (wantCustomInstance != isCustomHighlightInjected) {
            isCustomHighlightInjected = wantCustomInstance
            if (wantCustomInstance) {
                markdownConfiguration.setMarkdownHighlightParagraph(MarkdownHighlightParagraph.create())
                Hilog.error(111, "test", "--------> 已注入自定义高亮实例（选中集合应为空）")
            } else {
                if (let Some(defaultInstance) <- defaultHighlightParagraph) {
                    markdownConfiguration.setMarkdownHighlightParagraph(defaultInstance)
                }
                Hilog.error(111, "test", "--------> 已恢复默认高亮实例")
            }
        }
        theme.setIsDark(parseBool(cfg_isDark))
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
                                ConfigTabSelector(title: "当前长按未触发弹窗时段落前的背景色 - ", options: colorList, defaultValue: "undefined", configKey: "", currentValue: cfg_beforeSelectedBackgroundColor, onSelect: { v => cfg_beforeSelectedBackgroundColor = v })
                                ConfigTabSelector(title: "当前长按放手后选中文字的背景色 - ", options: colorList, defaultValue: "undefined", configKey: "", currentValue: cfg_selectedBackgroundColor, onSelect: { v => cfg_selectedBackgroundColor = v })
                                ConfigTabSelector(title: "自定义高亮实例注入 - ", options: booleanList, defaultValue: "false", configKey: "", currentValue: cfg_customHighlightInstance, onSelect: { v => cfg_customHighlightInstance = v })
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

                    Row {
                        Button("获取所有段落")
                            .shape(ButtonType.ROUNDED_RECTANGLE)
                            .stateEffect(true)
                            .margin(3).padding(2)
                            .layoutWeight(1)
                            .onClick {
                                evt =>
                                    let highlightParagraph = markdownConfiguration.getMarkdownHighlightParagraph()
                                    markdownHighlightParagraph = highlightParagraph
                                    allParagraphNodeHashList = markdownHighlightParagraph.getAllParagraphItems()
                                    nodeHashIndex = -1
                                    Hilog.error(111, "test", "--------> 获取段落id集合：${allParagraphNodeHashList.size}")
                            }

                        Button("下一条")
                            .shape(ButtonType.ROUNDED_RECTANGLE)
                            .stateEffect(true)
                            .margin(3).padding(2)
                            .layoutWeight(1)
                            .onClick {
                                evt =>
                                    Hilog.error(111, "test", "--------> 下一条：${nodeHashIndex}")
                                    if (allParagraphNodeHashList.size == 0) {
                                        return // 未获取段落列表或列表为空时禁止推进，避免下标越界
                                    }
                                    nodeHashIndex++
                                    if ((nodeHashIndex < allParagraphNodeHashList.size-1) && nodeHashIndex > 0) {
                                        markdownHighlightParagraph.clearParagraphHighlight(allParagraphNodeHashList[nodeHashIndex-1])
                                        var tmp = markdownHighlightParagraph.setParagraphHighlight(allParagraphNodeHashList[nodeHashIndex], Color(0xFFFA8072))
                                    } else {
                                        if (nodeHashIndex == 0) {
                                            var tmp = markdownHighlightParagraph.setParagraphHighlight(allParagraphNodeHashList[nodeHashIndex], Color(0xFFFA8072))
                                        } else {
                                            nodeHashIndex = -1
                                        }
                                    }
                            }

                        Button("上一条")
                            .shape(ButtonType.ROUNDED_RECTANGLE)
                            .stateEffect(true)
                            .margin(3).padding(2)
                            .layoutWeight(1)
                            .onClick {
                                evt =>
                                    Hilog.error(111, "test", "--------> 上一条：${nodeHashIndex}")
                                    if (allParagraphNodeHashList.size == 0) {
                                        return // 未获取段落列表或列表为空时禁止回退，避免下标越界
                                    }
                                    nodeHashIndex--
                                    if ((nodeHashIndex < allParagraphNodeHashList.size-1) && nodeHashIndex >= 0) {
                                        markdownHighlightParagraph.clearParagraphHighlight(allParagraphNodeHashList[nodeHashIndex+1])
                                        var tmp = markdownHighlightParagraph.setParagraphHighlight(allParagraphNodeHashList[nodeHashIndex], Color(0xFFFFD700))
                                    } else {
                                        nodeHashIndex = -1
                                    }
                            }

                        Button("清除所有背景")
                            .shape(ButtonType.ROUNDED_RECTANGLE)
                            .stateEffect(true)
                            .margin(3).padding(2)
                            .layoutWeight(1)
                            .onClick {
                                evt =>
                                    Hilog.error(111, "test", "--------> 清除所有背景")
                                    markdownHighlightParagraph.clearAllParagraphHighlights()
                            }
                    }
                    .width(100.percent)
                    .backgroundColor(0xFFF5F5F5)

                    // 多段同亮演练 + 查询类用例：覆盖 setParagraphHighlight多段同时高亮语义、
                    // getSelectedParagraphItemList / isSelectedParagraphItem /
                    // getBeforeSelectedParagraphBackgroundColor / getSelectedParagraphBackgroundColor
                    Row {
                        Button("多段同亮")
                            .shape(ButtonType.ROUNDED_RECTANGLE)
                            .stateEffect(true)
                            .margin(3).padding(2)
                            .layoutWeight(1)
                            .onClick {
                                evt =>
                                    Hilog.error(111, "test", "--------> 多段同亮")
                                    if (allParagraphNodeHashList.size < 3) {
                                        return // 段落不足3条时跳过，避免下标越界
                                    }
                                    let highlightParagraph = markdownConfiguration.getMarkdownHighlightParagraph()
                                    markdownHighlightParagraph = highlightParagraph
                                    // 不清除旧高亮，依次高亮前3段：验证多段同时保持高亮，
                                    // 且所有已高亮段落统一刷新为最后一次设置的颜色（对齐ArkTS取色语义）；
                                    // 返回值首次应全为true，重复点击应全为false（幂等）
                                    let r0 = highlightParagraph.setParagraphHighlight(allParagraphNodeHashList[0], Color(0xFFFA8072))
                                    let r1 = highlightParagraph.setParagraphHighlight(allParagraphNodeHashList[1], Color(0xFFFFD700))
                                    let r2 = highlightParagraph.setParagraphHighlight(allParagraphNodeHashList[2], Color(0xFF7EC0EE))
                                    Hilog.error(111, "test", "--------> 多段同亮返回值：${r0},${r1},${r2}；可点「查询高亮状态」确认集合为3条")
                            }

                        Button("查询高亮状态")
                            .shape(ButtonType.ROUNDED_RECTANGLE)
                            .stateEffect(true)
                            .margin(3).padding(2)
                            .layoutWeight(1)
                            .onClick {
                                evt =>
                                    let highlightParagraph = markdownConfiguration.getMarkdownHighlightParagraph()
                                    markdownHighlightParagraph = highlightParagraph
                                    // getSelectedParagraphItemList：读取当前高亮段落集合
                                    let selectedList = highlightParagraph.getSelectedParagraphItemList()
                                    var listText = ""
                                    for (item in selectedList) {
                                        listText += item + ","
                                    }
                                    Hilog.error(111, "test", "--------> 已高亮段落集合(${selectedList.size}条)：${listText}")
                                    // isSelectedParagraphItem：逐条校验已高亮段落（多段同亮后应逐条为true）
                                    for (item in selectedList) {
                                        Hilog.error(111, "test", "--------> isSelectedParagraphItem(${item})：${highlightParagraph.isSelectedParagraphItem(item)}")
                                    }
                            }

                        Button("查询按压背景色")
                            .shape(ButtonType.ROUNDED_RECTANGLE)
                            .stateEffect(true)
                            .margin(3).padding(2)
                            .layoutWeight(1)
                            .onClick {
                                evt =>
                                    let highlightParagraph = markdownConfiguration.getMarkdownHighlightParagraph()
                                    markdownHighlightParagraph = highlightParagraph
                                    // getBeforeSelectedParagraphBackgroundColor：回读长按未触发弹窗时段落前的背景色（toUInt32输出ARGB十进制值）
                                    match (highlightParagraph.getBeforeSelectedParagraphBackgroundColor()) {
                                        case Some(c) => Hilog.error(111, "test", "--------> 长按前背景色：${c.toUInt32()}")
                                        case None => Hilog.error(111, "test", "--------> 长按前背景色：未设置")
                                    }
                                    // getSelectedParagraphBackgroundColor：回读长按放手后选中文字的背景色
                                    match (highlightParagraph.getSelectedParagraphBackgroundColor()) {
                                        case Some(c) => Hilog.error(111, "test", "--------> 长按选中背景色：${c.toUInt32()}")
                                        case None => Hilog.error(111, "test", "--------> 长按选中背景色：未设置")
                                    }
                            }
                    }
                    .width(100.percent)
                    .backgroundColor(0xFFF5F5F5)

                    if (mdStr != "") {
                        Text("预览: " + selectedFileName)
                            .fontSize(14.0)
                            .fontColor(0xFF333333)
                            .margin(top: 10.0, left: 5.0)
                        Column {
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
