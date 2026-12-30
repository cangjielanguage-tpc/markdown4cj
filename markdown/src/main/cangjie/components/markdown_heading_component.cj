package markdown.components

import ohos.state_macro_manage.*

/**
 * 标题控件
 */
@Component
class MarkdownHeadingComponent {
    @Prop
    var headingMarkdownConfiguration: MarkdownConfiguration // markdown配置
    // 标题控件自身节点（数据更新走ForEach key重建/注册表就地刷新直接赋值，不依赖@Prop重同步；
    // 去掉@Prop避免整棵子树深拷贝，拖慢大文档加载）
    var headingNodeView: NodeView
    @Prop
    @Watch[refreshHeadingSpanWidth]
    var headingComponentWidth: Float64 // 控件宽度 - 单位vp
    @BuilderParam
    var headingCustomHeadingLineBuilder: (NodeView, Int64) -> Unit // 自定义行内标题控件
    var headingImageCallback: (String) -> Unit // 图片点击事件
    var headingFootnoteCallback: (String) -> Unit // 脚注点击事件
    @Consume
    var placeholderPixelMap: ?PixelMap // 占位图预解码缓存（@Consume自MarkdownComponent）
    @Consume
    var placeholderImageWidth: Float64 // 占位图自然宽（@Consume自MarkdownComponent）- 单位px
    @Consume
    var placeholderImageHeight: Float64 // 占位图自然高（@Consume自MarkdownComponent）- 单位px
    @State
    var isRefresh: Bool = false // 标题子节点是否不为0
    @State
    var isOneLink: Bool = false // 是否只有一条链接数据
    @State
    var headingNodeViewList: ObservedArrayList<NodeView> = ObservedArrayList<NodeView>() // 列表数据
    @State
    var headingHighlightColor: Color = COLOR_TRANSPARENT // 标题高亮颜色
    @State
    var hasHeadingHighlight: Bool = false // 标题是否处于高亮状态
    @State
    var headingTextContent: String = "" // 标题纯文本内容（用于长按回调与划选复制）
    @State
    var headingSelectionStart: Int32 = -1 // 标题文本划选起始位置，-1表示未划选
    @State
    var headingSelectionEnd: Int32 = -1 // 标题文本划选结束位置，-1表示未划选
    @State
    var headingLongPressBackgroundColor: Color = COLOR_TRANSPARENT // 当前长按背景色
    @State
    var headingSelectedBackgroundColor: Color = COLOR_FF4A90E2 // 当前选中文本背景色
    @State
    var headingIsLongPressed: Bool = false // 当前是否处于长按状态
    @State
    var needHideMenu: Bool = false // 是否需要隐藏菜单，同时关闭划选文字效果
    var headingSelectionMenuTimer: ?Timer = None // 选区菜单自动隐藏定时器
    // 选择菜单 Registry 中转键（TEXT/MIXED 各一个；aboutToAppear 分配、aboutToDisappear 注销，
    // 防 shim 累积捕获组件的菜单闭包；与段落同款，标题无独立图片span绑定，对齐ArkTS侧仅TEXT/MIXED）
    var menuTextId: Int64 = 0
    var menuMixedId: Int64 = 0
    @State
    var spanRenderSerial: Int64 = 0 // Span异步资源刷新触发器（触发build重跑后ForEach按节点spanRenderVersion逐项diff，仅数据变化的item重建）
    // 链接曝光：URL列表缓存 + 当前可见状态（与MarkdownParagraphComponent同款）
    // onVisibleAreaChange 缓存 ratio + scheduleExposure，evaluateExposure 用 ratio 判定可见性
    var headingExposureUrls: ArrayList<String> = ArrayList<String>()
    var headingExposureVisible: Bool = false
    var headingId: String = "" // 标题Text的唯一id
    var viewportReady: Bool = false // onAreaChange是否触发过
    var isAlive: Bool = true // 组件是否存活
    var lastVisibleRatio: Float64 = 0.0 // onVisibleAreaChange 最近一次回调的可见比例（0=完全不可见，1=完全可见，已考虑所有祖先裁剪）
    // Registry owner身份（aboutToAppear时分配）：标题节点在同类型同位置场景下
    // 会随父结构切换跨组件重建且nodeHash不变，注册/注销携带同一owner身份，
    // 使旧组件销毁时的注销不会误删新组件已覆盖注册的回调（与Paragraph组件同款防御）
    var registryOwnerId: Int64 = 0

