package markdown.components

import ohos.state_macro_manage.*

/**
 * 表格控件
 * 对齐ArkUI MarkdownTable.ets：@Provide cellWidthTracker/columnWidths，@Consume mdStickyHolder
 */
@Component
class MarkdownTableBlockComponent {
    @Prop
    var tableBlockMarkdownConfiguration: MarkdownConfiguration // markdown配置
    // 表格控件自身节点（数据更新走ForEach key重建/注册表refreshTableBlockData直接赋值，
    // 不依赖@Prop重同步；NodeView含children整棵子树，@Prop每次父渲染都深拷贝整表，是大表格卡顿主因）
    var tableBlockNodeView: NodeView
    @Prop
    @Watch[onComponentWidthChanged]
    var tableBlockComponentWidth: Float64 // 控件宽度 - 单位vp
    @BuilderParam
    var tableBlockCustomTableLineBuilder: (NodeView, Int64) -> Unit // 自定义行内表格Cell控件
    var tableBlockImageCallback: (String) -> Unit // 图片点击事件
    var tableBlockFootnoteCallback: (String) -> Unit // 脚注点击事件
    var tableBlockListItemIndex: Int32 = -1 // 当前表格所在外层List的ListItem索引（用于scroller.getItemRect查询视口位置）
    @Consume["mdStickyHolder"]
    var stickyHolder: StickyScrollYHolder // 吸顶滚动Y持有者（@Consume从MarkdownComponent同步）
    @Provide
    var cellWidthTracker: CellWidthTracker = CellWidthTracker() // 列宽跟踪器（非@Observed，onAreaChange只写不触发重渲染）
    @Provide["tableColumnWidths"]
    var columnWidths: Array<Float64> = Array<Float64>(0, repeat: 0.0) // 列宽快照（@Provide让TableCell通过@Consume直接读取）
    @Provide["tableBlockCellSize"]
    var tableBlockCellSize: Int64 = 0 // 表格总共有几列（@Provide：Cell经@Consume实时读取，增量加列后边框列判断即时同步）
    @Provide["tableBlockRowSize"]
    var tableBlockRowSizeLive: Int64 = 0 // 表格总行数实时值（@Provide：Cell经@Consume实时读取，增量加行后原最后一行底边框能正确绘制）
    @State
    var tableBlockBodyRows: ObservedArrayList<NodeView> = ObservedArrayList<NodeView>() // 表格body行数据（ForEach用）
    @State
    var tableBlockHeaderNodeView: NodeView = NodeView() // 吸顶模式下的标题行数据
    @State
    var useOffsetSticky: Bool = false // 是否使用 offset sticky 模式（aboutToAppear时确定）
    @State
    var tableY: Float64 = 999999.0 // 表格在父容器中的Y位置（onAreaChange获取）
    @State
    var tableHeight: Float64 = 0.0 // 表格总高度（onAreaChange获取）
    @State
    var stickyContentHeight: Float64 = 0.0 // 吸顶内容总高度（header高度，onAreaChange获取）
    @State
    var stickyOffset: Float64 = 0.0 // 吸顶偏移量
    var tablePaddingTopNum: Float64 = 0.0 // tablePaddingTop的数值
    var sizeChangeId: Int64 = 0 // interopOnSizeChange 的 Registry 中转键（aboutToAppear 分配、aboutToDisappear 注销，防 shim 累积闭包钉住组件图）
    var tableBorderTopNum: Float64 = 0.0 // tableBorderWidth的数值
    var blockMarginTopNum: Float64 = 0.0 // globalTheme.blockMarginTop的数值
    var prevEvenWidth: Float64 = 0.0 // 上次的evenWidth（componentWidth/列数），用于判断是否需要重置列宽
    var stickyListenerId: Int64 = -1 // 吸顶监听器ID（用于removeListener）
    let headerScroller: Scroller = Scroller() // 吸顶模式header横向Scroll控制器
    let bodyScroller: Scroller = Scroller() // 吸顶模式body横向Scroll控制器
    let syncManager: TableHorizontalScrollSync = TableHorizontalScrollSync() // header/body横向滚动同步器
    var oldStickyRowCount: Int64 = 0 // sticky模式上一次的总行数（含标题行），用于行减少时清理列宽记录

