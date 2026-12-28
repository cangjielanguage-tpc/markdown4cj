package markdown.components

import ohos.state_macro_manage.*

protected let prism: Prism = Prism(GrammarLocatorGrammarUtils())

// 对齐ArkUI内层key的-i段编码语义：Length未实现ToString，按单位类型展开为数值串（vp/px/percent自定界）
func blockImageKeyLengthStr(length: ?Length): String {
    if (let Some(l) <- length) {
        return match (l.unitType) {
            case LengthType.vp(v) => "v${v.value}"
            case LengthType.px(v) => match (px2vp(v.px)) {
                case Some(vpLen) => "p${vpLen.value}"
                case None => "p${v.px.value}" // px2vp失败兜底：直接用px数值保证key稳定
            }
            case LengthType.percent(v) => "%${v}"
            case _ => "x"
        }
    }
    return "-"
}

/**
 * 构建渲染用Markdown插件链（统一出口：渲染组件与外部独立实例共用，保证插件链配置一致）
 *
 * @param setextEnabled 是否解析setext标题（true:沿用内置Heading解析流程；false:挂载ATX-only标题解析插件关闭setext）
 * @return Markdown 解析器实例
 */
func createMarkdownPluginChain(setextEnabled: Bool): Markdown {
    var chain = Markdown.builder()
    if (!setextEnabled) {
        // 关闭setext：需最先挂载（插件内部整集替换enabledBlockTypes并注册ATX-only标题工厂，对齐解析器测试中的挂载位置）
        chain = chain.usePlugin(CustomHeadingParserPlugin(setextEnabled))
    }
    return chain
        .usePlugin(HtmlPlugin.create()) // HTML插件
        .usePlugin(TaskListPlugin.create()) // 任务列表插件
        .usePlugin(StrikethroughPlugin.create()) // 删除线插件
        .usePlugin(TablePlugin.create()) // 表格插件
        .usePlugin(LatexMathPluginV2.create()) // 数学公式插件
        .usePlugin(BlockAudioPlugin.create()) // 音频插件
        .usePlugin(BlockVideoPlugin.create()) // 视频插件
        .usePlugin(LinkifyPlugin.create([])) // 自动链接插件
        .usePlugin(ImageSlidePlugin.create()) // 幻灯片插件
        .usePlugin(ImageStylePlugin.create()) // ImageStyle插件
        .usePlugin(CodeListPlugin.create()) // 代码列表标签插件
        .usePlugin(FootnotePlugin.create()) // 脚注插件
        .usePlugin(TocPlugin.create()) // TOC插件
        .usePlugin(ImageCollectPlugin.create()) // 图片列表插件
        .usePlugin(NodeIdPlugin.create()) // 唯一ID标识插件（必须最后添加）
        .includeSourceSpans(2) // BLOCKS_AND_INLINES（必须最后设置）
        .build() // markdown插件
}

/**
 * Markdown预览自定义控件
 */
