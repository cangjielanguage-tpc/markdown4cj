package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*
import ohos.resource_manager.ResourceManager

/**
 * 图片测试用例页面（同页预览模式）
 *
 * 上方为配置面板，点击文件名后在当前页面下方直接渲染 Markdown 预览。
 */
@HybridComponentEntry
@Component
class ImagePage {
    @State
    var fileListStr: String = getGlobalString("fileList")
    @State
    var isExpanded1: Bool = false
    @State
    var isExpanded2: Bool = false
    @State
    var isExpanded3: Bool = false
    @State
    var isExpanded4: Bool = false
    // ---------------- 预览相关
    @State
    var mdStr: String = ""
    @State
    var isInputEnded: Bool = true
    @State
    var incrementalAnalysis: Bool = false
    @State
    var selectedFileName: String = ""
    var arr: Array<Rune> = Array<Rune>()
    var scroller: Scroller = Scroller()
    var contentScroller: Scroller = Scroller() // 内容区滚动容器专用，用于增量加载时保持居底
    var loadGeneration: Int64 = 0 // 流式加载世代计数：切换文件时使旧的流式循环失效，防止旧内容追加到新文件内容上
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    // 插件按配置构建，对齐 ArkUI setPlugin()
    var markdownPlugin: Markdown = Markdown.builder().usePlugin(NodeIdPlugin.create()).includeSourceSpans(2) /* 增量解析必需：唯一ID标识插件+记录SourceSpan，均须最后添加 */.build()
    @State var cfg_isFull: String = "true"
    @State var cfg_incrementalAnalysis: String = "false"
    @State var cfg_enableParseThrottle: String = "false"
    @State var cfg_parseThrottleMs: String = "200"
    @State var cfg_time: String = "50"
    @State var cfg_textNumber: String = "10"
    @State var cfg_isMarkdownParserSync: String = "false"
    @State var cfg_isOnCopy: String = "false"
    @State var cfg_blockMarginTop: String = "8"
    @State var cfg_blockMarginRight: String = "0"
    @State var cfg_blockMarginBottom: String = "8"
    @State var cfg_blockMarginLeft: String = "0"
    @State var cfg_markdownBlockSpacing: String = "8"
    @State var cfg_isLineBreak: String = "false"
    @State var cfg_backgroundColor: String = "#00000000"
    @State var cfg_openGestureSwipeTest: String = "false"
    @State var cfg_openGestureSwipe: String = "false"
    @State var cfg_imageBorderColor: String = "#FF000000"
    @State var cfg_imageBorderWidth: String = "0"
    @State var cfg_imageFitType: String = "Contain"
    @State var cfg_imageAutoResize: String = "true"
    @State var cfg_imagePlaceholder: String = "undefined"
    @State var cfg_imageMaximumWidth: String = "100%"
    @State var cfg_imageDownloadButtonVisible: String = "false"

    @State var cfg_imageMarginTop: String = "0"
    @State var cfg_imageMarginRight: String = "0"
    @State var cfg_imageMarginBottom: String = "0"
    @State var cfg_imageMarginLeft: String = "0"
    @State var cfg_imageRadiusTopLeft: String = "0"
    @State var cfg_imageRadiusTopRight: String = "0"
    @State var cfg_imageRadiusBottomLeft: String = "0"
    @State var cfg_imageRadiusBottomRight: String = "0"
    @State var cfg_imageBorderStyle: String = "Solid"
    @State var cfg_imageMixedLayout: String = "true"
    @State var cfg_imageReplace: String = "false"
    @State var cfg_imageFixedRatioWidth: String = "undefined"
    @State var cfg_imageMaxHeight: String = "undefined"
    @State var cfg_imageHeight: String = "undefined"
    @State var cfg_imageMaxWidth: String = "undefined"
    @State var cfg_imageWidth: String = "undefined"
    @State var cfg_imageBottomLayoutMarginTop: String = "14"
    @State var cfg_imageDownloadButtonWidth: String = "296"
    @State var cfg_imageDownloadButtonHeight: String = "44"
    @State var cfg_imageDownloadButtonRadius: String = "22"
    @State var cfg_imageDownloadButtonIconTextGap: String = "6"
    @State var cfg_imageDownloadButtonIcon: String = "undefined"
    @State var cfg_imageDownloadButtonIconWidth: String = "18"
    @State var cfg_imageDownloadButtonIconHeight: String = "18"
    @State var cfg_imageDownloadButtonBackgroundColor: String = "#FFF5F5F5"
    @State var cfg_imageDownloadButtonText: String = "下载图片"
    @State var cfg_imageDownloadButtonTextFontColor: String = "#E6000000"
    @State var cfg_imageDownloadButtonTextFontSize: String = "16"
    @State var cfg_imageDownloadButtonTextFontStyle: String = "Normal"
    @State var cfg_imageDownloadButtonTextFontWeight: String = "Medium"
    @State var cfg_imageDownloadButtonTextFontFamily: String = "HarmonyOS Sans"
    @State var cfg_imageDownloadButtonTextLineHeight: String = "22"

