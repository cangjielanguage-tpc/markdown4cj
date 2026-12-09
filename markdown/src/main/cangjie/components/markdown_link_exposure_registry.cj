package markdown.components

/**
 * 链接曝光注册表（静态）
 * 消费方（MarkdownParagraphComponent / MarkdownHeadingComponent）在aboutToAppear时
 * 调用register注册本组件包含的http链接URL列表，aboutToDisappear时调用unregister注销。
 *
 * 由于根列表使用LazyForEach，组件的创建/销毁与可见性高度相关：
 * - 组件创建（滚入视口+预加载区）→ 链接visible=true
 * - 组件销毁（滚出视口+预加载区）→ 链接visible=false
 *
 * 同一URL可能出现在多个段落中，使用引用计数：count从0→1时报visible=true，
 * count从1→0时报visible=false。
 */
public class MarkdownLinkExposureRegistry {
    static var exposureCallback: ?(MarkdownExposureEvent) -> Unit = None
    static var exposureThreshold: Float64 = 0.5
    static var linkCounts: HashMap<String, Int64> = HashMap<String, Int64>()
    static var componentUrls: HashMap<Int64, ArrayList<String>> = HashMap<Int64, ArrayList<String>>()
    // 根 List 的唯一 id（.id() 用），由 MarkdownComponent 在 aboutToAppear 时注册
    // 子组件 onVisibleAreaChange 已考虑所有祖先裁剪，不再需要查询 List rect
    static var listRootId: String = ""
    static var listIdCounter: Int64 = 0
    // 节点文档序表（nodeHash → DFS序）：由 MarkdownComponent.rebuildIndexes 数据刷新时重建，
    // 跨组件曝光评估按文档序串行执行，使上报顺序与文档阅读序一致（对齐ArkUI setTimeout(0) FIFO语义）
    static var docOrders: HashMap<Int64, Int64> = HashMap<Int64, Int64>()
    static var docOrderCounter: Int64 = 0
    // 全局统一防抖：nodeHash → 待执行评估闭包（合并同一组件的连续触发），到期按文档序串行执行
    static var pendingEvaluators: HashMap<Int64, () -> Unit> = HashMap<Int64, () -> Unit>()
    static var flushScheduled: Bool = false

    /**
     * 设置曝光回调
     * 由MarkdownComponent在aboutToAppear时调用
     *
     * @param cb 回调函数 (MarkdownExposureEvent: { eventType, visible, data })
     */
    public static func setExposureCallback(cb: (MarkdownExposureEvent) -> Unit): Unit {
        exposureCallback = cb
    }

    /**
     * 设置曝光阈值
     * 由MarkdownComponent在aboutToAppear时调用
     * 阈值范围 [0, 1]：>1 按 1 处理（完全可见才报），<0 按 0 处理（漏出即报），NaN 忽略（保持原值）
     *
     * @param threshold 0~1，链接与可见区交集面积/链接面积 ≥ 此值才算可见
     */
    public static func setExposureThreshold(threshold: Float64): Unit {
        // NaN 直接忽略（保持原值）：NaN 与任何数值比较均为 false，会穿透下方 [0,1] 收敛逻辑被存入，
        // 导致曝光判定 `ratio >= NaN` 恒 false、曝光彻底失效（对齐 ArkUI setExposureThreshold 语义）
        if (threshold.isNaN()) {
            return
        }
        var t = threshold
        if (t > 1.0) {
            t = 1.0
        } else if (t < 0.0) {
            t = 0.0
        }
        exposureThreshold = t
    }

    /**
     * 生成根 List 的唯一 id（MarkdownComponent aboutToAppear 时调用一次）
     * @return 形如 "md-list-0" 的唯一 id
     */
    public static func generateListId(): String {
        let id = "md-list-${listIdCounter}"
        listIdCounter = listIdCounter + 1
        return id
    }

    /**
     * 设置根 List 的 id
     * @param id 由 generateListId 生成
     */
    public static func setListRootId(id: String): Unit {
        listRootId = id
    }

    /**
     * 获取根 List 的 id
     * @return 根 List 的 id
     */
    public static func getListRootId(): String {
        return listRootId
    }

    /**
     * 是否已设置曝光回调
     * 子组件用此方法判断是否启用曝光，不依赖 @Prop 的 MarkdownConfiguration.elementExposureCallback
     *（@Prop 对 @Observed 类的深拷贝可能丢失 Option<Function> 字段）
     */
    public static func isExposureEnabled(): Bool {
        return exposureCallback.isSome()
    }