@Component
public class MarkdownComponent {
    @Prop
    @Watch[refreshData]
    var output: String // 外部传入的Markdown文档
    @Prop
    @Watch[inputEndedData]
    var isInputEnded: Bool // 流式输入是否输入结束(true:结束输入,false:持续输入)
    @Prop
    @Watch[analysisData]
    var incrementalAnalysis: Bool // markdown是否增量解析(true:增量解析,false:全量解析)
    @Prop
    var markdownConfiguration: MarkdownConfiguration // markdown配置
    // markdown插件链（解析器）
    // 【线程安全】Markdown解析器实例非线程安全：本组件会在worker线程调用该实例解析。
    // 同一实例不可再从其他线程使用（如主线程调preMarkwonHeightByNode做高度估算），
    // 否则并发解析会损坏插件内部状态导致随机SIGSEGV。
    // 需要在别处解析时，请为该用途单独构建一份插件链（配置一致即可）。
    var markdownPlugin: Markdown = createMarkdownPluginChain(true) // markdown插件（默认按CommonMark解析setext标题，aboutToAppear按配置重建）
    @BuilderParam
    var adBuilder: (NodeView) -> Unit = ADBuilder // 自定义广告块结构布局
    @BuilderParam
    var videoBuilder: (NodeView, MarkdownTheme, (String) -> Unit, (String, (String, Float64, Int64) -> Unit) -> Unit, ?(String) -> Unit, ?(String) -> Unit) -> Unit = VideoBuilder // 自定义视频块结构布局
    @BuilderParam
    var audioBuilder: (NodeView, MarkdownTheme, ?(String) -> Unit) -> Unit = AudioBuilder // 自定义音频块结构布局
    @BuilderParam
    var customBlockBuilder: (NodeView, Int64) -> Unit = CustomBlockBuilder // 自定义块结构布局
    @BuilderParam
    var customHeadingLineBuilder: (NodeView, Int64) -> Unit = CustomHeadingLineBuilder // 自定义行内标题布局
    @BuilderParam
    var customParagraphLineBuilder: (NodeView, Int64) -> Unit = CustomParagraphLineBuilder // 自定义行内段落布局
    @BuilderParam
    var customTableLineBuilder: (NodeView, Int64) -> Unit = CustomTableLineBuilder // 自定义行内表格布局
    @BuilderParam
    var blockImageCardComponent: (String, String, String) -> Unit = CustomBlockImageBuilder  //自定义卡片布局块级图片
    @BuilderParam
    var blockLinkCardComponent: (String, String, String) -> Unit = CustomBlockLinkBuilder  //自定义卡片布局行内链接
    @State
    var componentWidth: Float64 = 0.0 // 控件宽度 - 单位vp
    @State
    var tableBlockComponentWidth: Float64 = 0.0 // 表格控件宽度 - 单位vp
    var indexFootnoteHashMap: HashMap<String, Int64> = HashMap<String, Int64>() // 脚注事件回调数据
    var indexTocHashMap: HashMap<Int64, Int64> = HashMap<Int64, Int64>() // toc事件回调数据
    let scroller: Scroller // list控制器
    let scrollerCode: Scroller = Scroller() // 单独代码块list控制器
    var incBase: ?IncreaseParserV2 = Option<IncreaseParserV2>.None // markdown解析器
    let parseReentrantMutex: Mutex = Mutex() // 锁
    let isRefreshData: AtomicBool = AtomicBool(true) // 刷新判定
    var nodeViewDataSource: NodeViewDataSource = NodeViewDataSource(ArrayList<NodeView>()) // 懒加载数据源
    var imageAndVideoList: ArrayList<String> = ArrayList<String>() // 所有图片视频的url
    var oldOutput: String = "" // 上一次的输入内容
    let isThrottled: AtomicBool = AtomicBool(false) // 节流标志
    let hasPendingRefresh: AtomicBool = AtomicBool(false) // 节流期间有未处理的刷新请求
    let isAlive: AtomicBool = AtomicBool(true) // 组件存活标志（用于定时器回调守卫）
    var throttleTimer: ?Timer = None // 节流定时器
    @Provide["mdStickyHolder"]
    var stickyHolder: StickyScrollYHolder = StickyScrollYHolder() // 表格吸顶滚动Y持有者（@Provide供后代Table @Consume）
    @Provide
    var placeholderPixelMap: ?PixelMap = Option<PixelMap>.None // 图片占位图预解码缓存（对齐ArkUI @Provide placeholderImage：双端同参数原尺寸解码后1:1渲染，规避两端Image组件各自降采样的线条灰度差异）
    @Provide
    var placeholderImageWidth: Float64 = 0.0 // 占位图自然宽（对齐ArkUI @Provide placeholderImageWidth）- 单位px；与占位图同一次解码写回，子组件据此按约束计算占位图显示尺寸
    @Provide
    var placeholderImageHeight: Float64 = 0.0 // 占位图自然高 - 单位px
    var placeholderFut: ?Future<Unit> = Option<Future<Unit>>.None // 占位图解码子线程
    // 根 List 的唯一 id（.id() 用）
    // 子组件 onVisibleAreaChange 已考虑所有祖先裁剪，不再需要查询 List rect
    var listRootId: String = ""
    // interopOnSizeChange 的 Registry 中转键：真实回调存 MarkdownSizeChangeRegistry（aboutToDisappear 注销），
    // shim 闭包只捕获此 id，避免捕获组件状态导致整页对象图被桥接层钉住（泄漏修复）
    var sizeChangeId: Int64 = 0
    @State
    var lastViewIndex: Int64 = 0 // 最后一条数据的位置

    protected override func aboutToAppear(): Unit {
        if (markdownConfiguration.markdownTheme.codeBlockTheme.codeBlockIsDark) {
            markdownConfiguration.markdownTheme.prismTheme = PrismThemeDarcula.create()
        } else {
            markdownConfiguration.markdownTheme.prismTheme = PrismThemeDefault.create()
        }
        // 标题setext解析开关：默认开启沿用成员初始化时的插件链；关闭时挂载ATX-only标题解析插件重建插件链
        // （必须在首次解析前完成，此处赋值时机早于incBase创建与refreshData首次解析）
        if (!markdownConfiguration.setextEnabled) {
            markdownPlugin = createMarkdownPluginChain(markdownConfiguration.setextEnabled)
        }
        incBase = IncreaseParserV2(markdownPlugin) // 加载插件
        // 控件宽度初值保持0，不预设屏幕宽：与ArkUI一致，宽度必须由根List的onSizeChange给出真实值。
        // 若预设屏幕宽，首次进入页面时会在该伪有效宽度上渲染公式/图片并固化到ForEach item，
        // 待onSizeChange收敛到真实宽度后（第二次进入才正常）造成两次显示不一致。
        // 表格吸顶初始化
        if (markdownConfiguration.markdownTheme.tableTheme.tableStickyHeader) {
            stickyHolder.setEnabled(true)
            stickyHolder.setScroller(scroller)
        }
        if (let Some(ctrl) <- markdownConfiguration.scrollController) {
            // 外层Scroll滚动模式（非固定高度场景）：页面通过controller传递relativeScrollY
            ctrl.setListener({ y: Float64 => stickyHolder.setY(y) })
        }
        // 链接曝光初始化（必须在 refreshData 之前：同步解析路径下 refreshData 会立即
        // executeRefresh→rebuildIndexes→rebuildDocOrder，若回调未先注册则文档序表被跳过，
        // 曝光评估排序将退化为到达序（HashMap迭代序），顺序不确定）
        if (let Some(cb) <- markdownConfiguration.elementExposureCallback) {
            MarkdownLinkExposureRegistry.setExposureCallback(cb)
            MarkdownLinkExposureRegistry.setExposureThreshold(markdownConfiguration.exposureThreshold)
        }
        refreshData() // 首次加载
        loadPlaceholderPixelMap() // 占位图处理
        // 注册根 List 的唯一 id
        listRootId = MarkdownLinkExposureRegistry.generateListId()
        MarkdownLinkExposureRegistry.setListRootId(listRootId)
        // 分配尺寸回调 Registry 键（build 中 interopOnSizeChange 使用，aboutToDisappear 注销）
        sizeChangeId = MarkdownSizeChangeRegistry.allocateId()
    }