    @BuilderParam
    var blockImageCardComponent: (String, String, String) -> Unit = CustomBlockImageBuilder  //自定义卡片布局块级图片
    @BuilderParam
    var blockLinkCardComponent: (String, String, String) -> Unit = CustomBlockLinkBuilder  //自定义卡片布局行内链接


    protected override func aboutToAppear(): Unit {
        sizeChangeId = MarkdownSizeChangeRegistry.allocateId()
        MarkdownRefreshRegistry.register(tableBlockNodeView.nodeHash, refreshTableBlockData)
        cellWidthTracker.onWidthUpdated = { => this.applyColumnWidths() }
        useOffsetSticky = stickyHolder.getEnabled()
        if (tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableStickyHeader && useOffsetSticky) {
            syncManager.registerHeader(headerScroller)
            syncManager.registerBody(bodyScroller)
            stickyListenerId = stickyHolder.addListener(onStickyYChanged)
        }
        refreshTableBlockData(tableBlockNodeView)
    }

    protected override func aboutToDisappear(): Unit {
        MarkdownSizeChangeRegistry.unregister(sizeChangeId)
        MarkdownRefreshRegistry.unregister(tableBlockNodeView.nodeHash)
        cellWidthTracker.onWidthUpdated = None
        if (tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableStickyHeader && useOffsetSticky) {
            syncManager.unregisterHeader()
            syncManager.unregisterBody()
            syncManager.reset()
            stickyHolder.removeListener(stickyListenerId)
        }
    }

