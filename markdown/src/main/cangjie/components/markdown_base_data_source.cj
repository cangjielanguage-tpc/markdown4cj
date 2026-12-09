package markdown.components

/**
 * 基础DataSource
 */
public open class MarkdownBaseDataSource<T> <: IDataSource<T> {
    public MarkdownBaseDataSource(let data_: ArrayList<T>) {}

    public var listener: ?DataChangeListener = None

    /**
     * 获得数据总数。
     *
     * @return 数据总数
     */
    public override func totalCount(): Int {
        return data_.size
    }

    /**
     * 获取索引值index对应的数据
     *
     * @param index 索引值
     * @return 数据
     */
    public override func getData(index: Int): T {
        return data_[index]
    }

    /**
     * 获取所有的数据
     *
     * @return 所有的数据
     */
    public func getAllData(): ArrayList<T> {
        return data_
    }

    /**
     * 注册数据改变的监听器
     *
     * @param listener 监听器
     */
    public override func onRegisterDataChangeListener(listener: DataChangeListener): Unit {
        this.listener = listener
    }

    /**
     * 注销数据改变的监听器。
     *
     * @param _ 监听器
     */
    public override func onUnregisterDataChangeListener(_: DataChangeListener): Unit {
        this.listener = None
    }

    /**
     * 通知组件重新加载所有数据。
     */
    public func notifyChange(): Unit {
        this.listener?.onDataReloaded()
    }

    /**
     * 通知组件index的位置有数据添加。
     *
     * @param index 位置
     */
    public func notifyDataAddChange(index: Int): Unit {
        this.listener?.onDataAdd(index)
    }

    /**
     * 通知组件删除index位置的数据并刷新LazyForEach的展示内容。
     *
     * @param index 位置
     */
    public func notifyDataDeleteChange(index: Int): Unit {
        this.listener?.onDataDelete(index)
    }

    /**
     * 通知组件index的位置有数据有变化。
     *
     * @param index 位置
     */
    public func notifyDataChange(index: Int): Unit {
        this.listener?.onDataChange(index)
    }

    /**
     * 通知组件数据有移动。
     *
     * @param fromIdx 数据移动起始位置。
     * @param toIdx 数据移动目标位置。
     */
    public func notifyDataMoveChange(fromIdx: Int64, toIdx: Int64): Unit {
        this.listener?.onDataMove(fromIdx, toIdx)
    }

    /**
     * 在列表最后添加ArrayList列表
     *
     * @param datas 列表
     */
    public func addDatas(datas: ArrayList<T>): Unit {
        for (item in datas) {
            addData(item)
        }
    }

    /**
     * 在列表最后添加Array列表
     *
     * @param datas 列表
     */
    public func addDatas(datas: Array<T>): Unit {
        for (item in datas) {
            addData(item)
        }
    }

    /**
     * 在列表最后添加一条数据
     *
     * @param data 一条数据
     */
    public func addData(data: T): Unit {
        let index = totalCount()
        data_.add(data)
        notifyDataAddChange(index)
    }

    /**
     * 删除一条数据
     *
     * @param index 一条数据
     */
    public func deleteData(index: Int): Unit {
        data_.remove(at: index)
        notifyDataDeleteChange(index)
    }

    /**
     * 删除一条数据,并刷新页面
     *
     * @param index 一条数据
     */
    public func removeData(index: Int): Unit {
        data_.remove(at: index)
    }

    /**
     * 在index位置更新数据,并刷新页面
     *
     * @param index 位置
     * @param data 一条数据
     */
    public func replaceData(index: Int, data: T): Unit {
        data_[index] = data
        notifyDataChange(index)
    }

    /**
     * 在index位置更新数据
     *
     * @param index 位置
     * @param data 一条数据
     */
    public func update(index: Int, data: T): Unit {
        data_[index] = data
    }

    /**
     * 清空数据
     */
    public func clear(): Unit {
        data_.clear()
        notifyChange()
    }
}


public open class MarkdownBaseListDataSource<T> <: IDataSource<T> {
    public MarkdownBaseListDataSource(let data_: ObservedArrayList<T>) {}

    public var listener: ?DataChangeListener = None