    /**
     * 获取曝光阈值
     * 子组件用此方法获取阈值，不依赖 @Prop 的 MarkdownConfiguration.exposureThreshold
     */
    public static func getExposureThreshold(): Float64 {
        return exposureThreshold
    }

    /**
     * 注册组件包含的http链接
     * count从0→1的URL报visible=true
     * 幂等：同一nodeHash重复register直接返回（用于onVisibleAreaChange多次触发场景）
     *
     * @param nodeHash 组件节点hash
     * @param urls 组件包含的http链接URL列表
     */
    public static func register(nodeHash: Int64, urls: ArrayList<String>): Unit {
        if (urls.size == 0) {
            return
        }
        // 幂等：已注册过则跳过（避免ratio回调多次触发导致重复计数）
        if (componentUrls.contains(nodeHash)) {
            return
        }
        componentUrls[nodeHash] = urls
        for (url in urls) {
            let count = linkCounts.get(url) ?? Int64(0)
            if (count == 0) {
                if (let Some(cb) <- exposureCallback) {
                    cb(MarkdownExposureEvent(eventType: "link", visible: true, data: url))
                }
            }
            linkCounts[url] = count + 1
        }
    }

    /**
     * 注销组件包含的http链接
     * count从1→0的URL报visible=false
     *
     * @param nodeHash 组件节点hash
     */
    public static func unregister(nodeHash: Int64): Unit {
        if (let Some(urls) <- componentUrls.get(nodeHash)) {
            for (url in urls) {
                let count = linkCounts.get(url) ?? Int64(0)
                if (count > 0) {
                    let newCount = count - 1
                    if (newCount == 0) {
                        linkCounts.remove(url)
                        if (let Some(cb) <- exposureCallback) {
                            cb(MarkdownExposureEvent(eventType: "link", visible: false, data: url))
                        }
                    } else {
                        linkCounts[url] = newCount
                    }
                }
            }
            componentUrls.remove(nodeHash)
        }
    }

    /**
     * 清空组件数据（linkCounts + componentUrls + 回调），由 MarkdownComponent 在 aboutToDisappear 时调用
     * 清 exposureCallback：组件销毁后回调闭包滞留静态字段会泄漏页面上下文，且下一组件实例
     * 未配置回调时子组件会向旧闭包持续上报（脏回调）。重建场景由新实例 aboutToAppear 重新
     * setExposureCallback 恢复；若重建后 @Prop 深拷贝丢失回调字段，曝光安全降级关闭（不再上报）。
     */
    public static func clearData(): Unit {
        exposureCallback = None
        linkCounts.clear()
        componentUrls.clear()
        pendingEvaluators.clear()
        docOrders.clear()
        docOrderCounter = 0
        flushScheduled = false
    }

    /**
     * 清空所有数据（含回调+阈值+根 List id）
     * 由页面在aboutToDisappear时调用（非 MarkdownComponent 的 aboutToDisappear）
     */
    public static func clear(): Unit {
        exposureCallback = None
        exposureThreshold = 0.5
        listRootId = ""
        linkCounts.clear()
        componentUrls.clear()
        pendingEvaluators.clear()
        docOrders.clear()
        docOrderCounter = 0
        flushScheduled = false
    }

    /**
     * 递归提取NodeView子树中所有http链接URL（去重）
     * 优化：用HashSet做去重，避免ArrayList.contains的O(K)线性查找（原O(K²)→现O(K)）
     *
     * @param node 节点
     * @return 去重后的http链接URL列表
     */
    public static func extractHttpLinks(node: NodeView): ArrayList<String> {
        let seen = HashSet<String>()
        let urls = ArrayList<String>()
        collectHttpLinks(node, seen, urls)
        return urls
    }

    /**
     * 递归收集http链接URL到urls（用seen去重）
     */
    private static func collectHttpLinks(node: NodeView, seen: HashSet<String>, urls: ArrayList<String>): Unit {
        if (let Some(url) <- node.linkUrl) {
            if (url.startsWith("http://") || url.startsWith("https://")) {
                if (!seen.contains(url)) {
                    seen.add(url)
                    urls.add(url)
                }
            }
        }
        for (child in node.children) {
            collectHttpLinks(child, seen, urls)
        }
    }