    func getFileList(): Array<String> {
        if (fileListStr == "") {
            return []
        }
        return fileListStr.split(",")
    }

    /**
     * 对齐 ArkUI setPlugin()：仅启用 Html/ImageStyle/ImageCollect，
     * ImageTextMixPlugin（去除图文混排插件）仅在关闭图片混合布局时启用。
     */
    func buildPlugin(): Markdown {
        if (parseBool(cfg_imageMixedLayout)) {
            return Markdown.builder()
                .usePlugin(HtmlPlugin.create())
                .usePlugin(ImageStylePlugin.create())
                .usePlugin(ImageCollectPlugin.create())
                .usePlugin(NodeIdPlugin.create()) // 增量解析必需：唯一ID标识插件，须最后添加
                .includeSourceSpans(2) // 增量解析必需：记录SourceSpan供增量定位脏块，须最后添加
                .build()
        }
        return Markdown.builder()
            .usePlugin(HtmlPlugin.create())
            .usePlugin(ImageStylePlugin.create())
            .usePlugin(ImageCollectPlugin.create())
            .usePlugin(ImageTextMixPlugin.create())
            .usePlugin(NodeIdPlugin.create()) // 增量解析必需：唯一ID标识插件，须最后添加
            .includeSourceSpans(2) // 增量解析必需：记录SourceSpan供增量定位脏块，须最后添加
            .build()
    }

    func imageCallbackCallback(str: String): ?Array<UInt8> {
        // 对齐ArkUI ImageDetailsPage.setImageReplaceCallback：所有URL无条件返回替换图字节
        // （原4个写死URL白名单导致其余图片返回None回退原图，表现为"替换只生效一半/图片没有替换"）
        var arr: ?Array<UInt8> = Option<Array<UInt8>>.None
        let a = @r(app.media.app_icon)
        if (let Some(w) <- GlobalContext.getContext()) {
            var resourceManager = ResourceManager.getResourceManager(w)
            arr = resourceManager.getMediaContent(a, 0)
        }
        return arr
    }

    // 点击文件名：按当前配置重建插件与配置对象，在当前页面加载预览
    func loadFile(item: String) {
        selectedFileName = item
        markdownPlugin = buildPlugin()
        markdownConfiguration = MarkdownConfiguration.createEmpty()
        markdownConfiguration.setMarkdownTheme(MarkdownTheme.createDefault())
        // 对齐 ArkUI：仅开启 imageReplace 时才挂图片替换回调
        if (parseBool(cfg_imageReplace)) {
            markdownConfiguration.setImageCallbackCallback(imageCallbackCallback)
        }
        updateConfig()
        loadSelectedFile()
    }