    func build() {
        if (tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableStickyHeader && useOffsetSticky) {
            // offset sticky 模式：Column 包裹整个表格（外层已有 ListItem）
            Column {
                    // 吸顶header（用 offset 钉在视口顶部）
                    if (tableBlockNodeView.children.size > 0) {
                        Column {
                            if (tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableHeadIsShow) {
                                MarkdownTableTitleComponent(
                                    tableTitleMarkdownConfiguration: tableBlockMarkdownConfiguration,
                                    tableTitleNodeProvider: { => this.tableBlockNodeView }
                                )
                            }
                            Scroll(headerScroller) {
                                MarkdownTableBlockRowComponent(
                                    tableBlockRowMarkdownConfiguration: tableBlockMarkdownConfiguration,
                                    tableBlockRowNodeView: tableBlockNodeView.children[0],
                                    tableBlockRowComponentWidth: tableBlockComponentWidth,
                                    tableBlockRowCustomTableLineBuilder: tableBlockCustomTableLineBuilder,
                                    tableBlockRowImageCallback: tableBlockImageCallback,
                                    tableBlockRowFootnoteCallback: tableBlockFootnoteCallback,
                                    tableBlockRowRow: 0,
                                    tableBlockRowCellSize: tableBlockCellSize,
                                    tableBlockRowRowSize: tableBlockNodeView.children.size,
                                    blockImageCardComponent: blockImageCardComponent,
                                    blockLinkCardComponent: blockLinkCardComponent
                                )
                            }
                            .scrollable(ScrollDirection.Horizontal)
                            .scrollBar(BarState.Off)
                            .onScrollFrameBegin({
                                offset: Float64, state: ScrollState =>
                                    match (state) {
                                        case ScrollState.Idle => ()
                                        case _ =>
                                            syncManager.onHeaderScrolled(headerScroller.currentOffset().xOffset + offset)
                                    }
                                    return offset
                            })
                        }
                        .backgroundColor(tableBlockMarkdownConfiguration.markdownTheme.globalTheme.backgroundColor)
                        .borderStyle(tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableBorderStyle)
                        .borderWidth(EdgeWidths(top: stickyHeaderTopBorderWidth()))
                        .borderColor(tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableBorderColor)
                        .offset(x: 0.0, y: stickyOffset)
                        .zIndex(1)
                        .interopOnSizeChange(sizeChangeId, {
                            oldWidth, oldHeight, newWidth, newHeight =>
                                stickyContentHeight = newHeight
                                onTableAreaChanged()
                        })
                    }
                    // body（Scroll > Column > ForEach）
                    Scroll(bodyScroller) {
                        Column {
                            ForEach(
                                tableBlockBodyRows,
                                itemGeneratorFunc: {
                                    nodeView: NodeView, idRow: Int64 => if (nodeView.nodeType == "TableRow") {
                                        MarkdownTableBlockRowComponent(
                                            tableBlockRowMarkdownConfiguration: tableBlockMarkdownConfiguration,
                                            tableBlockRowNodeView: nodeView,
                                            tableBlockRowComponentWidth: tableBlockComponentWidth,
                                            tableBlockRowCustomTableLineBuilder: tableBlockCustomTableLineBuilder,
                                            tableBlockRowImageCallback: tableBlockImageCallback,
                                            tableBlockRowFootnoteCallback: tableBlockFootnoteCallback,
                                            tableBlockRowRow: idRow + 1,
                                            tableBlockRowCellSize: tableBlockCellSize,
                                            tableBlockRowRowSize: tableBlockNodeView.children.size,
                                            blockImageCardComponent: blockImageCardComponent,
                                            blockLinkCardComponent: blockLinkCardComponent
                                        )
                                    } else {
                                        Text("")
                                    }
                                },
                                keyGeneratorFunc: {
                                    tableHeaderOrBody: NodeView, idx: Int64 => return "${idx}-${tableHeaderOrBody.nodeHash}"
                                }
                            )
                        }
                        .alignItems(HorizontalAlign.Start)
                    }
                    .scrollable(ScrollDirection.Horizontal)
                    .scrollBar(tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableScrollBarState)
                    .scrollBarColor(tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableScrollBarColor)
                    .onScrollFrameBegin({
                        offset: Float64, state: ScrollState =>
                            match (state) {
                                case ScrollState.Idle => ()
                                case _ =>
                                    syncManager.onBodyScrolled(bodyScroller.currentOffset().xOffset + offset)
                            }
                            return offset
                    })
            }
            .backgroundColor(tableBlockMarkdownConfiguration.markdownTheme.globalTheme.backgroundColor)
            .borderStyle(tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableBorderStyle)
            .borderWidth(tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableBorderWidth)
            .borderColor(tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableBorderColor)
            .borderRadius(topLeft: tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableRadiusTopLeft.vp, topRight: tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableRadiusTopRight.vp, bottomLeft: tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableRadiusBottomLeft.vp, bottomRight: tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableRadiusBottomRight.vp)
            .padding(
                top: tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tablePaddingTop,
                right: tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tablePaddingRight,
                bottom: tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tablePaddingBottom,
                left: tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tablePaddingLeft
            )
            .margin(
                top: tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableMarginTop,
                right: tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableMarginRight,
                bottom: tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableMarginBottom,
                left: tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableMarginLeft
            )
            .clip(true)
            .onAreaChange({
                old, new =>
                    tablePaddingTopNum = tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tablePaddingTop
                    tableBorderTopNum = tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableBorderWidth
                    blockMarginTopNum = tableBlockMarkdownConfiguration.markdownTheme.globalTheme.blockMarginTop
                    tableY = new.position.y
                    tableHeight = new.height
                    onTableAreaChanged()
            })
        } else {
            // 非吸顶模式：Column(标题 + Scroll > Column > ForEach)
            Column {
                if (tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableHeadIsShow) {
                    MarkdownTableTitleComponent(
                        tableTitleMarkdownConfiguration: tableBlockMarkdownConfiguration,
                        tableTitleNodeProvider: { => this.tableBlockNodeView }
                    )
                }
                Scroll() {
                    Column {
                        ForEach(
                            tableBlockBodyRows,
                            itemGeneratorFunc: {
                                nodeView: NodeView, idRow: Int64 => if (nodeView.nodeType == "TableRow") {
                                    MarkdownTableBlockRowComponent(
                                        tableBlockRowMarkdownConfiguration: tableBlockMarkdownConfiguration,
                                        tableBlockRowNodeView: nodeView,
                                        tableBlockRowComponentWidth: tableBlockComponentWidth,
                                        tableBlockRowCustomTableLineBuilder: tableBlockCustomTableLineBuilder,
                                        tableBlockRowImageCallback: tableBlockImageCallback,
                                        tableBlockRowFootnoteCallback: tableBlockFootnoteCallback,
                                        tableBlockRowRow: idRow,
                                        tableBlockRowCellSize: tableBlockCellSize,
                                        tableBlockRowRowSize: tableBlockNodeView.children.size,
                                        blockImageCardComponent: blockImageCardComponent,
                                        blockLinkCardComponent: blockLinkCardComponent
                                    )
                                } else {
                                    Text("")
                                }
                            },
                            keyGeneratorFunc: {
                                tableHeaderOrBody: NodeView, idx: Int64 => return "${idx}-${tableHeaderOrBody.nodeHash}"
                            }
                        )
                    }
                    .alignItems(HorizontalAlign.Start)
                }
                .scrollable(ScrollDirection.Horizontal)
                .scrollBar(tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableScrollBarState)
                .scrollBarColor(tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableScrollBarColor)
            }
            .backgroundColor(tableBlockMarkdownConfiguration.markdownTheme.globalTheme.backgroundColor)
            .borderStyle(tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableBorderStyle)
            .borderWidth(tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableBorderWidth)
            .borderColor(tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableBorderColor)
            .borderRadius(topLeft: tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableRadiusTopLeft.vp, topRight: tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableRadiusTopRight.vp, bottomLeft: tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableRadiusBottomLeft.vp, bottomRight: tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableRadiusBottomRight.vp)
            .padding(
                top: tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tablePaddingTop,
                right: tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tablePaddingRight,
                bottom: tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tablePaddingBottom,
                left: tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tablePaddingLeft
            )
            .margin(
                top: tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableMarginTop,
                right: tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableMarginRight,
                bottom: tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableMarginBottom,
                left: tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableMarginLeft
            )
            .clip(true)
        }
    }