    protected override func aboutToDisappear(): Unit {
        isAlive.store(false)
        throttleTimer?.cancel()
        throttleTimer = None
        // 尺寸回调真实回调出 Registry（shim 残余的轻量闭包触发时 dispatch 未命中即静默丢弃）
        MarkdownSizeChangeRegistry.unregister(sizeChangeId)
        MarkdownRefreshRegistry.clear()
        MarkdownLinkExposureRegistry.clearData()
        MarkdownHighlightRegistry.clear()
        stickyHolder.clearListeners()
        if (let Some(ctrl) <- markdownConfiguration.scrollController) {
            ctrl.setListener(Option<(Float64) -> Unit>.None)
        }
        placeholderPixelMap?.Release()
        placeholderPixelMap = Option<PixelMap>.None
    }

    /**
     * 图片占位图预解码（对齐ArkUI loadPlaceholderImage/decodePlaceholder）：
     * resourceManager取字节 → createImageSource → createPixelMap()（无desiredSize原尺寸解码）。
     * 双端解码参数完全一致，位图逐字节一致，渲染时同一渲染引擎等比缩放，
     * 消除两端Image组件各自autoResize降采样核差异导致的占位图线条灰度差异。
     * 仅支持@r media资源（与两端setPlaceholder文档示例一致），解码失败保持None（等同未配置占位图）。
     */
    private func loadPlaceholderPixelMap(): Unit {
        if (let Some(res) <- markdownConfiguration.markdownTheme.imageTheme.imagePlaceholder) {
            // 防重解码：已成功解码则跳过（失败/未解码时每次refreshData重试——aboutToAppear时机
            // globalTheme上下文可能未就绪，refreshData由output推送触发，此时上下文必就绪）。
            // 注意：运行时热更换占位图资源需重新创建组件（@Prop无配置变更Watch钩子）
            if (placeholderPixelMap.isSome()) {
                return
            }
            placeholderFut?.cancel()
            // 线程外先取上下文引用，spawn内不读@Prop（对齐rawfileToPixelmap传参模式）
            let uiCtx = markdownConfiguration.markdownTheme.globalTheme.uiAbilityContext
            let stCtx = markdownConfiguration.markdownTheme.globalTheme.stageContext
            let localFut: Future<Unit> = spawn {
                var pixelMap: ?PixelMap = Option<PixelMap>.None
                var placeholderWidth: Float64 = 0.0
                var placeholderHeight: Float64 = 0.0
                var imageSource: ?ImageSource = Option<ImageSource>.None
                try (imageLoadLimiter = ImageLoadLimiter()) {
                    if (Thread.currentThread.hasPendingCancellation) {
                        return
                    }
                    var resourceManager: ?ResourceManager = None
                    if (let Some(ctx) <- uiCtx) {
                        resourceManager = ResourceManager.getResourceManager(getStageContext(ctx))
                    } else {
                        if (let Some(ctx) <- stCtx) {
                            resourceManager = ResourceManager.getResourceManager(ctx)
                        }
                    }
                    if (let Some(rm) <- resourceManager) {
                        if (Thread.currentThread.hasPendingCancellation) {
                            return
                        }
                        let bytes: Array<UInt8> = rm.getMediaContent(res, 0)
                        if (Thread.currentThread.hasPendingCancellation) {
                            return
                        }
                        imageSource = createImageSource(bytes)
                        if (Thread.currentThread.hasPendingCancellation) {
                            return
                        }
                        pixelMap = imageSource?.createPixelMap()
                        if (let Some(pm) <- pixelMap) {
                            let size: Size = pm.getImageInfo().size
                            placeholderWidth = Float64(size.width)
                            placeholderHeight = Float64(size.height)
                        }
                    }
                } catch (_: Exception) {
                    pixelMap?.Release()
                    pixelMap = Option<PixelMap>.None
                } finally {
                    imageSource?.Release()
                    imageSource = Option<ImageSource>.None
                }
                // 绑定为不可变值再进launch：仓颉lambda不允许捕获外层spawn的可变局部变量
                let finalPixelMap = pixelMap
                let finalPlaceholderWidth = placeholderWidth
                let finalPlaceholderHeight = placeholderHeight
                launch {
                    if (isAlive.load()) {
                        // 先写宽高再写占位图（对齐ArkUI decodePlaceholder）：消费方读到占位图时自然宽高已就绪
                        placeholderImageWidth = finalPlaceholderWidth
                        placeholderImageHeight = finalPlaceholderHeight
                        placeholderPixelMap = finalPixelMap
                    } else {
                        finalPixelMap?.Release() // 组件已销毁：释放避免泄漏
                    }
                }
            }
            placeholderFut = localFut
        }
    }

    /**
     * 是否启用元素曝光统计：仅当 elementExposureCallback 已设置时为 true
     */
    func isExposureEnabled(): Bool {
        return markdownConfiguration.elementExposureCallback.isSome()
    }