    /**
     * 获得数据总数。
     *
     * @return 数据总数
     */
    public override func totalCount(): Int {
        return data_.size
    }

    /**
     * 获取索引值index对应的数据
     *
     * @param index 索引值
     * @return 数据
     */
    public override func getData(index: Int): T {
        return data_[index]
    }

    /**
     * 获取所有的数据
     *
     * @return 所有的数据
     */
    public func getAllData(): ObservedArrayList<T> {
        return data_
    }

    /**
     * 注册数据改变的监听器
     *
     * @param listener 监听器
     */
    public override func onRegisterDataChangeListener(listener: DataChangeListener): Unit {
        this.listener = listener
    }

    /**
     * 注销数据改变的监听器。
     *
     * @param _ 监听器
     */
    public override func onUnregisterDataChangeListener(_: DataChangeListener): Unit {
        this.listener = None
    }

    /**
     * 通知组件重新加载所有数据。
     */
    public func notifyChange(): Unit {
        this.listener?.onDataReloaded()
    }

    /**
     * 通知组件index的位置有数据添加。
     *
     * @param index 位置
     */
    public func notifyDataAddChange(index: Int): Unit {
        this.listener?.onDataAdd(index)
    }

    /**
     * 通知组件删除index位置的数据并刷新LazyForEach的展示内容。
     *
     * @param index 位置
     */
    public func notifyDataDeleteChange(index: Int): Unit {
        this.listener?.onDataDelete(index)
    }

    /**
     * 通知组件index的位置有数据有变化。
     *
     * @param index 位置
     */
    public func notifyDataChange(index: Int): Unit {
        this.listener?.onDataChange(index)
    }

    /**
     * 通知组件数据有移动。
     *
     * @param fromIdx 数据移动起始位置。
     * @param toIdx 数据移动目标位置。
     */
    public func notifyDataMoveChange(fromIdx: Int64, toIdx: Int64): Unit {
        this.listener?.onDataMove(fromIdx, toIdx)
    }

    /**
     * 在列表最后添加ArrayList列表
     *
     * @param datas 列表
     */
    public func addDatas(datas: ObservedArrayList<T>): Unit {
        for (i in 0..datas.size) {
            addData(datas[i])
        }
    }

    /**
     * 在列表最后添加ArrayList列表
     *
     * @param datas 列表
     */
    public func addDatas(datas: ArrayList<T>): Unit {
        for (item in datas) {
            addData(item)
        }
    }

    /**
     * 在列表最后添加Array列表
     *
     * @param datas 列表
     */
    public func addDatas(datas: Array<T>): Unit {
        for (item in datas) {
            addData(item)
        }
    }

    /**
     * 在列表最后添加一条数据
     *
     * @param data 一条数据
     */
    public func addData(data: T): Unit {
        let index = totalCount()
        data_.append(data)
        notifyDataAddChange(index)
    }

    /**
     * 删除一条数据
     *
     * @param index 一条数据
     */
    public func deleteData(index: Int): Unit {
        data_.remove(index)
        notifyDataDeleteChange(index)
    }

    /**
     * 在index位置更新数据,并刷新页面
     *
     * @param index 位置
     * @param data 一条数据
     */
    public func replaceData(index: Int, data: T): Unit {
        data_[index] = data
        notifyDataChange(index)
    }

    /**
     * 清空数据
     */
    public func clear(): Unit {
        data_.clear()
        notifyChange()
    }
}


/**
 * 组件刷新注册表
 * @Watch在LazyForEach的updateWithValueParams中不触发，
 * 通过此注册表直接调用组件的refreshXxxData(newNodeView)就地更新，
 * 避免组件重建导致的UI闪屏。
 * 每个组件在aboutToAppear中注册，aboutToDisappear中注销。
 */
public class MarkdownRefreshRegistry {
    private static let map: HashMap<Int64, (NodeView) -> Unit> = HashMap<Int64, (NodeView) -> Unit>()
    // hash→注册者身份映射（仅经带owner的register写入的条目有记录），
    // 供unregister(hash, owner)校验"注销者与当前注册者是否同一组件实例"
    private static let ownerMap: HashMap<Int64, Int64> = HashMap<Int64, Int64>()
    // owner身份全局自增分配器（Int64自增，组件重建频度下无溢出风险）
    private static var ownerSeq: Int64 = 0