    /**
     * 吸顶header顶部边框宽度
     * 当 stickyOffset > 0（表格顶部已滚出视口）时返回表格边框宽度，使吸顶header顶部呈现表格上边框；
     * 否则返回0，避免与表格自身上边框叠加。
     */
    func stickyHeaderTopBorderWidth(): Float64 {
        return if (stickyOffset > 0.0) {
            tableBorderTopNum
        } else {
            0.0
        }
    }

    /**
     * 表格控件数据刷新
     * 吸顶模式下：header=children[0], body=children[1:]
     * 非吸顶模式下：全部行在数据源中
     */
    func refreshTableBlockData(newNodeView: NodeView): Unit {
        this.tableBlockNodeView = newNodeView
        let refreshNodeViewChildren = tableBlockNodeView.children
        let refreshNodeViewSize: Int64 = refreshNodeViewChildren.size
        if (refreshNodeViewSize == 0) {
            tableBlockBodyRows.clear()
            tableBlockCellSize = 0
            tableBlockRowSizeLive = 0
            cellWidthTracker.resize(0)
            columnWidths = Array<Float64>(0, repeat: 0.0)
            oldStickyRowCount = 0
            syncManager.reset()
            prevEvenWidth = 0.0
            return
        }
        var cellSize = 0
        if (refreshNodeViewSize > 0) {
            cellSize = refreshNodeViewChildren[0].children.size
        }
        if (cellSize != tableBlockCellSize) {
            tableBlockCellSize = cellSize
            cellWidthTracker.resize(cellSize)
        }
        // 同步总行数实时值（@Provide下游Cell边框依赖：增量加行后原最后一行bottomWidths按新行数画边框）；
        // 变化时才重赋，避免每次增量同值赋值触发下游Cell重渲染
        if (tableBlockRowSizeLive != refreshNodeViewSize) {
            tableBlockRowSizeLive = refreshNodeViewSize
        }
        // evenWidth缩小（容器变窄或列数增加）时才reset，避免每次增量更新都重置导致图片闪屏
        let evenWidth = if (tableBlockCellSize > 0 && tableBlockComponentWidth > 0.0) {
            tableBlockComponentWidth / Float64(tableBlockCellSize)
        } else {
            0.0
        }
        if (prevEvenWidth > 0.0 && evenWidth < prevEvenWidth - 1.0) {
            cellWidthTracker.saveFallbackAndClear()
        }
        if (tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableStickyHeader && useOffsetSticky) {
            // 吸顶header行不在body数据源内（updateBodyRows从1开始），无人触达其Row组件；
            // nodeHash不变仅contentHash变化（行内容流式变化）时，须手动经注册表触达header行刷新
            let headerNode = refreshNodeViewChildren[0]
            if (tableBlockHeaderNodeView.nodeHash == headerNode.nodeHash
                && tableBlockHeaderNodeView.contentHash != headerNode.contentHash) {
                MarkdownRefreshRegistry.refresh(headerNode.nodeHash, headerNode)
            }
            tableBlockHeaderNodeView = headerNode
            let newRowCount = refreshNodeViewSize
            if (newRowCount < oldStickyRowCount) {
                for (i in newRowCount..oldStickyRowCount) {
                    cellWidthTracker.clearRow(i)
                }
            }
            oldStickyRowCount = newRowCount
            updateBodyRows(refreshNodeViewChildren, 1, refreshNodeViewSize)
        } else {
            let oldRowCount = tableBlockBodyRows.size
            updateBodyRows(refreshNodeViewChildren, 0, refreshNodeViewSize)
            // 行减少时清理列宽记录（对齐ArkUI：避免已删除行的宽度继续支撑列宽）
            if (oldRowCount > refreshNodeViewSize) {
                for (i in refreshNodeViewSize..oldRowCount) {
                    cellWidthTracker.clearRow(i)
                }
            }
        }
        // 立即应用列宽：applyColumnWidths内部有变化检测，宽度未变时不会触发重渲染
        applyColumnWidths()
        prevEvenWidth = evenWidth
    }