    func loadSelectedFile(): Unit {
        let rawFilePath = getGlobalString("rawFilePath")
        let fullPath = rawFilePath + "/" + selectedFileName
        callGlobalFunc("loadContent", fullPath)
        let fullContent = getGlobalString("markdownContent")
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
        if (let Some(v) <- GlobalContext.getContext()) {
            globalTheme.setStageContext(v)
        }

        let imageTheme = theme.getImageTheme()
        if (cfg_imageBorderColor != "undefined") {
            imageTheme.setImageBorderColor(parseColor(cfg_imageBorderColor))
        }
        if (cfg_imageBorderWidth != "undefined") {
            imageTheme.setImageBorderWidth(parseFloat64(cfg_imageBorderWidth))
        }
        imageTheme.setImageFitType(parseImageFit(cfg_imageFitType))
        imageTheme.setImageAutoResize(parseBool(cfg_imageAutoResize))
        if (let Some(v) <- parseAppResource(cfg_imagePlaceholder)) {
            imageTheme.setImagePlaceholder(v)
        }
        imageTheme.setImageMaximumWidth(parsePercent(cfg_imageMaximumWidth))
        imageTheme.setImageDownloadButtonVisible(parseBool(cfg_imageDownloadButtonVisible))
        imageTheme.setImageBorderStyle(parseBorderStyle(cfg_imageBorderStyle))
        imageTheme.setIsImageMixedLayout(parseBool(cfg_imageMixedLayout))
        if (cfg_imageFixedRatioWidth != "undefined") {
            imageTheme.setImageFixedRatioWidth(parsePercent(cfg_imageFixedRatioWidth))
        }
        if (cfg_imageMaxHeight != "undefined") {
            imageTheme.setImageMaxHeight(parseFloat64(cfg_imageMaxHeight))
        }
        if (cfg_imageHeight != "undefined") {
            imageTheme.setImageHeight(parseFloat64(cfg_imageHeight))
        }
        if (cfg_imageMaxWidth != "undefined") {
            imageTheme.setImageMaxWidth(parseFloat64(cfg_imageMaxWidth))
        }
        if (cfg_imageWidth != "undefined") {
            imageTheme.setImageWidth(parseFloat64(cfg_imageWidth))
        }
        imageTheme.setImageBottomLayoutMarginTop(parseFloat64(cfg_imageBottomLayoutMarginTop))
        imageTheme.setImageDownloadButtonWidth(parseFloat64(cfg_imageDownloadButtonWidth))
        imageTheme.setImageDownloadButtonHeight(parseFloat64(cfg_imageDownloadButtonHeight))
        imageTheme.setImageDownloadButtonRadius(parseFloat64(cfg_imageDownloadButtonRadius))
        imageTheme.setImageDownloadButtonIconTextGap(parseFloat64(cfg_imageDownloadButtonIconTextGap))
        if (let Some(v) <- parseAppResource(cfg_imageDownloadButtonIcon)) {
            imageTheme.setImageDownloadButtonIcon(v)
        }
        imageTheme.setImageDownloadButtonIconWidth(parseFloat64(cfg_imageDownloadButtonIconWidth))
        imageTheme.setImageDownloadButtonIconHeight(parseFloat64(cfg_imageDownloadButtonIconHeight))
        if (cfg_imageDownloadButtonBackgroundColor != "undefined") {
            imageTheme.setImageDownloadButtonBackgroundColor(parseColor(cfg_imageDownloadButtonBackgroundColor))
        }
        imageTheme.setImageDownloadButtonText(cfg_imageDownloadButtonText)
        if (cfg_imageDownloadButtonTextFontColor != "undefined") {
            imageTheme.setImageDownloadButtonTextFontColor(parseColor(cfg_imageDownloadButtonTextFontColor))
        }
        if (cfg_imageDownloadButtonTextFontSize != "undefined") {
            imageTheme.setImageDownloadButtonTextFontSize(parseFloat64(cfg_imageDownloadButtonTextFontSize))
        }
        if (cfg_imageDownloadButtonTextFontStyle != "undefined") {
            imageTheme.setImageDownloadButtonTextFontStyle(parseFontStyle(cfg_imageDownloadButtonTextFontStyle))
        }
        imageTheme.setImageDownloadButtonTextFontWeight(parseFontWeight(cfg_imageDownloadButtonTextFontWeight))
        if (cfg_imageDownloadButtonTextFontFamily != "undefined") {
            imageTheme.setImageDownloadButtonTextFontFamily(cfg_imageDownloadButtonTextFontFamily)
        }
        if (cfg_imageDownloadButtonTextLineHeight != "undefined") {
            imageTheme.setImageDownloadButtonTextLineHeight(parseFloat64(cfg_imageDownloadButtonTextLineHeight))
        }
        imageTheme.setImageMargin(top: parseFloat64(cfg_imageMarginTop), right: parseFloat64(cfg_imageMarginRight), bottom: parseFloat64(cfg_imageMarginBottom), left: parseFloat64(cfg_imageMarginLeft))
        imageTheme.setImageBorderRadius(topLeft: parseFloat64(cfg_imageRadiusTopLeft), topRight: parseFloat64(cfg_imageRadiusTopRight), bottomLeft: parseFloat64(cfg_imageRadiusBottomLeft), bottomRight: parseFloat64(cfg_imageRadiusBottomRight))
    }