    /**
     * 分配组件唯一owner身份：组件在aboutToAppear时调用一次并保存，
     * 后续register/unregister传同一id，使unregister能区分"删除者是否为当前注册者"
     */
    public static func allocateOwner(): Int64 {
        ownerSeq += 1
        return ownerSeq
    }

    /**
     * 带owner注册（Paragraph/Heading等易受同hash跨重建竞争影响的组件专用）：
     * 流式增量下同类型同位置的节点在父结构切换（如ListItem→TaskListItem）时会跨组件重建且nodeHash相同，
     * 新组件先覆盖注册、旧组件销毁时后注销——若注销不校验身份，会把新组件的注册误删，
     * 后续帧Registry.refresh全部未命中（静默丢弃），组件内容永久残留中间态。
     * owner机制使旧组件的注销因身份不匹配而不生效，新组件的回调注册得以保留。
     */
    public static func register(hash: Int64, owner: Int64, callback: (NodeView) -> Unit): Unit {
        map[hash] = callback
        ownerMap[hash] = owner
    }

    /**
     * 无owner注册（旧接口）：ListItem/List/Quote/Table等容器组件，
     * 其结构切换必然改变nodeHash，不存在同hash跨重建竞争，沿用旧接口即可；
     * 覆盖注册后须清掉可能残留的owner记录，防止后续带owner的unregister误匹配删除
     */
    public static func register(hash: Int64, callback: (NodeView) -> Unit): Unit {
        map[hash] = callback
        ownerMap.remove(hash)
    }

    /**
     * 带owner注销：仅当"当前注册者就是自己"时才删除；
     * 身份不匹配说明该hash已被新组件覆盖注册，保留新注册
     */
    public static func unregister(hash: Int64, owner: Int64): Unit {
        match(ownerMap.get(hash)) {
            case Some(o) =>
                if (o == owner) {
                    map.remove(hash)
                    ownerMap.remove(hash)
                }
            case _ => () // 条目无owner记录（旧接口注册），带owner的注销不动它
        }
    }

    /**
     * 无owner注销（旧接口）：无条件删除
     */
    public static func unregister(hash: Int64): Unit {
        map.remove(hash)
        ownerMap.remove(hash)
    }

    public static func refresh(hash: Int64, nodeView: NodeView): Unit {
        match(map.get(hash)) {
            case Some(cb) => cb(nodeView)
            case _ => () // 未命中静默丢弃：组件未创建或已销毁，无可送达的刷新
        }
    }

    public static func clear(): Unit {
        map.clear()
        ownerMap.clear()
    }
}


/**
 * NodeView子树内容比对：递归对比nodeHash/contentHash/children数量，
 * 判断两棵NodeView子树内容是否完全一致（true=完全一致）。
 *
 * 对齐ArkTS参考实现（MarkdownDataSource.ets）的防御口径——其注释明确
 * "不同对象一律copyDataFrom（不信任isBlockStable，避免parser未更新hash时漏更新）"：
 * parser对容器节点（BulletList/TaskListItem等）的hash可能不随子树内容变化而更新；
 * ArkTS靠@Observed检测就地修改兜底，仓颉无该机制却信任hash判等，
 * 导致容器内部内容变化（如任务列表项内行内公式从未闭合的中间态文本"(a+b"
 * 收敛为完整终态图片）时，根级与列表项两级hash判等全部通过，
 * 整条刷新链静默跳过，中间态永久残留。本函数补齐hash不可信场景下的漏更新检出。
 *
 * 深度安全：nodeToNodeView已有递归深度防护，NodeView树深度有界，递归比对不会栈溢出。
 * 性能：仅在nodeHash/contentHash判等后才进入子树遍历（hash不同时走既有分支，不触发遍历）；
 * 真未变化的子树遍历成本远小于一次组件重建/闪屏。
 */