    func build() {
        if (!markdownConfiguration.markdownTheme.codeBlockTheme.codeBlockIsSeparate) {
            List(scroller: scroller, space: markdownConfiguration.markdownTheme.globalTheme.markdownBlockSpacing) {
                baseMarkdownList()
            }
            .margin(top: markdownConfiguration.markdownTheme.globalTheme.blockMarginTop, right: markdownConfiguration.markdownTheme.globalTheme.blockMarginRight, bottom: markdownConfiguration.markdownTheme.globalTheme.blockMarginBottom, left: markdownConfiguration.markdownTheme.globalTheme.blockMarginLeft)
            .backgroundColor(markdownConfiguration.markdownTheme.globalTheme.backgroundColor)
            .listDirection(Axis.Vertical)
            .alignListItem(ListItemAlign.Start)
            .scrollBar(BarState.Off)
            .enableScrollInteraction(markdownConfiguration.markdownTheme.globalTheme.openGestureSwipe)
            .nestedScroll(NestedScrollOptions(NestedScrollMode.SELF_FIRST, NestedScrollMode.SELF_FIRST))
            // 链接曝光：根 List 的唯一 id，子组件 evaluateExposure 用此 id 查询根 List 的窗口 rect
            .id(listRootId)
            .onScroll({
                offset: Float64, state: ScrollState =>
                    // 内层List滚动模式（未提供scrollController时）：用List内部scrollY驱动吸顶
                    if (markdownConfiguration.markdownTheme.tableTheme.tableStickyHeader && markdownConfiguration.scrollController.isNone()) {
                        stickyHolder.setY(scroller.currentOffset().yOffset)
                    }
            })
            .interopOnSizeChange(sizeChangeId, {
                oldWidth, oldHeight, newWidth, newHeight =>
                    if (componentWidth != newWidth) {
                        componentWidth = newWidth
                        tableBlockComponentWidth = newWidth
                    }
            })
        } else {
            List(scroller: scrollerCode, space: markdownConfiguration.markdownTheme.globalTheme.markdownBlockSpacing) {
                LazyForEach(
                    nodeViewDataSource,
                    itemGeneratorFunc: {
                        item: NodeView, idx: Int64 => if (idx == 0 && (item.nodeType == "FencedCodeBlock" || item.nodeType == "IndentedCodeBlock")) {
                            ListItem() {
                                MarkdownCodeComponent(
                                    markdownConfiguration: markdownConfiguration,
                                    codeText: item.nodeText,
                                    info: item.codeInfo,
                                    nodeHash: item.nodeHash
                                )
                            }
                        } else {
                            ListItem() {
                                Text("")
                            }
                        }
                    },
                    keyGeneratorFunc: {
                        // 纯代码模式分支仅渲染FencedCodeBlock/IndentedCodeBlock（见itemGeneratorFunc），
                        // 不含图片/Latex/Table节点，无需任何特判key
                        item: NodeView, idx: Int64 => "${idx}-${item.nodeHash}"
                    }
                )
            }
            .nestedScroll(NestedScrollOptions(NestedScrollMode.PARENT_FIRST, NestedScrollMode.PARENT_FIRST))
            .interopOnSizeChange(sizeChangeId, {
                oldWidth, oldHeight, newWidth, newHeight =>
                    if (componentWidth != newWidth) {
                        componentWidth = newWidth
                        tableBlockComponentWidth = newWidth
                    }
            })
        }
    }