    protected override func aboutToAppear(): Unit {
        registryOwnerId = MarkdownRefreshRegistry.allocateOwner()
        menuTextId = MarkdownMenuCallbackRegistry.allocateId()
        menuMixedId = MarkdownMenuCallbackRegistry.allocateId()
        MarkdownRefreshRegistry.register(headingNodeView.nodeHash, registryOwnerId, refreshHeadingData)
        refreshHeadingData(headingNodeView)
        // 标题Text的唯一id
        headingId = "md-exp-${headingNodeView.nodeHash}"
        // 链接曝光：仅提取URL列表缓存
        if (isExposureEnabled()) {
            headingExposureUrls = MarkdownLinkExposureRegistry.extractHttpLinks(headingNodeView)
        }
        // 段落高亮注册（带owner：见registryOwnerId注释，防同hash跨重建竞争误删）
        MarkdownHighlightRegistry.register(headingNodeView.nodeHash, registryOwnerId, { color: ?Color =>
            if (let Some(c) <- color) {
                headingHighlightColor = c
                hasHeadingHighlight = true
            } else {
                hasHeadingHighlight = false
            }
        })
    }

    protected override func aboutToDisappear(): Unit {
        isAlive = false
        // 菜单真实回调出 Registry（shim 残余的轻量闭包触发时 dispatch 未命中即静默丢弃）
        MarkdownMenuCallbackRegistry.unregister(menuTextId)
        MarkdownMenuCallbackRegistry.unregister(menuMixedId)
        // 释放span异步资源（链接图标/行内图片/行内公式的PixelMap）
        releaseSpanListPixelMaps(headingNodeViewList)
        MarkdownRefreshRegistry.unregister(headingNodeView.nodeHash, registryOwnerId)
        if (headingExposureVisible) {
            MarkdownLinkExposureRegistry.unregister(headingNodeView.nodeHash)
            headingExposureVisible = false
        }
        MarkdownHighlightRegistry.unregister(headingNodeView.nodeHash, registryOwnerId)
        // 组件销毁时清理选区菜单隐藏定时器
        if (headingSelectionMenuTimer.isSome()) {
            headingSelectionMenuTimer.getOrThrow().cancel()
            headingSelectionMenuTimer = None
        }
    }

    /**
     * span异步资源写回后的刷新（重新赋值数据源触发ForEach全量diff，spanRenderVersion仅变化的item重建）
     */
    func onSpanAsyncUpdated(): Unit {
        spanRenderSerial += 1
        let oldList = headingNodeViewList
        let newList = ObservedArrayList<NodeView>()
        for (i in 0..oldList.size) {
            newList.append(oldList[i])
        }
        headingNodeViewList = newList
    }

    /**
     * 控件宽度同步回调（@Prop框架级父子单向同步触发）。
     * item创建早于根组件onSizeChange时，宽度初值为屏幕宽默认值；宽度同步后以新值
     * 重跑span异步资源解析——base侧refreshSpanImage按宽度差异守卫重算尺寸
     * （用节点缓存原始尺寸，不重复下载），并自增spanRenderVersion触发item重建显示
     */
    func refreshHeadingSpanWidth(): Unit {
        if (headingComponentWidth <= 0.0 || headingNodeViewList.size == 0) {
            return
        }
        // 性能：宽度只影响图片/公式尺寸，纯文本标题跳过重算与数据源刷新（避免无谓的ForEach diff）
        var hasWidthDependentSpan = false
        for (i in 0..headingNodeViewList.size) {
            let nodeType = headingNodeViewList[i].nodeType
            if (nodeType == "Image" || nodeType == "StyleImage" || nodeType == "ImageHtmlNode" || nodeType == "LatexMathNode") {
                hasWidthDependentSpan = true
                break
            }
        }
        if (!hasWidthDependentSpan) {
            return
        }
        refreshSpanAsyncResources(
            headingNodeViewList,
            headingMarkdownConfiguration,
            headingComponentWidth,
            isOneLink,
            headingImageCallback,
            Option<(Float64) -> Unit>.None,
            Option<Float64>.None,
            Option<(Float64) -> Unit>.None,
            onSpanAsyncUpdated,
            { => this.isAlive }
        )
        onSpanAsyncUpdated()
    }

    /**
     * 是否启用元素曝光统计：查 registry（不依赖 @Prop 的 MarkdownConfiguration.elementExposureCallback）
     */
    func isExposureEnabled(): Bool {
        return MarkdownLinkExposureRegistry.isExposureEnabled()
    }

    /**
     * 触发曝光评估（全局统一防抖由 Registry 调度：同一nodeHash合并触发，到期按文档序串行执行）
     */
    func scheduleExposure(): Unit {
        if (!isAlive) {
            return
        }
        if (!isExposureEnabled()) {
            return
        }
        if (headingExposureUrls.size == 0) {
            return
        }
        MarkdownLinkExposureRegistry.scheduleEvaluate(headingNodeView.nodeHash, { =>
            if (isAlive && viewportReady) {
                evaluateExposure()
            }
        })
    }