    /**
     * 重建文档序表：按根children DFS序给曝光组件节点nodeHash分配递增序号
     * 只记录组件级节点（Paragraph/Heading/IdHeading/TableCell，与三个曝光组件
     * 在各父组件中的分发nodeType严格一致），行内span/link/text节点不入表，避免内存放大
     * 由MarkdownComponent.rebuildIndexes在数据刷新时调用（曝光未启用时跳过，不占内存）
     * DFS序即文档阅读序：段落/标题/表格cell无论嵌套在列表/引用/表格哪一层都按阅读顺序编号
     */
    public static func rebuildDocOrder(children: ArrayList<NodeView>): Unit {
        if (!isExposureEnabled()) {
            return
        }
        docOrders.clear()
        docOrderCounter = 0
        for (child in children) {
            assignDocOrder(child)
        }
    }

    private static func assignDocOrder(node: NodeView): Unit {
        if (node.nodeType == "Paragraph" || node.nodeType == "Heading" ||
            node.nodeType == "IdHeading" || node.nodeType == "TableCell") {
            docOrders[node.nodeHash] = docOrderCounter
            docOrderCounter = docOrderCounter + 1
        }
        for (child in node.children) {
            assignDocOrder(child)
        }
    }

    /**
     * 获取组件文档序
     * 未收录（流式新增/曝光中途开启）时按到达序兜底分配，保证相对顺序稳定
     */
    public static func getDocOrder(nodeHash: Int64): Int64 {
        if (let Some(order) <- docOrders.get(nodeHash)) {
            return order
        }
        let order = docOrderCounter
        docOrderCounter = docOrderCounter + 1
        docOrders[nodeHash] = order
        return order
    }

    /**
     * 全局统一防抖调度曝光评估（替代各组件独立spawn+sleep，消除跨组件完成顺序的线程竞态）
     * 同一nodeHash的连续触发合并为一次；16ms到期后按文档序串行执行全部pending评估，
     * 使跨组件的可见性回调顺序与文档阅读序一致（对齐ArkUI setTimeout(0) FIFO语义）
     *
     * 线程模型：scheduleEvaluate 由 UI 回调（onVisibleAreaChange/onAreaChange，主线程）调用；
     * spawn 线程仅 sleep，launch 回主线程执行 flush —— pendingEvaluators/docOrders 均只在主线程读写
     *
     * @param nodeHash 组件节点hash（合并键）
     * @param evaluator 评估闭包（组件内部自行判断 isAlive/viewportReady 后执行 evaluateExposure）
     */
    public static func scheduleEvaluate(nodeHash: Int64, evaluator: () -> Unit): Unit {
        pendingEvaluators[nodeHash] = evaluator
        if (flushScheduled) {
            return
        }
        flushScheduled = true
        spawn {
            sleep(Duration.millisecond * 16)
            launch {
                flushScheduled = false
                flushPendingEvaluations()
            }
        }
    }

    /**
     * 执行本轮pending曝光评估：按文档序稳定排序后逐个执行
     * 先取出再清空：评估闭包内可能再次scheduleEvaluate（防抖重入）
     * 排序用选择排序（仅依赖ArrayList.add与Array下标读写；可视区组件数量少，O(K²)足够）
     */
    private static func flushPendingEvaluations(): Unit {
        if (pendingEvaluators.size == 0) {
            return
        }
        let entries = ArrayList<(Int64, () -> Unit)>()
        let orders = ArrayList<Int64>()
        for ((hash, evaluator) in pendingEvaluators) {
            entries.add((hash, evaluator))
            // getDocOrder同时为未收录节点（流式新增/曝光中途开启）兜底分配到达序
            orders.add(getDocOrder(hash))
        }
        pendingEvaluators.clear()
        // 按文档序选择排序：每轮取最小order，相同order时取先收集者（保持稳定）
        let count = entries.size
        let picked = Array<Bool>(count, repeat: false)
        let sorted = ArrayList<(Int64, () -> Unit)>()
        for (_ in 0..count) {
            var best: Int64 = -1
            var bestOrder: Int64 = 0
            for (i in 0..count) {
                if (!picked[i] && (best == -1 || orders[i] < bestOrder)) {
                    best = i
                    bestOrder = orders[i]
                }
            }
            picked[best] = true
            sorted.add(entries[best])
        }
        for (entry in sorted) {
            entry[1]()
        }
    }
}