    @Builder
    func baseMarkdownList() {
        LazyForEach(
            nodeViewDataSource,
            itemGeneratorFunc: {
                item: NodeView, idx: Int64 => if (item.nodeType == "Paragraph") {
                    // 段落
                    ListItem() {
                        MarkdownParagraphComponent(
                            paragraphMarkdownConfiguration: markdownConfiguration,
                            paragraphNodeView: item,
                            paragraphComponentWidth: componentWidth,
                            paragraphCustomParagraphLineBuilder: customParagraphLineBuilder,
                            paragraphTocListOnClick: tocListOnClick,
                            paragraphImageCallback: imageCallback,
                            paragraphFootnoteCallback: footnoteCallback,
                        )
                    }
                } else if (item.nodeType == "Heading" || item.nodeType == "IdHeading") {
                    // 标题/标题ID
                    ListItem() {
                        MarkdownHeadingComponent(
                            headingMarkdownConfiguration: markdownConfiguration,
                            headingNodeView: item,
                            headingComponentWidth: componentWidth,
                            headingCustomHeadingLineBuilder: customHeadingLineBuilder,
                            headingImageCallback: imageCallback,
                            headingFootnoteCallback: footnoteCallback,
                        )
                    }
                } else if (item.nodeType == "FencedCodeBlockListBlock") {
                    // 围栏代码块列表
                    ListItem() {
                        blockCodeBlockListComponent(
                            markdownConfiguration,
                            item
                        )
                    }
                } else if (item.nodeType == "FencedCodeBlock") {
                    // 围栏代码块
                    ListItem() {
                        MarkdownCodeFencedBlockComponent(
                            markdownConfiguration: markdownConfiguration,
                            codeText: item.nodeText,
                            info: item.codeInfo(),
                            nodeHash: item.nodeHash
                        )
                    }
                } else if (item.nodeType == "IndentedCodeBlock") {
                    // 缩进代码块
                    ListItem() {
                        MarkdownCodeIndentedBlockComponent(
                            markdownConfiguration: markdownConfiguration,
                            codeText: item.nodeText,
                            nodeHash: item.nodeHash
                        )
                    }
                } else if (item.nodeType == "BulletList") {
                    // 无序/任务列表
                    ListItem() {
                        MarkdownListComponent(
                            listMarkdownConfiguration: markdownConfiguration,
                            listNodeView: item,
                            listComponentWidth: componentWidth,
                            listTableBlockComponentWidth: tableBlockComponentWidth,
                            isOrdered: false,
                            listAdBuilder: adBuilder,
                            listVideoBuilder: videoBuilder,
                            listAudioBuilder: audioBuilder,
                            listCustomBlockBuilder: customBlockBuilder,
                            listCustomHeadingLineBuilder: customHeadingLineBuilder,
                            listCustomParagraphLineBuilder: customParagraphLineBuilder,
                            listCustomTableLineBuilder: customTableLineBuilder,
                            listFootnoteCallback: footnoteCallback,
                            listTocListOnClick: tocListOnClick,
                            listImageCallback: imageCallback,
                            listVideoCallback: videoCallback,
                            listDepth: 0,
                            blockImageCardComponent: blockImageCardComponent,
                            blockLinkCardComponent: blockLinkCardComponent
                        )
                    }
                } else if (item.nodeType == "OrderedList") {
                    // 有序列表
                    ListItem() {
                        MarkdownListComponent(
                            listMarkdownConfiguration: markdownConfiguration,
                            listNodeView: item,
                            listComponentWidth: componentWidth,
                            listTableBlockComponentWidth: tableBlockComponentWidth,
                            isOrdered: true,
                            listAdBuilder: adBuilder,
                            listVideoBuilder: videoBuilder,
                            listAudioBuilder: audioBuilder,
                            listCustomBlockBuilder: customBlockBuilder,
                            listCustomHeadingLineBuilder: customHeadingLineBuilder,
                            listCustomParagraphLineBuilder: customParagraphLineBuilder,
                            listCustomTableLineBuilder: customTableLineBuilder,
                            listFootnoteCallback: footnoteCallback,
                            listTocListOnClick: tocListOnClick,
                            listImageCallback: imageCallback,
                            listVideoCallback: videoCallback,
                            listDepth: 0,
                            blockImageCardComponent: blockImageCardComponent,
                            blockLinkCardComponent: blockLinkCardComponent
                        )
                    }
                } else if (item.nodeType == "BlockQuote") {
                    // 块引用
                    ListItem() {
                        MarkdownQuoteComponent(
                            quoteMarkdownConfiguration: markdownConfiguration,
                            quoteNodeView: item,
                            quoteComponentWidth: componentWidth,
                            quoteTableBlockComponentWidth: tableBlockComponentWidth,
                            quoteAdBuilder: adBuilder,
                            quoteVideoBuilder: videoBuilder,
                            quoteAudioBuilder: audioBuilder,
                            quoteCustomBlockBuilder: customBlockBuilder,
                            quoteCustomHeadingLineBuilder: customHeadingLineBuilder,
                            quoteCustomParagraphLineBuilder: customParagraphLineBuilder,
                            quoteCustomTableLineBuilder: customTableLineBuilder,
                            quoteFootnoteCallback: footnoteCallback,
                            quoteTocListOnClick: tocListOnClick,
                            quoteImageCallback: imageCallback,
                            quoteVideoCallback: videoCallback,
                            quoteDepth: 0,
                            blockImageCardComponent: blockImageCardComponent,
                            blockLinkCardComponent: blockLinkCardComponent
                        )
                    }
                } else if (item.nodeType == "LatexMathBlock") {
                    // 数学公式块
                    ListItem() {
                        if (item.isLatexMathBlockClose) {
                             MarkdownLatexMathBlockComponent(
                                 markdownTheme: markdownConfiguration.markdownTheme,
                                 latexMathBlockStr: item.nodeText,
                                 latexImageCallback: markdownConfiguration.latexImageCallback,
                                 latexStrCallback: markdownConfiguration.latexStrCallback,
                             )
                         } else if (markdownConfiguration.markdownTheme.latexMathTheme.latexMathDefaultText) {
                             Text(item.nodeText)
                                .fontFamily(markdownConfiguration.markdownTheme.latexMathTheme.latexMathDefaultTextFontFamily)
                                .fontSize(markdownConfiguration.markdownTheme.latexMathTheme.latexMathDefaultTextFontSize)
                                .fontWeight(markdownConfiguration.markdownTheme.latexMathTheme.latexMathDefaultTextFontWeight)
                                .fontStyle(markdownConfiguration.markdownTheme.latexMathTheme.latexMathDefaultTextFontStyle)
                                .fontColor(markdownConfiguration.markdownTheme.latexMathTheme.latexMathDefaultTextFontColor)
                                .padding(
                                    top: markdownConfiguration.markdownTheme.latexMathTheme.latexMathPaddingTop,
                                    right: markdownConfiguration.markdownTheme.latexMathTheme.latexMathPaddingRight,
                                    bottom: markdownConfiguration.markdownTheme.latexMathTheme.latexMathPaddingBottom,
                                    left: markdownConfiguration.markdownTheme.latexMathTheme.latexMathPaddingLeft
                                )
                                .margin(
                                    top: markdownConfiguration.markdownTheme.latexMathTheme.latexMathMarginTop,
                                    right: markdownConfiguration.markdownTheme.latexMathTheme.latexMathMarginRight,
                                    bottom: markdownConfiguration.markdownTheme.latexMathTheme.latexMathMarginBottom,
                                    left: markdownConfiguration.markdownTheme.latexMathTheme.latexMathMarginLeft
                                )
                         }
                    }
                } else if (item.nodeType == "TableBlock") {
                    // 表格
                    ListItem() {
                        MarkdownTableBlockComponent(
                            tableBlockMarkdownConfiguration: markdownConfiguration,
                            tableBlockNodeView: item,
                            tableBlockComponentWidth: tableBlockComponentWidth,
                            tableBlockCustomTableLineBuilder: customTableLineBuilder,
                            tableBlockImageCallback: imageCallback,
                            tableBlockFootnoteCallback: footnoteCallback,
                            tableBlockListItemIndex: Int32(idx),
                            blockImageCardComponent: blockImageCardComponent,
                            blockLinkCardComponent: blockLinkCardComponent
                        )
                    }
                } else if (item.nodeType == "ThematicBreak") {
                    // 分割线
                    ListItem() {
                        MarkdownThematicBreakComponent(
                            markdownTheme: markdownConfiguration.markdownTheme
                        )
                    }
                } else if (item.nodeType == "FootnoteBlock") {
                    // 脚注
                    ListItem() {
                        MarkdownFootnoteComponent(
                            footnoteMarkdownConfiguration: markdownConfiguration,
                            footnoteNodeView: item,
                            footnoteComponentWidth: componentWidth,
                            footnoteCustomParagraphLineBuilder: customParagraphLineBuilder,
                            footnoteTocListOnClick: tocListOnClick,
                            footnoteImageCallback: imageCallback,
                            footnoteFootnoteCallback: footnoteCallback,
                        )
                    }
                } else if (item.nodeType == "DescList") {
                    // 定义列表
                    ListItem() {
                        MarkdownDescListComponent(
                            descListMarkdownConfiguration: markdownConfiguration,
                            descListNodeView: item,
                            descListComponentWidth: componentWidth,
                            descListCustomParagraphLineBuilder: customParagraphLineBuilder,
                            descListTocListOnClick: tocListOnClick,
                            descListImageCallback: imageCallback,
                            descListFootnoteCallback: footnoteCallback,
                        )
                    }
                } else if (item.nodeType == "SlideBlock") {
                    // 图片幻灯片
                    ListItem() {
                        MarkdownBannerComponent(
                            markdownTheme:markdownConfiguration.markdownTheme,
                            nodeView:item,
                            imageCallback:imageCallback
                        )
                    }
                } else if (item.nodeType == "BlockVideo") {
                    // 视频
                    ListItem() {
                        videoBuilder(
                            item,
                            markdownConfiguration.markdownTheme,
                            videoCallback,
                            markdownConfiguration.videoImageCallback,
                            markdownConfiguration.videoReleaseCallback,
                            markdownConfiguration.videoDownloadCallback
                        )
                    }
                } else if (item.nodeType == "BlockAudio") {
                    // 音频
                    ListItem() {
                        audioBuilder(
                            item,
                            markdownConfiguration.markdownTheme,
                            markdownConfiguration.audioCallback
                        )
                    }
                } else if (item.nodeType == "CustomCardImage") {
                    // 自定义卡片图片
                    ListItem() {
                        blockImageCardComponent(
                            getStrFromOptStr(item.imageAltText),
                            getStrFromOptStr(item.imageUrl),
                            getStrFromOptStr(item.imageTitle)
                        )
                    }
                } else if (item.nodeType == "CustomCardLink") {
                    // 自定义卡片链接
                    ListItem() {
                        blockLinkCardComponent(
                            item.nodeText,
                            getStrFromOptStr(item.linkUrl),
                            getStrFromOptStr(item.linkTitle)
                        )
                    }
                } else if (item.nodeType == "BlockAD") {
                    // 广告
                    ListItem() {
                        adBuilder(
                            item
                        )
                    }
                } else if (item.nodeType == "CardNode") {
                    // 卡片
                    ListItem() {
                        MarkdownCardComponent(
                            markdownConfiguration: markdownConfiguration,
                            nodeView: item,
                            cardName: item.cardName(),
                            cardData: item.cardData()
                        )
                    }
                } else {
                    // 其他
                    ListItem() {
                        customBlockBuilder(
                            item,
                            idx
                        )
                    }
                }
            },
            keyGeneratorFunc: {
                item: NodeView, idx: Int64 =>
                    // 同主分支：块级图片item走buildBlockImageItemKey
                    if (isBlockImageItem(item)) {
                        return buildBlockImageItemKey(item, idx, componentWidth)
                    }
                    if (item.nodeType == "LatexMathBlock") {
                        return "${idx}-${item.nodeHash}-${item.contentHash}"
                    }
                    if (item.nodeType == "TableBlock") {
                        return "${idx}-${item.nodeHash}-${markdownConfiguration.markdownTheme.tableTheme.tableStickyHeader}"
                    }
                    return "${idx}-${item.nodeHash}"
            }
        )
    }