    /**
     * 增量更新body行数据
     */
    func updateBodyRows(children: ArrayList<NodeView>, start: Int64, end: Int64): Unit {
        let newLen = end - start
        let oldLen = tableBlockBodyRows.size
        let minLen = if (newLen < oldLen) { newLen } else { oldLen }
        for (i in 0..minLen) {
            let oldNode = tableBlockBodyRows[i]
            let newNode = children[start + i]
            if (oldNode.nodeHash != newNode.nodeHash || oldNode.contentHash != newNode.contentHash) {
                // 图片节点：同URL时保留旧节点的尺寸缓存（对齐ArkUI oldImageSizes保留逻辑）
                carryOverImageSizeCache(oldNode, newNode)
                tableBlockBodyRows[i] = newNode
                if (oldNode.nodeHash == newNode.nodeHash) {
                    // nodeHash不变（仅contentHash变化）：body ForEach key仅含nodeHash，
                    // ObservedArrayList元素替换不会重建item，须经注册表触达Row组件就地刷新
                    MarkdownRefreshRegistry.refresh(oldNode.nodeHash, newNode)
                }
            }
        }
        if (newLen > oldLen) {
            for (i in oldLen..newLen) {
                tableBlockBodyRows.append(children[start + i])
            }
        } else if (oldLen > newLen) {
            for (i in oldLen - 1..=newLen : -1) {
                tableBlockBodyRows.remove(i)
            }
        }
    }

    /**
     * 对比tracker中的列宽与当前@State，仅在变化时更新以避免不必要重渲染
     * 每列宽度 = max(tracker测量值, tableMinCellWidth, componentWidth均分值)
     * - tracker有数据时：列宽≥内容最大宽度（列对齐）且≥minCellWidth（用户配置）且≥evenWidth（充满屏幕）
     * - tracker无数据时：列宽=max(minCellWidth, evenWidth)（充满屏幕，待cell渲染后tracker更新）
     * - tracker宽度>evenWidth/minCellWidth时：列宽=tracker宽度（内容超宽，横向滚动）
     */
    func applyColumnWidths(): Unit {
        let trackerWidths = cellWidthTracker.getWidths()
        let size = trackerWidths.size
        if (size == 0) {
            if (columnWidths.size > 0) {
                columnWidths = Array<Float64>(0, repeat: 0.0)
            }
            return
        }
        let newWidths = Array<Float64>(size, repeat: 0.0)
        for (i in 0..size) {
            newWidths[i] = trackerWidths[i]
        }
        // 先以配置的最小单元格宽度为下限
        let minCellWidth = tableBlockMarkdownConfiguration.markdownTheme.tableTheme.tableMinCellWidth
        for (i in 0..size) {
            if (newWidths[i] < minCellWidth) {
                newWidths[i] = minCellWidth
            }
        }
        // 再以均分宽度为下限（仅在容器宽度已知时），确保空/窄列仍占满容器
        if (tableBlockComponentWidth > 0.0) {
            let evenWidth = tableBlockComponentWidth / Float64(size)
            for (i in 0..size) {
                if (newWidths[i] < evenWidth) {
                    newWidths[i] = evenWidth
                }
            }
        }
        var changed = newWidths.size != columnWidths.size
        var i = 0
        while (!changed && i < size) {
            if (newWidths[i] != columnWidths[i]) {
                changed = true
            }
            i += 1
        }
        if (changed) {
            columnWidths = newWidths
        }
    }