    /**
     * 曝光评估：直接使用 onVisibleAreaChange 缓存的 lastVisibleRatio 判定可见性
     * ratio 已考虑所有祖先裁剪（Scroll/List/屏幕），无需手动用 componentUtils 求交
     * 阈值语义对齐 ArkUI：threshold<=0 或 NaN → 标题露出任意像素（ratio>0）即报；
     * >0 → 可见比例达到阈值才报（仓颉侧为段落级判定，见 MarkdownLinkExposureRegistry 注释）
     */
    func evaluateExposure(): Unit {
        let ratio = lastVisibleRatio
        let threshold = MarkdownLinkExposureRegistry.getExposureThreshold()
        // NaN 不可落入 >= 分支（恒 false 会使曝光彻底失效），需与 threshold<=0 一起显式拦截
        let isVisible = if (threshold <= 0.0 || threshold.isNaN()) {
            ratio > 0.0
        } else {
            ratio > 0.0 && ratio >= threshold
        }
        if (isVisible && !headingExposureVisible) {
            headingExposureVisible = true
            MarkdownLinkExposureRegistry.register(headingNodeView.nodeHash, headingExposureUrls)
        } else if (!isVisible && headingExposureVisible) {
            headingExposureVisible = false
            MarkdownLinkExposureRegistry.unregister(headingNodeView.nodeHash)
        }
    }

    /**
     * 获取标题背景色：长按选中时用长按色，高亮时用高亮色，否则用默认背景色
     * （与段落 getParagraphBackground 同优先级合成）
     */
    func getHeadingBackground(): Color {
        if (headingIsLongPressed) {
            return headingLongPressBackgroundColor
        }
        if (hasHeadingHighlight) {
            return headingHighlightColor
        }
        return headingBackgroundColor(headingNodeView.headingLevel, headingMarkdownConfiguration.markdownTheme, headingNodeView)
    }

    /**
     * 获取长按但未触发选中弹窗时的标题背景色
     * 使用 MarkdownHighlightParagraph 中的配置（经Registry静态中转，@Prop拷贝后实例脱钩），
     * 未配置时使用默认浅灰色；顺带同步选中背景色（与段落 getLongPressBeforeSelectedBackgroundColor 同构）
     *
     * @return 标题的背景色
     */
    func getLongPressBeforeSelectedBackgroundColor(): Color {
        if (MarkdownHighlightRegistry.selectedBackgroundColor.isSome()) { // 设置选中的背景色
            headingSelectedBackgroundColor = MarkdownHighlightRegistry.selectedBackgroundColor.getOrThrow()
        } else {
            headingSelectedBackgroundColor = COLOR_FF4A90E2 // 默认选中背景色
        }
        if (MarkdownHighlightRegistry.beforeSelectedBackgroundColor.isSome()) {
            return MarkdownHighlightRegistry.beforeSelectedBackgroundColor.getOrThrow()
        }
        return COLOR_FFE0E0E0
    }

    /**
     * 获取长按前标题默认背景色
     * 使用 MarkdownHighlightParagraph 中的配置（经Registry静态中转），未配置时使用当前背景色
     *
     * @return 长按前标题默认背景色
     */
    func getLongPressBeforeBackgroundColor(): Color {
        if (MarkdownHighlightRegistry.beforeSelectedBackgroundColor.isSome()) {
            return MarkdownHighlightRegistry.beforeSelectedBackgroundColor.getOrThrow()
        }
        return getHeadingBackground()
    }

    /**
     * 处理长按标题开始
     * 按下时设置为长按背景色
     */
    func handleHeadingLongPressStart(): Unit {
        headingLongPressBackgroundColor = getLongPressBeforeSelectedBackgroundColor()
        headingIsLongPressed = true
    }

    /**
     * 处理长按标题结束
     * 先标记为非长按状态，再获取默认背景色，避免获取到长按背景色
     */
    func handleHeadingLongPressEnd(): Unit {
        headingIsLongPressed = false
        headingLongPressBackgroundColor = getLongPressBeforeBackgroundColor()
    }

    /**
     * 处理长按标题取消
     * 先标记为非长按状态，再获取默认背景色，避免获取到长按背景色
     */
    func handleHeadingLongPressCancel(): Unit {
        headingIsLongPressed = false
        headingLongPressBackgroundColor = getLongPressBeforeBackgroundColor()
    }

    /**
     * 触发标题长按回调
     * 优先回调外部自定义长按，未设置时无操作
     */
    func triggerHeadingLongPressCallback(): Unit {
        if (let Some(cb) <- headingMarkdownConfiguration.customLongPressCallback) {
            cb(headingTextContent)
        }
    }

    /**
     * 将选中的文本写入系统剪贴板并显示提示（与段落同构）
     *
     * @param selectedText 选中的文本
     */
    func copySelectedTextToClipboard(selectedText: String): Unit {
        if (selectedText.isEmpty()) {
            return
        }
        let pasteboardData = createData(MIMETYPE_TEXT_PLAIN, selectedText)
        getSystemPasteboard().setData(pasteboardData)
        PromptAction.showToast(message: "复制成功", duration: 2000)
        if (let Some(cb) <- headingMarkdownConfiguration.textCopyCallback) {
            cb(selectedText)
        }
    }