func isNodeViewSubtreeUnchanged(oldNode: NodeView, newNode: NodeView): Bool {
    if (oldNode.nodeHash != newNode.nodeHash || oldNode.contentHash != newNode.contentHash) {
        return false
    }
    let oldChildren = oldNode.children
    let newChildren = newNode.children
    if (oldChildren.size != newChildren.size) {
        return false
    }
    for (i in 0..oldChildren.size) {
        if (!isNodeViewSubtreeUnchanged(oldChildren[i], newChildren[i])) {
            return false
        }
    }
    return true
}


/**
 * NodeView DataSource
 */
public class NodeViewDataSource <: MarkdownBaseDataSource<NodeView> {
    public NodeViewDataSource(let data: ArrayList<NodeView>) {
        super(data)
    }

    /**
     * 流式增量更新：逐个对比新旧数据的nodeHash/contentHash，两者判等时再递归比对子树内容
     * - nodeHash变化：replaceData→notifyDataChange→框架重建组件
     * - contentHash变化（nodeHash不变）或子树内容变化：通过MarkdownRefreshRegistry直接调用
     *   组件refreshXxxData(newNodeView)就地更新，不触发框架重建（避免闪屏）；
     *   例外：LatexMathBlock走replaceData→框架重估key重建item（见循环内注释）
     * - 子树比对兜底：parser对容器节点的hash可能不随子树内容变化（对齐ArkTS"不信任hash"口径），
     *   详见isNodeViewSubtreeUnchanged注释
     * - 新增节点：addData→框架创建新组件
     * - 删除节点：deleteData→框架销毁组件
     *
     * @param newData 解析后的新数据列表
     */
    public func smartUpdateDataArray(newData: ArrayList<NodeView>): Unit {
        let existingLen = data_.size
        if (existingLen == 0) {
            for (item in newData) {
                addData(item)
            }
            return
        }
        let newLen = newData.size
        let minLen = if (existingLen < newLen) { existingLen } else { newLen }
        for (i in 0..minLen) {
            let oldNode = data_[i]
            let newNode = newData[i]
            if (oldNode.nodeHash != newNode.nodeHash) {
                // nodeHash变化 → 框架重建组件
                // 图片节点：同URL时保留旧节点的尺寸缓存（对齐ArkUI oldImageSizes保留逻辑）
                carryOverImageSizeCache(oldNode, newNode)
                replaceData(i, newNode)
            } else if (oldNode.contentHash != newNode.contentHash || !isNodeViewSubtreeUnchanged(oldNode, newNode)) {
                // 图片节点：同URL时保留旧节点的尺寸缓存
                carryOverImageSizeCache(oldNode, newNode)
                if (newNode.nodeType == "LatexMathBlock") {
                    // 公式块：根级/列表/引用分支的keyGenerator已编码contentHash，
                    // 且未闭合块走Text分支无注册组件可承接Registry.refresh（未命中静默丢弃），
                    // 故必须走replaceData→notifyDataChange→框架重估key重建item（对齐ArkUI口径），
                    // 公式文本流式变化才能推动渲染从中间态收敛到终态
                    replaceData(i, newNode)
                } else {
                    // 其余节点：就地更新，不触发框架重建（避免闪屏）
                    data_[i] = newNode
                    MarkdownRefreshRegistry.refresh(newNode.nodeHash, newNode)
                }
            }
        }
        // 新增部分
        if (newLen > existingLen) {
            for (i in existingLen..newLen) {
                addData(newData[i])
            }
        } else if (existingLen > newLen) {
            // 删除多余部分（从后往前删，避免索引移位）
            for (i in existingLen - 1..=newLen : -1) {
                deleteData(i)
            }
        }
    }
}

/**
 * Node DataSource
 */
public class NodeDataSource <: MarkdownBaseDataSource<CommonmarkNode> {
    public NodeDataSource(let data: ArrayList<CommonmarkNode>) {
        super(data)
    }
}

/**
 * String DataSource
 */
public class StringDataSource <: MarkdownBaseDataSource<String> {
    public StringDataSource(let data: ArrayList<String>) {
        super(data)
    }
}

/**
 * Int64 DataSource
 */
public class Int64DataSource <: MarkdownBaseDataSource<Int64> {
    public Int64DataSource(let data: ArrayList<Int64>) {
        super(data)
    }
}