    /**
     * 判断是否块级图片item：段落仅含单个图片类型子节点时按块级图片渲染，宽高依赖控件宽度
     */
    func isBlockImageItem(item: NodeView): Bool {
        if (item.nodeType == "Paragraph" && item.children.size == 1) {
            let childType = item.children[0].nodeType
            return childType == "Image" || childType == "StyleImage" || childType == "ImageHtmlNode"
        }
        return false
    }

    /**
     * 构造块级图片item的LazyForEach key（对齐ArkUI buildInlineItemKey的编码纪律）。
     *
     * 与行内key同构：nodeHash标识节点、contentHash标识内容版本、imageWidth/imageHeight
     * 编码style解析的显示尺寸、componentWidth使控件宽度变化（首次布局收敛/旋转/分屏）时
     * key变化触发item重建，图片显示尺寸按新宽度重算。仓颉UI缺陷下@Prop推送后build不重渲染，
     * key变化是块级图片跟随宽度变化的唯一重建通道，故此key仅用于块级图片item，
     * 纯文本等其余item保持 `${idx}-${nodeHash}` 稳定key不重建。
     *
     * @param item 块级图片item（isBlockImageItem为true）
     * @param idx LazyForEach索引
     * @param width 当前控件宽度
     * @return key字符串
     */
    func buildBlockImageItemKey(item: NodeView, idx: Int64, width: Float64): String {
        let img = item.children[0]
        // Length未实现ToString，不能直接插值，按单位类型展开为数值串（对齐ArkUI -i段语义）
        return "${idx}-${item.nodeHash}-${item.contentHash}" +
            "-i${blockImageKeyLengthStr(img.imageWidth)}x${blockImageKeyLengthStr(img.imageHeight)}" +
            "-${width}"
    }