    /**
     * 获取选中的文本内容
     *
     * @return 选中的文本内容
     */
    func getSelectedTextContent(): String {
        if (headingSelectionStart < 0 || headingSelectionEnd < 0 || headingSelectionStart >= headingSelectionEnd) {
            return ""
        }
        let start = Int64(headingSelectionStart)
        let end = Int64(headingSelectionEnd)
        let contentLength = headingTextContent.size
        if (start >= contentLength) {
            return ""
        }
        let safeEnd = if (end > contentLength) { contentLength } else { end }
        let tmpText = headingTextContent.toRuneArray()
        return String(tmpText[start..safeEnd])
    }

    /**
     * 显示自定义选区菜单（复制按钮）
     * 由于仓颉 bindSelectionMenu 要求 Builder 无参，通过成员状态传递选中信息
     */
    @Builder
    func customSelectionMenu(): Unit {
        Row() {
            Text("复制")
                .fontSize(12.0)
                .fontColor(COLOR_FF1E1E1E)
                .onClick({ event: ClickEvent =>
                    copySelectedTextToClipboard(getSelectedTextContent())
                    headingSelectionStart = -1
                    headingSelectionEnd = -1
                })
        }
        .padding(10.0)
        .backgroundColor(COLOR_WHITE)
        .border(width: 1.0, color: COLOR_GRAY, radius: 5.0)
    }

    // 启动弹窗关闭判断延时（与段落同构：选区菜单3秒后自动隐藏）
    func startDelay(): Unit {
        if (headingSelectionMenuTimer.isSome()) {
            headingSelectionMenuTimer.getOrThrow().cancel()
        }
        headingSelectionMenuTimer = Timer.once(300 * Duration.millisecond, { =>
            if (needHideMenu) {
                launch {
                    headingSelectionStart = -1
                    headingSelectionEnd = -1
                    headingSelectionMenuTimer = None
                }
            }
        })
    }