    /**
     * 外层滚动Y变化回调
     */
    func onStickyYChanged(y: Float64): Unit {
        recalculateOffset(y)
    }

    /**
     * 表格位置/高度变化时重新计算偏移
     */
    func onTableAreaChanged(): Unit {
        applyColumnWidths()
        recalculateOffset(stickyHolder.getY())
    }

    /**
     * componentWidth变化时立即应用列宽
     * evenWidth缩小（容器变窄或列数增加）时：saveFallbackAndClear清零cellWidths，
     * fallback保留宽cell的内容宽度（width>minWidth时记录的=contentWidth）。
     * - 宽cell：fallback=contentWidth→widths=contentWidth→列宽不变→cell不变→无闪屏
     * - 窄cell：fallback=0→widths=0→列宽=evenWidth→cell收缩→onSizeChange→重测
     * evenWidth不变或增大时：tracker值仍有效，无需重置，直接applyColumnWidths
     */
    func onComponentWidthChanged(): Unit {
        let evenWidth = if (tableBlockCellSize > 0) {
            tableBlockComponentWidth / Float64(tableBlockCellSize)
        } else {
            0.0
        }
        if (prevEvenWidth > 0.0 && evenWidth < prevEvenWidth - 1.0) {
            cellWidthTracker.saveFallbackAndClear()
        }
        applyColumnWidths()
        prevEvenWidth = evenWidth
    }

    /**
     * 计算 header 吸顶偏移量并更新 stickyOffset（统一公式，对齐ArkUI MarkdownTable.ets）
     *
     * offset = scrollY - tableYTotal
     *   scrollY < 0：markdown起点尚未到达视口顶部，不吸顶
     *   offset <= 0：表格顶部未滚出视口顶部，不吸顶
     *   upperBound <= 0：表格比吸顶内容短，不吸顶
     *   offset >= upperBound：吸顶内容底部到达表格底部，锁定在upperBound
     *   0 < offset < upperBound：正常吸顶，钉在视口顶部
     *
     * tableYTotal = listItemPositionInList + position.y + blockMarginTop + borderTop + paddingTop
     *   listItemPositionInList = getListItemY(idx) + getListScrollY()（layout-time常量，ListItem在List内容中的绝对位置）
     *   position.y = 表格border box顶在ListItem中的Y（Cangjie onAreaChange，layout-time常量，与ArkUI一致）
     *   blockMarginTop = List的margin（markdown整体上边距）
     *   borderTop + paddingTop = 从border box顶到header所在的content box顶的距离
     *
     * scrollY语义：
     *   外层Scroll模式：页面传递relativeScrollY = scrollY - markdownStartY
     *   内层List模式：onScroll传递List内部scrollY = scroller.currentOffset().yOffset
     */
    func recalculateOffset(scrollY: Float64): Unit {
        if (scrollY < 0.0) {
            stickyOffset = 0.0
            return
        }
        if (tableY == 999999.0 || tableBlockListItemIndex < 0) {
            stickyOffset = 0.0
            return
        }
        let itemY = stickyHolder.getListItemY(tableBlockListItemIndex)
        let listScrollY = stickyHolder.getListScrollY()
        let listItemPositionInList = itemY + listScrollY
        // position.y是border box顶（与ArkUI一致），需加borderTop + paddingTop到content box顶
        let tableYTotal = listItemPositionInList + tableY + blockMarginTopNum + tableBorderTopNum + tablePaddingTopNum
        let offset = scrollY - tableYTotal
        // 上界 = 表格总高度 - borderTop - paddingTop - 吸顶内容高度
        let upperBound = tableHeight - tableBorderTopNum - tablePaddingTopNum - stickyContentHeight
        if (offset <= 0.0 || upperBound <= 0.0) {
            stickyOffset = 0.0
        } else if (offset >= upperBound) {
            stickyOffset = upperBound
        } else {
            stickyOffset = offset
        }
    }
}