    /**
     * 刷新数据
     * enableParseThrottle为true时，通过leading-edge节流控制解析频率
     * enableParseThrottle为false时，直接触发解析，由调用方自行控制节流
     */
    func refreshData(): Unit {
        loadPlaceholderPixelMap() // 占位图补解码（aboutToAppear时机globalTheme上下文可能未就绪，output推送后重试）
        if (!markdownConfiguration.markdownTheme.globalTheme.enableParseThrottle) {
            executeRefresh()
            return
        }
        if (isThrottled.load()) {
            hasPendingRefresh.store(true)
            return
        }
        isThrottled.store(true)
        hasPendingRefresh.store(false)
        executeRefresh()
        let throttleMs = markdownConfiguration.markdownTheme.globalTheme.parseThrottleMs
        if (throttleMs > 0) {
            throttleTimer = Timer.once(throttleMs * Duration.millisecond) {
                =>
                    throttleTimer = None
                    if (!isAlive.load()) {
                        return
                    }
                    isThrottled.store(false)
                    if (hasPendingRefresh.load()) {
                        launch { refreshData() }
                    }
            }
        } else {
            isThrottled.store(false)
        }
    }

    /**
     * 执行实际解析与数据更新
     * 通过smartUpdateDataArray驱动UI更新，无需页面缓存。
     * 根keyGenerator为"${idx}-${nodeHash}"（无contentHash），
     * contentHash变化时通过MarkdownRefreshRegistry就地刷新组件。
     * @Watch在LazyForEach的updateWithValueParams中不触发，
     * 因此依赖key变化触发组件重建（aboutToAppear→refreshXxxData）。
     * 异步解析期间若output再次变化（流式输出），解析完成后通过
     * oldOutput != output检查重新触发refreshData，确保不丢更新。
     */
    func executeRefresh(): Unit {
        if (markdownConfiguration.markdownTheme.globalTheme.isMarkdownParserSync) {
            // 同步解析
            let nodeview = mdparse()
            if (let Some(v) <- nodeview) {
                let refreshNodeViewChildren = v.children // 子节点数据
                if (refreshNodeViewChildren.size == 0) {
                    nodeViewDataSource.clear()
                    rebuildIndexes(ArrayList<NodeView>())
                    return
                }
                // 数据写回：smartUpdateDataArray 深度树比对 + rebuildIndexes 索引重建
                nodeViewDataSource.smartUpdateDataArray(refreshNodeViewChildren)
                rebuildIndexes(refreshNodeViewChildren)
            }
            return
        }
        // 异步解析
        if (isRefreshData.load()) {
            spawn {
                // 异步解析，加锁
                synchronized(parseReentrantMutex) {
                    isRefreshData.store(false)
                    let nodeview = mdparse()
                    if (let Some(v) <- nodeview) {
                        let refreshNodeViewChildren = v.children // 子节点数据
                        let syncCounter: SyncCounter = SyncCounter(1)
                        launch {
                            // 防死锁：写回异常必须保证dec()执行，否则waitUntilZero永久阻塞且parseReentrantMutex被永久占用
                            try {
                                if (!isAlive.load()) {
                                    // 组件已销毁（如大数据解析期间用户返回）：跳过写回。
                                    // smartUpdateDataArray含O(文档)级深度树比对，rebuildIndexes含索引重建+高亮集合重赋+文档序表重建，
                                    // 这些是秒级主线程重活，销毁后继续执行会冻结返回后的新页面。
                                    // 但必须执行dec()，否则worker的waitUntilZero永久阻塞。
                                    return
                                }
                                if (refreshNodeViewChildren.size == 0) {
                                    nodeViewDataSource.clear()
                                    rebuildIndexes(ArrayList<NodeView>())
                                } else {
                                    nodeViewDataSource.smartUpdateDataArray(refreshNodeViewChildren)
                                    rebuildIndexes(refreshNodeViewChildren)
                                }
                            } catch (e: Exception) {
                                // 异常兜底日志用Hilog.error（error级别真机常显，可见性与原println一致）
                                Hilog.error(1, "MD-MarkdownComponent", "executeRefresh launch write-back failed: ${e.message}")
                            } finally {
                                syncCounter.dec()
                            }
                        }
                        syncCounter.waitUntilZero()
                    }
                    isRefreshData.store(true)
                    // 流式输出保护：解析期间output若变化，重新触发解析
                    if (oldOutput != output) {
                        launch {
                            // 组件已销毁时不再触发新一轮解析（防止销毁后的launch重复进入解析流程）
                            if (isAlive.load()) {
                                refreshData()
                            }
                        }
                    }
                }
            }
        }
    }