    func build() {
        Row() {
            Column() {
                  if (!headingMarkdownConfiguration.markdownTheme.imageTheme.isImageMixedLayout && headingNodeViewList.size == 1 && (headingNodeViewList[0].nodeType == "Image" || headingNodeViewList[0].nodeType == "StyleImage" || headingNodeViewList[0].nodeType == "ImageHtmlNode")) {
                    if (headingMarkdownConfiguration.imageReplaceCallback.isNone()) {
                        if (isRawFileImageUrl(headingNodeViewList[0].imageUrl.getOrThrow())) {
                            MarkdownImageRawFileComponent(
                                rawFileMarkdownTheme: headingMarkdownConfiguration.markdownTheme,
                                rawFileDestination: headingNodeViewList[0].imageUrl.getOrThrow(),
                                rawFileComponentWidth: headingComponentWidth,
                                rawFileImageDownloadCallback: headingMarkdownConfiguration.imageDownloadCallback,
                                rawFileImageCallback: headingImageCallback,
                                rawFileLinkCallback: headingMarkdownConfiguration.linkCallback,
                                rawFileLink: headingNodeViewList[0].isLink,
                                rawFileLinkUrl: headingNodeViewList[0].linkUrl,
                                rawFileImageWidth: headingNodeViewList[0].imageWidth,
                                rawFileImageHeight: headingNodeViewList[0].imageHeight,
                                rawFileImageRadius: headingNodeViewList[0].imageRadius,
                                rawFileImageAlign: headingNodeViewList[0].imageAlign,
                                rawFileImageNode: headingNodeViewList[0]
                            )
                        } else {
                            MarkdownImageUrlComponent(
                                urlMarkdownTheme: headingMarkdownConfiguration.markdownTheme,
                                urlDestination: headingNodeViewList[0].imageUrl.getOrThrow(),
                                urlComponentWidth: headingComponentWidth,
                                urlImageDownloadCallback: headingMarkdownConfiguration.imageDownloadCallback,
                                urlImageCallback: headingImageCallback,
                                urlLinkCallback: headingMarkdownConfiguration.linkCallback,
                                urlLink: headingNodeViewList[0].isLink,
                                urlLinkUrl: headingNodeViewList[0].linkUrl,
                                urlImageWidth: headingNodeViewList[0].imageWidth,
                                urlImageHeight: headingNodeViewList[0].imageHeight,
                                urlImageRadius: headingNodeViewList[0].imageRadius,
                                urlImageAlign: headingNodeViewList[0].imageAlign,
                                urlImageNode: headingNodeViewList[0]
                            )
                        }
                    } else {
                        if (isRawFileImageUrl(headingNodeViewList[0].imageUrl.getOrThrow())) {
                            MarkdownImageCallbackRawFileComponent(
                                rawFileCallbackMarkdownTheme: headingMarkdownConfiguration.markdownTheme,
                                rawFileCallbackDestination: headingNodeViewList[0].imageUrl.getOrThrow(),
                                rawFileCallbackComponentWidth: headingComponentWidth,
                                rawFileCallbackImageDownloadCallback: headingMarkdownConfiguration.imageDownloadCallback,
                                rawFileCallbackImageReplaceCallback: headingMarkdownConfiguration.imageReplaceCallback.getOrThrow(),
                                rawFileCallbackImageCallback: headingImageCallback,
                                rawFileCallbackLinkCallback: headingMarkdownConfiguration.linkCallback,
                                rawFileCallbackLink: headingNodeViewList[0].isLink,
                                rawFileCallbackLinkUrl: headingNodeViewList[0].linkUrl,
                                rawFileCallbackImageWidth: headingNodeViewList[0].imageWidth,
                                rawFileCallbackImageHeight: headingNodeViewList[0].imageHeight,
                                rawFileCallbackImageRadius: headingNodeViewList[0].imageRadius,
                                rawFileCallbackImageAlign: headingNodeViewList[0].imageAlign,
                                rawFileCallbackImageNode: headingNodeViewList[0]
                            )
                        } else {
                            MarkdownImageCallbackUrlComponent(
                                urlCallbackMarkdownTheme: headingMarkdownConfiguration.markdownTheme,
                                urlCallbackDestination: headingNodeViewList[0].imageUrl.getOrThrow(),
                                urlCallbackComponentWidth: headingComponentWidth,
                                urlCallbackImageDownloadCallback: headingMarkdownConfiguration.imageDownloadCallback,
                                urlCallbackImageReplaceCallback: headingMarkdownConfiguration.imageReplaceCallback.getOrThrow(),
                                urlCallbackImageCallback: headingImageCallback,
                                urlCallbackLinkCallback: headingMarkdownConfiguration.linkCallback,
                                urlCallbackLink: headingNodeViewList[0].isLink,
                                urlCallbackLinkUrl: headingNodeViewList[0].linkUrl,
                                urlCallbackImageWidth: headingNodeViewList[0].imageWidth,
                                urlCallbackImageHeight: headingNodeViewList[0].imageHeight,
                                urlCallbackImageRadius: headingNodeViewList[0].imageRadius,
                                urlCallbackImageAlign: headingNodeViewList[0].imageAlign,
                                urlCallbackImageNode: headingNodeViewList[0]
                            )
                        }
                    }
                } else {
                    headingTitleComponent()
                }
                // 一级二级标题是否显示下划线
                if (headingNodeView.headingLevel == 1 && headingMarkdownConfiguration.markdownTheme.headingTheme.heading1UnderlineHeight > 0.0) {
                    Divider()
                        .color(headingMarkdownConfiguration.markdownTheme.headingTheme.heading1UnderlineColor)
                        .strokeWidth(headingMarkdownConfiguration.markdownTheme.headingTheme.heading1UnderlineHeight)
                        .margin(top: headingMarkdownConfiguration.markdownTheme.headingTheme.heading1UnderlineSpacing)
                } else if (headingNodeView.headingLevel == 2 && headingMarkdownConfiguration.markdownTheme.headingTheme.heading2UnderlineHeight > 0.0) {
                    Divider()
                        .color(headingMarkdownConfiguration.markdownTheme.headingTheme.heading2UnderlineColor)
                        .strokeWidth(headingMarkdownConfiguration.markdownTheme.headingTheme.heading2UnderlineHeight)
                        .margin(top: headingMarkdownConfiguration.markdownTheme.headingTheme.heading2UnderlineSpacing)
                }
            }
            .alignItems(HorizontalAlign.Start)
            .justifyContent(FlexAlign.Center)
            .layoutWeight(1)
        }
        .backgroundColor(getHeadingBackground())
        .padding(
            top: headingPaddingTop(headingNodeView.headingLevel, headingMarkdownConfiguration.markdownTheme),
            right: headingPaddingRight(headingNodeView.headingLevel, headingMarkdownConfiguration.markdownTheme),
            bottom: headingPaddingBottom(headingNodeView.headingLevel, headingMarkdownConfiguration.markdownTheme),
            left: headingPaddingLeft(headingNodeView.headingLevel, headingMarkdownConfiguration.markdownTheme)
        )
        .margin(
            top: headingMarginTop(headingNodeView.headingLevel, headingMarkdownConfiguration.markdownTheme),
            right: headingMarginRight(headingNodeView.headingLevel, headingMarkdownConfiguration.markdownTheme),
            bottom: headingMarginBottom(headingNodeView.headingLevel, headingMarkdownConfiguration.markdownTheme),
            left: headingMarginLeft(headingNodeView.headingLevel, headingMarkdownConfiguration.markdownTheme)
        ).transition(
 	       TransitionEffect.asymmetric(
 	         if(headingMarkdownConfiguration.markdownTheme.globalTheme.paragraphHeadingAnimationEnabled){
                TransitionEffect.opacity(0.0).animation(AnimateParam(duration:headingMarkdownConfiguration.markdownTheme.globalTheme.paragraphHeadingAnimationDuration))
 	         }else{ TransitionEffect.IDENTITY}
 	         ,
 	         TransitionEffect.IDENTITY
 	       ),
            { isExit: Bool =>
                // isExit=true：出现动画结束；false：消失动画结束。渲染管线UI线程回调，无需定时器模拟
                if (isExit && headingMarkdownConfiguration.markdownTheme.globalTheme.paragraphHeadingAnimationEnabled) {
                    if (let Some(cb) <- headingMarkdownConfiguration.paragraphHeadingAnimationEnd) {
                        cb()
                    }
                }
            }
 	     ).onAppear({ =>
            // 段落加载动画开始回调在组件显示时触发（转场启动时机，UI线程）
            if (headingMarkdownConfiguration.markdownTheme.globalTheme.paragraphHeadingAnimationEnabled) {
                if (let Some(cb) <- headingMarkdownConfiguration.paragraphHeadingAnimationStart) {
                    cb()
                }
            }
        })

    }