    protected override func aboutToDisappear(): Unit {
        // 兜底：桥接层卸载链 unloadFunc() 不传 id，宏生成的 removeHybridPage(id) 失效，
        // 页面实例永久留在 CJPageEntry.entries_ 进程级注册表（实测 ~2.5MB/页，GC 0 回收）。
        // 注册 key 即本页面实例的 id()（宏生成 load() 的返回值），销毁时主动移除自己防整页对象图被钉住。
        CJPageEntry.getInstance().removeHybridPage(this.id())
    }

    public func build() {
        Column {
            Text("点击文件名加载预览:")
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
                                ConfigTabSelector(title: "长按复制粘贴 - ", options: booleanList, defaultValue: "false", configKey: "", currentValue: cfg_isOnCopy, onSelect: { v => cfg_isOnCopy = v })
                                ConfigTabSelector(title: "全局上外边距 - ", options: marginList, defaultValue: "8", configKey: "", currentValue: cfg_blockMarginTop, onSelect: { v => cfg_blockMarginTop = v })
                                ConfigTabSelector(title: "全局右外边距 - ", options: marginList, defaultValue: "0", configKey: "", currentValue: cfg_blockMarginRight, onSelect: { v => cfg_blockMarginRight = v })
                                ConfigTabSelector(title: "全局下外边距 - ", options: marginList, defaultValue: "8", configKey: "", currentValue: cfg_blockMarginBottom, onSelect: { v => cfg_blockMarginBottom = v })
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
                            Text("图片边距和边框")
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
                                ConfigTabSelector(title: "图片边框颜色 - ", options: colorList, defaultValue: "#FF000000", configKey: "", currentValue: cfg_imageBorderColor, onSelect: { v => cfg_imageBorderColor = v })
                                ConfigTabSelector(title: "图片边框宽度 - ", options: lineOrBorderWidthList, defaultValue: "0", configKey: "", currentValue: cfg_imageBorderWidth, onSelect: { v => cfg_imageBorderWidth = v })
                                ConfigTabSelector(title: "图片上外边距 - ", options: marginList, defaultValue: "0", configKey: "", currentValue: cfg_imageMarginTop, onSelect: { v => cfg_imageMarginTop = v })
                                ConfigTabSelector(title: "图片右外边距 - ", options: marginList, defaultValue: "0", configKey: "", currentValue: cfg_imageMarginRight, onSelect: { v => cfg_imageMarginRight = v })
                                ConfigTabSelector(title: "图片下外边距 - ", options: marginList, defaultValue: "0", configKey: "", currentValue: cfg_imageMarginBottom, onSelect: { v => cfg_imageMarginBottom = v })
                                ConfigTabSelector(title: "图片左外边距 - ", options: marginList, defaultValue: "0", configKey: "", currentValue: cfg_imageMarginLeft, onSelect: { v => cfg_imageMarginLeft = v })
                                ConfigTabSelector(title: "图片圆角左上圆角 - ", options: radiusList, defaultValue: "0", configKey: "", currentValue: cfg_imageRadiusTopLeft, onSelect: { v => cfg_imageRadiusTopLeft = v })
                                ConfigTabSelector(title: "图片圆角右上圆角 - ", options: radiusList, defaultValue: "0", configKey: "", currentValue: cfg_imageRadiusTopRight, onSelect: { v => cfg_imageRadiusTopRight = v })
                                ConfigTabSelector(title: "图片圆角左下圆角 - ", options: radiusList, defaultValue: "0", configKey: "", currentValue: cfg_imageRadiusBottomLeft, onSelect: { v => cfg_imageRadiusBottomLeft = v })
                                ConfigTabSelector(title: "图片圆角右下圆角 - ", options: radiusList, defaultValue: "0", configKey: "", currentValue: cfg_imageRadiusBottomRight, onSelect: { v => cfg_imageRadiusBottomRight = v })
                                ConfigTabSelector(title: "图片边框样式 - ", options: borderStyleList, defaultValue: "Solid", configKey: "", currentValue: cfg_imageBorderStyle, onSelect: { v => cfg_imageBorderStyle = v })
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
                            Text("图片设置和其他")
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
                                ConfigTabSelector(title: "是否触发图片替换事件 - ", options: booleanList, defaultValue: "false", configKey: "", currentValue: cfg_imageReplace, onSelect: { v => cfg_imageReplace = v })
                                ConfigTabSelector(title: "图片适应方式 - ", options: imageFitList, defaultValue: "Contain", configKey: "", currentValue: cfg_imageFitType, onSelect: { v => cfg_imageFitType = v })
                                ConfigTabSelector(title: "图片自动调整 - ", options: booleanList, defaultValue: "true", configKey: "", currentValue: cfg_imageAutoResize, onSelect: { v => cfg_imageAutoResize = v })
                                ConfigTabSelector(title: "图片默认占位图 - ", options: iconShortList, defaultValue: "undefined", configKey: "", currentValue: cfg_imagePlaceholder, onSelect: { v => cfg_imagePlaceholder = v })
                                ConfigTabSelector(title: "图片基于自身宽度缩放百分比 - ", options: percentList, defaultValue: "100%", configKey: "", currentValue: cfg_imageMaximumWidth, onSelect: { v => cfg_imageMaximumWidth = v })
                                ConfigTabSelector(title: "图片是否混合布局 - ", options: booleanList, defaultValue: "true", configKey: "", currentValue: cfg_imageMixedLayout, onSelect: { v => cfg_imageMixedLayout = v })
                                ConfigTabSelector(title: "图片基于父布局宽度缩放百分比 - ", options: percentList, defaultValue: "undefined", configKey: "", currentValue: cfg_imageFixedRatioWidth, onSelect: { v => cfg_imageFixedRatioWidth = v })
                                ConfigTabSelector(title: "图片最大高度 - ", options: imageWidthOrHeightList, defaultValue: "undefined", configKey: "", currentValue: cfg_imageMaxHeight, onSelect: { v => cfg_imageMaxHeight = v })
                                ConfigTabSelector(title: "图片高度 - ", options: imageWidthOrHeightList, defaultValue: "undefined", configKey: "", currentValue: cfg_imageHeight, onSelect: { v => cfg_imageHeight = v })
                                ConfigTabSelector(title: "图片最大宽度 - ", options: imageWidthOrHeightList, defaultValue: "undefined", configKey: "", currentValue: cfg_imageMaxWidth, onSelect: { v => cfg_imageMaxWidth = v })
                                ConfigTabSelector(title: "图片宽度 - ", options: imageWidthOrHeightList, defaultValue: "undefined", configKey: "", currentValue: cfg_imageWidth, onSelect: { v => cfg_imageWidth = v })
                                ConfigTabSelector(title: "图片底部布局距图片上边距 - ", options: marginList, defaultValue: "14", configKey: "", currentValue: cfg_imageBottomLayoutMarginTop, onSelect: { v => cfg_imageBottomLayoutMarginTop = v })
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
                            Text("图片下载按钮")
                                .fontSize(16.0)
                                .fontColor(0xFFF5F5F5)
                                .fontWeight(FontWeight.Bold)
                                .layoutWeight(1)
                            Text(if (isExpanded4) { "▲" } else { "▼" })
                                .fontSize(16.0)
                                .fontColor(0xFFF5F5F5)
                                .padding(right: 20.0)
                                .onClick {
                                    evt => isExpanded4 = !isExpanded4
                                }
                        }
                        .width(100.percent)
                        .padding(5.0)
                        .margin(5.0)
                        .onClick {
                            evt => isExpanded4 = !isExpanded4
                        }

                        if (isExpanded4) {
                            Column {
                                ConfigTabSelector(title: "图片下载按钮可见 - ", options: booleanList, defaultValue: "false", configKey: "", currentValue: cfg_imageDownloadButtonVisible, onSelect: { v => cfg_imageDownloadButtonVisible = v })
                                ConfigTabSelector(title: "图片下载按钮宽度 - ", options: widthOrHeightList, defaultValue: "296", configKey: "", currentValue: cfg_imageDownloadButtonWidth, onSelect: { v => cfg_imageDownloadButtonWidth = v })
                                ConfigTabSelector(title: "图片下载按钮高度 - ", options: widthOrHeightList, defaultValue: "44", configKey: "", currentValue: cfg_imageDownloadButtonHeight, onSelect: { v => cfg_imageDownloadButtonHeight = v })
                                ConfigTabSelector(title: "图片下载按钮圆角 - ", options: radiusList, defaultValue: "22", configKey: "", currentValue: cfg_imageDownloadButtonRadius, onSelect: { v => cfg_imageDownloadButtonRadius = v })
                                ConfigTabSelector(title: "图片下载按钮图标 - ", options: iconShortList, defaultValue: "undefined", configKey: "", currentValue: cfg_imageDownloadButtonIcon, onSelect: { v => cfg_imageDownloadButtonIcon = v })
                                ConfigTabSelector(title: "图片下载按钮图标和文本间距 - ", options: spaceList, defaultValue: "6", configKey: "", currentValue: cfg_imageDownloadButtonIconTextGap, onSelect: { v => cfg_imageDownloadButtonIconTextGap = v })
                                ConfigTabSelector(title: "图片下载按钮图标宽度 - ", options: widthOrHeightList, defaultValue: "18", configKey: "", currentValue: cfg_imageDownloadButtonIconWidth, onSelect: { v => cfg_imageDownloadButtonIconWidth = v })
                                ConfigTabSelector(title: "图片下载按钮图标高度 - ", options: widthOrHeightList, defaultValue: "18", configKey: "", currentValue: cfg_imageDownloadButtonIconHeight, onSelect: { v => cfg_imageDownloadButtonIconHeight = v })
                                ConfigTabSelector(title: "图片下载按钮背景颜色 - ", options: colorList, defaultValue: "#FFF5F5F5", configKey: "", currentValue: cfg_imageDownloadButtonBackgroundColor, onSelect: { v => cfg_imageDownloadButtonBackgroundColor = v })
                                ConfigTabSelector(title: "图片下载按钮默认文本 - ", options: imageDownloadButtonTextList, defaultValue: "下载图片", configKey: "", currentValue: cfg_imageDownloadButtonText, onSelect: { v => cfg_imageDownloadButtonText = v })
                                ConfigTabSelector(title: "图片下载按钮文本颜色 - ", options: colorList, defaultValue: "#E6000000", configKey: "", currentValue: cfg_imageDownloadButtonTextFontColor, onSelect: { v => cfg_imageDownloadButtonTextFontColor = v })
                                ConfigTabSelector(title: "图片下载按钮文本尺寸 - ", options: textSizeList, defaultValue: "16", configKey: "", currentValue: cfg_imageDownloadButtonTextFontSize, onSelect: { v => cfg_imageDownloadButtonTextFontSize = v })
                                ConfigTabSelector(title: "图片下载按钮文本字体样式 - ", options: fontStyleList, defaultValue: "Normal", configKey: "", currentValue: cfg_imageDownloadButtonTextFontStyle, onSelect: { v => cfg_imageDownloadButtonTextFontStyle = v })
                                ConfigTabSelector(title: "图片下载按钮文本字体粗细 - ", options: fontWeightList, defaultValue: "Medium", configKey: "", currentValue: cfg_imageDownloadButtonTextFontWeight, onSelect: { v => cfg_imageDownloadButtonTextFontWeight = v })
                                ConfigTabSelector(title: "图片下载按钮文本字体 - ", options: textTypefaceList, defaultValue: "HarmonyOS Sans", configKey: "", currentValue: cfg_imageDownloadButtonTextFontFamily, onSelect: { v => cfg_imageDownloadButtonTextFontFamily = v })
                                ConfigTabSelector(title: "图片下载按钮文本行高 - ", options: textLineHeightList, defaultValue: "22", configKey: "", currentValue: cfg_imageDownloadButtonTextLineHeight, onSelect: { v => cfg_imageDownloadButtonTextLineHeight = v })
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