    /**
     * markdown解析
     *
     * @return NodeView
     */
    func mdparse(): ?NodeView {
        try {
            let doc = if (incrementalAnalysis && !isInputEnded) {
                // 增量解析（仅流式输入过程中）：逐段增量解析保证性能
                incBase().parseIncremental(output)
            } else {
                // 全量解析：非增量模式，或流式输入已结束——收尾必须与全量口径一致，
                // 消除增量解析中间态（TOC/脚注/引用链接/未闭合块等）与全量结果的差异
                markdownPlugin.toMarkdown(output)
            }
            oldOutput = output
            if (let Some(v) <- markdownConfiguration.nodeString) {
                // 单独代码块开关通过闭包动态读取，保证配置切换后复制结果与页面显示一致
                v(NodeViewStringBuilder(doc, { => markdownConfiguration.markdownTheme.codeBlockTheme.codeBlockIsSeparate }))
            }
            imageAndVideoList.clear()
            imageAndVideoList.add(all: getProp<HashSet<String>>(doc, "links", HashSet<String>()).toArray())
            let nodeView: NodeView = NodeView()
            nodeToNodeView(doc, nodeView, nodeView, markdownConfiguration, markdownConfiguration.markdownTheme.linkTheme.linkIsIcon)
            return nodeView
        } catch (e: Exception) {
            return Option<NodeView>.None
        }
    }

    /**
     * 重建TOC标题索引和脚注索引
     * 清空后从最新children重建，确保索引与数据源一致。
     *
     * @param children 子节点数据
     */
    func rebuildIndexes(children: ArrayList<NodeView>): Unit {
        indexTocHashMap.clear()
        indexFootnoteHashMap.clear()
        let highlightParagraphItems = ArrayList<String>()
        let size: Int64 = children.size
        for (i in 0..size) {
            if (children[i].nodeType == "Heading" || children[i].nodeType == "IdHeading") {
                indexTocHashMap.add(i, i)
                highlightParagraphItems.add("${children[i].nodeHash}")
            } else if (children[i].nodeType == "FootnoteBlock") {
                indexFootnoteHashMap.add(children[i].footnoteID.getOrThrow(), i)
            } else if (children[i].nodeType == "Paragraph" || children[i].nodeType == "TableBlock" || children[i].nodeType == "BlockQuote" || children[i].nodeType == "OrderedList" || children[i].nodeType == "BulletList") {
                highlightParagraphItems.add("${children[i].nodeHash}")
            }
        }
        markdownConfiguration.markdownHighlightParagraph.setAllParagraphItems(highlightParagraphItems)
        // 链接曝光：按DFS重建文档序表（曝光未启用时内部跳过）；
        // 曝光评估由Registry全局统一防抖并按此文档序串行执行，跨组件上报顺序=文档阅读序
        MarkdownLinkExposureRegistry.rebuildDocOrder(children)
        lastViewIndex = nodeViewDataSource.totalCount() - 1
    }

    /**
     * 数据是否输入结束
     */
    func inputEndedData(): Unit {
        // 流式输入结束：触发一次收尾刷新（与@Watch[refreshData]同入口，内部有节流/解析锁防重）。
        // mdparse此时按全量口径重新解析，收敛增量中间态；若output与isInputEnded同帧变化，
        // output的@Watch已触发刷新，此处重复触发由节流/锁与流式保护兜底去重。
        if (isInputEnded) {
            refreshData()
        }
    }

    /**
     * markdown是否增量解析
     */
    func analysisData(): Unit {

    }

    /**
     * TOC列表点击事件回调
     */
    func tocListOnClick(index: Int64): Unit {
        if (let Some(v) <- indexTocHashMap.get(index)) {
            if (let Some(w) <- markdownConfiguration.tocIndexCallback) {
                w(v)
            }
        }
    }

    /**
     * 脚注点击回调
     */
    func footnoteCallback(noteid: String): Unit {
        if (let Some(v) <- indexFootnoteHashMap.get(noteid)) {
            if (let Some(w) <- markdownConfiguration.footnoteCallback) {
                w(v)
            }
        }
    }

    /**
     * 图片点击回调
     */
    func imageCallback(url: String): Unit {
        if (let Some(v) <- markdownConfiguration.imageCallback) {
            v(url, imageAndVideoList)
        }
    }

    /**
     * 视频点击回调
     */
    func videoCallback(url: String): Unit {
        if (let Some(v) <- markdownConfiguration.videoCallback) {
            v(url, imageAndVideoList)
        }
    }
}