    /**
     * 标题文字内容
     */
    @Builder
    func headingTitleComponent() {
        Text() {
            if (isRefresh) {
                markdownSpanListComponent(
                    headingNodeViewList,
                    headingMarkdownConfiguration,
                    Option<(Int64) -> Unit>.None,
                    headingImageCallback,
                    headingFootnoteCallback
                )
            }
        }
        .textAlign(TextAlign.Start)
        .copyOption(if (headingMarkdownConfiguration.markdownTheme.globalTheme.isOnCopy) {
            CopyOptions.LocalDevice
        } else {
            CopyOptions.None
        })
        .onCopy({
            str => if (let Some(v) <- headingMarkdownConfiguration.textCopyCallback) {
                v(str)
            }
        })
        // 长按复制链路（对齐ArkTS侧MarkdownHeading，与段落同构）：
        // .selection划选区 + .interopSelectedBackgroundColor选中文本背景色 + onTextSelectionChange划选时取消长按背景
        .selection(headingSelectionStart, headingSelectionEnd)
        .interopSelectedBackgroundColor(headingSelectedBackgroundColor)
        .onTextSelectionChange({ start: Int32, end: Int32 =>
            headingSelectionStart = start
            headingSelectionEnd = end
            // 划选时取消长按背景，避免视觉冲突
            if (headingIsLongPressed) {
                headingIsLongPressed = false
                headingLongPressBackgroundColor = getHeadingBackground()
            }
        })
        // 自定义长按选择菜单（TEXT/MIXED各绑一份，与段落同构；标题无独立图片span绑定，对齐ArkTS侧仅TEXT/MIXED）
        .interopBindSelectionMenu(
            menuTextId,
            TextSpanType.TEXT,
            bind(customSelectionMenu, this),
            TextResponseType.LONG_PRESS,
            options: SelectionMenuOptions(
                onMenuShow: { selectionStart: Int64, selectionEnd: Int64 =>
                    needHideMenu = false
                },
                onMenuHide: { =>
                    needHideMenu = true
                    startDelay()
                }
            )
        )
        .interopBindSelectionMenu(
            menuMixedId,
            TextSpanType.MIXED,
            bind(customSelectionMenu, this),
            TextResponseType.LONG_PRESS,
            options: SelectionMenuOptions(
                onMenuShow: { selectionStart: Int64, selectionEnd: Int64 =>
                    needHideMenu = false
                },
                onMenuHide: { =>
                    needHideMenu = true
                    startDelay()
                }
            )
        )
        // 长按手势：按压背景色反馈 + 松手/取消复位；未启用长按复制时走自定义长按回调
        .parallelGesture(
            LongPressGesture(duration: 400)
                .onAction({ event: GestureEvent =>
                    handleHeadingLongPressStart()
                })
                .onActionEnd({ event: GestureEvent =>
                    handleHeadingLongPressEnd()
                    if (!headingMarkdownConfiguration.markdownTheme.globalTheme.isOnCopy) { // 不启用长按复制时使用自定义方法
                        triggerHeadingLongPressCallback()
                    }
                })
                .onActionCancel({ =>
                    handleHeadingLongPressCancel()
                })
        )
        // 链接曝光：Text 的唯一 id
        .id(headingId)
        .onVisibleAreaChange(
            [0.0, 0.01, 0.1, 0.25, 0.5, 0.75, 1.0],
            { _: Bool, ratio: Float64 =>
                lastVisibleRatio = ratio
                if (isExposureEnabled()) {
                    scheduleExposure()
                }
            }
        )
        .onAreaChange({
            old, new =>
                if (isExposureEnabled()) {
                    viewportReady = true
                    scheduleExposure()
                }
        })
    }

    /**
     * Span循环列表
     *
     * @param spanListNodeViewList NodeView列表
     * @param spanListMarkdownConfiguration markdown配置
     * @param spanListTocListOnClick TOC点击事件
     * @param spanListImageCallback 图片点击事件
     * @param spanListFootnoteCallback 脚注点击事件
     */
    @Builder
    func markdownSpanListComponent(
        spanListNodeViewList: ObservedArrayList<NodeView>,
        spanListMarkdownConfiguration: MarkdownConfiguration,
        spanListTocListOnClick: ?(Int64) -> Unit,
        spanListImageCallback: (String) -> Unit,
        spanListFootnoteCallback: (String) -> Unit
    ) {
        ForEach(
            spanListNodeViewList,
            itemGeneratorFunc: {
                spanListNodeView: NodeView, index: Int64 => if (spanListNodeView.nodeType == "Text" ||spanListNodeView.nodeType == "Code" || spanListNodeView.nodeType == "Footnote") {
                    // Text：普通文本，Code：内联代码，Footnote：脚注节点
                    markdownSpanComponent(
                        spanListMarkdownConfiguration,
                        spanListNodeView,
                        spanListTocListOnClick,
                        spanListFootnoteCallback,
                        false
                    )
                } else if (spanListNodeView.nodeType == "LatexMathNode") {
                    // 数学公式
                    // 宽度直接读@Prop成员headingComponentWidth：@Builder值参数首次调用后不再刷新，
                    // 会导致item/key停留在标题创建时的宽度，必须读状态成员才能随onSizeChange更新
                    spanLatexMathComponent(spanListNodeView, spanListMarkdownConfiguration, Option<Float64>.None, headingComponentWidth)
                } else if (spanListNodeView.nodeType == "SoftLineBreak") {
                    // 软换行
                    Span(spanSoftLineBreak(spanListMarkdownConfiguration.markdownTheme.globalTheme.isLineBreak))
                } else if (spanListNodeView.nodeType == "HardLineBreak") {
                    // 硬换行
                    Span("\n")
                } else if (spanListNodeView.nodeType == "Link" || spanListNodeView.nodeType == "HeadLink") {
                    // 链接, TOC列表链接
                    if (isOneLink) {
                        spanLinkComponent(
                            spanListNodeView,
                            spanListMarkdownConfiguration,
                            spanListTocListOnClick,
                            spanListFootnoteCallback,
                            true
                        )
                    } else {
                        spanLinkComponent(
                            spanListNodeView,
                            spanListMarkdownConfiguration,
                            spanListTocListOnClick,
                            spanListFootnoteCallback,
                            false
                        )
                    }
                } else if (spanListNodeView.nodeType == "Image" || spanListNodeView.nodeType == "StyleImage" || spanListNodeView.nodeType == "ImageHtmlNode") {
                    // Image：图片节点， StyleImage：图片Style节点，ImageHtmlNode：HTML图片
                    spanImageComponent(
                        spanListNodeView,
                        spanListMarkdownConfiguration,
                        headingComponentWidth,
                        spanListImageCallback,
                        Option<(Float64) -> Unit>.None,
                        Option<Float64>.None,
                        Option<Float64>.None,
                        onSpanAsyncUpdated,
                        placeholderPixelMap,
                        placeholderImageWidth,
                        placeholderImageHeight
                    )
                } else {
                    // 其他节点
                    headingCustomHeadingLineBuilder(spanListNodeView, index)
                }
            },
            keyGeneratorFunc: {
                spanListNodeView: NodeView, idx: Int64 =>
                    // 对齐ArkUI标题key：buildInlineItemKey位段编码+控件宽度段（首次收敛/旋转/分屏触发重建）。
                    // ArkUI异步写回走@Observed→@ObjectLink原地刷新；仓颉混合层无此通道，spanRenderVersion
                    // 承担该职责（7处异步写回点自增，覆盖面≥ArkUI位段的3处PixelMap存在性翻转），保留防回归
                    // 占位图段：占位图解码完成后图片节点重建，补上alt占位
                    "${buildInlineItemKey(idx, spanListNodeView, true, headingMarkdownConfiguration.markdownTheme.linkTheme.linkCircleIconMargin, headingMarkdownConfiguration.markdownTheme.linkTheme.linkRectIconMargin, headingMarkdownConfiguration.markdownTheme.linkTheme.linkRectToolIconMargin)}-${spanListNodeView.spanRenderVersion}-${headingComponentWidth}${spanImagePlaceholderKeySegment(spanListNodeView, placeholderImageWidth)}"
            }
        )
    }

    /**
     * 标题控件数据刷新
     *
     * @param headingNodeView 刷新的新数据
     */
    public func refreshHeadingData(newNodeView: NodeView): Unit {
        this.headingNodeView = newNodeView
        let refreshNodeViewChildren = headingNodeView.children // 子节点数据
        let refreshNodeViewSize: Int64 = refreshNodeViewChildren.size // 刷新进来的数据长度
        let headingNodeViewListSize: Int64 = headingNodeViewList.size // 页面缓存的数据长度
        if (refreshNodeViewSize == 0) {
            releaseSpanListPixelMaps(headingNodeViewList)
            headingNodeViewList.clear()
            return
        }
        if (refreshNodeViewSize > 0) {
            isRefresh = true
        }
        if (refreshNodeViewSize > headingNodeViewListSize) {
            // 新数据大于页面数据
            // 循环判断历史数据有没有做过修改
            for (i in 0..headingNodeViewListSize) {
                let refreshNodeView = refreshNodeViewChildren[i]
                let dataSourceNode = headingNodeViewList[i]
                let newNodeHash = refreshNodeView.nodeHash
                let oldNodeHash = dataSourceNode.nodeHash
                let newContentHash = refreshNodeView.contentHash
                let oldContentHash = dataSourceNode.contentHash
                if (newNodeHash != oldNodeHash || newContentHash != oldContentHash) {
                    // 自身节点唯一ID不相同需要刷新数据
                    // 子节点唯一ID不相同需要刷新子节点数据
                    // 图片节点：同URL时保留旧节点的尺寸缓存（对齐ArkUI oldImageSizes保留逻辑）
                    carryOverImageSizeCache(dataSourceNode, refreshNodeView)
                    // 释放旧节点的span异步资源（链接图标/行内图片/行内公式的PixelMap）
                    dataSourceNode.releaseSpanPixelMaps()
                    headingNodeViewList[i] = refreshNodeView
                }
            }
            // 循环添加新数据
            for (i in headingNodeViewListSize..refreshNodeViewSize) {
                headingNodeViewList.append(refreshNodeViewChildren[i])
            }
        } else if (refreshNodeViewSize == headingNodeViewListSize) {
            // 新数据等于页面数据
            // 循环判断历史数据有没有做过修改
            for (i in 0..headingNodeViewListSize) {
                let refreshNodeView = refreshNodeViewChildren[i]
                let dataSourceNode = headingNodeViewList[i]
                let newNodeHash = refreshNodeView.nodeHash
                let oldNodeHash = dataSourceNode.nodeHash
                let newContentHash = refreshNodeView.contentHash
                let oldContentHash = dataSourceNode.contentHash
                if (newNodeHash != oldNodeHash || newContentHash != oldContentHash) {
                    // 自身节点唯一ID不相同需要刷新数据
                    // 子节点唯一ID不相同需要刷新子节点数据
                    // 图片节点：同URL时保留旧节点的尺寸缓存（对齐ArkUI oldImageSizes保留逻辑）
                    carryOverImageSizeCache(dataSourceNode, refreshNodeView)
                    // 释放旧节点的span异步资源（链接图标/行内图片/行内公式的PixelMap）
                    dataSourceNode.releaseSpanPixelMaps()
                    headingNodeViewList[i] = refreshNodeView
                }
            }
        } else {
            // 新数据小于页面数据
            // 循环判断历史数据有没有做过修改
            for (i in 0..refreshNodeViewSize) {
                let refreshNodeView = refreshNodeViewChildren[i]
                let dataSourceNode = headingNodeViewList[i]
                let newNodeHash = refreshNodeView.nodeHash
                let oldNodeHash = dataSourceNode.nodeHash
                let newContentHash = refreshNodeView.contentHash
                let oldContentHash = dataSourceNode.contentHash
                if (newNodeHash != oldNodeHash || newContentHash != oldContentHash) {
                    // 自身节点唯一ID不相同需要刷新数据
                    // 子节点唯一ID不相同需要刷新子节点数据
                    // 图片节点：同URL时保留旧节点的尺寸缓存（对齐ArkUI oldImageSizes保留逻辑）
                    carryOverImageSizeCache(dataSourceNode, refreshNodeView)
                    // 释放旧节点的span异步资源（链接图标/行内图片/行内公式的PixelMap）
                    dataSourceNode.releaseSpanPixelMaps()
                    headingNodeViewList[i] = refreshNodeView
                }
            }
            // 循环删除多余的旧数据
            for (i in headingNodeViewListSize - 1..=refreshNodeViewSize : -1) {
                headingNodeViewList[i].releaseSpanPixelMaps()
                headingNodeViewList.remove(i)
            }
        }
        if (headingNodeViewList.size == 1 && (headingNodeViewList[0].nodeType == "Link" || headingNodeViewList[0].nodeType == "HeadLink")) {
            isOneLink = true
        } else {
            isOneLink = false
        }
        // 更新标题纯文本内容，供长按回调与划选复制使用（与段落同构，共享拼接函数）
        headingTextContent = getBlockNodeTextContent(headingNodeView)
        // span异步资源（链接图标/行内图片/行内公式）统一由容器发起解析，写回NodeView后通过onSpanAsyncUpdated触发刷新
        refreshSpanAsyncResources(
            headingNodeViewList,
            headingMarkdownConfiguration,
            headingComponentWidth,
            isOneLink,
            headingImageCallback,
            Option<(Float64) -> Unit>.None,
            Option<Float64>.None,
            Option<(Float64) -> Unit>.None,
            onSpanAsyncUpdated,
            { => this.isAlive }
        )
    }
}
