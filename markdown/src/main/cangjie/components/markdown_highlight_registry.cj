package markdown.components

/**
 * 段落高亮注册表（静态）
 * 用户通过 highlight(nodeHash, color) 高亮指定段落，clearHighlight(nodeHash) 取消高亮，
 * clearAll() 取消所有高亮。
 *
 * 段落组件（MarkdownParagraphComponent / MarkdownHeadingComponent）在 aboutToAppear 时
 * 调用 register 注册监听器，aboutToDisappear 时调用 unregister 注销。
 * 高亮颜色会被缓存，组件销毁后重建（LazyForEach）时自动恢复高亮状态。
 *
 * 用法：
 *   MarkdownHighlightRegistry.highlight(nodeHash, COLOR_FFFFE0B2) // 高亮
 *   MarkdownHighlightRegistry.clearHighlight(nodeHash)             // 取消单条
 *   MarkdownHighlightRegistry.clearAll()                           // 取消全部
 */
public class MarkdownHighlightRegistry {
    static var highlightColors: HashMap<Int64, Color> = HashMap<Int64, Color>()
    static var listeners: HashMap<Int64, (?Color) -> Unit> = HashMap<Int64, (?Color) -> Unit>()
    // hash→注册者身份映射（仅经带owner的register写入的条目有记录），
    // 供unregister(nodeHash, owner)校验"注销者与当前注册者是否同一组件实例"
    static var listenerOwners: HashMap<Int64, Int64> = HashMap<Int64, Int64>()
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

    // 长按前段落默认背景色（配置型，静态中转：核心@Prop配置深拷贝导致实例脱钩，渲染侧从静态读取）
    public static var beforeSelectedBackgroundColor: ?Color = Option<Color>.None
    // 长按选中段落的背景色（配置型，静态中转：核心@Prop配置深拷贝导致实例脱钩，渲染侧从静态读取）
    public static var selectedBackgroundColor: ?Color = Option<Color>.None
    // 全部可高亮段落的nodeHash列表（文档序，静态中转：渲染侧rebuildIndexes经setAllParagraphItems写入，
    // 页面侧getAllParagraphItems读取；@Prop深拷贝导致两侧实例脱钩，必须经静态中转才能回流到页面）
    public static var allParagraphItems: ArrayList<String> = ArrayList<String>()

    /**
     * 注册段落高亮监听器（带owner，Paragraph/Heading等易受同hash跨重建竞争影响的组件专用）：
     * 流式增量下同类型同位置的节点在父结构切换（如ListItem→TaskListItem）时会跨组件重建且nodeHash相同，
     * 新组件先覆盖注册、旧组件销毁时后注销——owner机制使旧组件的注销因身份不匹配而不生效，
     * 避免新组件的高亮监听注册被误删。
     * 若该nodeHash已有缓存的高亮颜色，立即调用listener应用
     *
     * @param nodeHash 段落节点hash
     * @param owner 组件唯一身份id（allocateOwner分配）
     * @param listener 高亮颜色变化监听器 (?Color: None=取消高亮, Some(color)=高亮)
     */
    public static func register(nodeHash: Int64, owner: Int64, listener: (?Color) -> Unit): Unit {
        listeners[nodeHash] = listener
        listenerOwners[nodeHash] = owner
        if (let Some(color) <- highlightColors.get(nodeHash)) {
            listener(Some(color))
        }
    }

    /**
     * 注册段落高亮监听器（旧接口）：见带owner版本注释
     * 若该nodeHash已有缓存的高亮颜色，立即调用listener应用
     *
     * @param nodeHash 段落节点hash
     * @param listener 高亮颜色变化监听器 (?Color: None=取消高亮, Some(color)=高亮)
     */
    public static func register(nodeHash: Int64, listener: (?Color) -> Unit): Unit {
        listeners[nodeHash] = listener
        // 覆盖注册后清掉可能残留的owner记录，防止后续带owner的unregister误匹配删除
        listenerOwners.remove(nodeHash)
        if (let Some(color) <- highlightColors.get(nodeHash)) {
            listener(Some(color))
        }
    }

    /**
     * 注销段落高亮监听器（带owner）：仅当"当前注册者就是自己"时才删除；
     * 身份不匹配说明该nodeHash已被新组件覆盖注册，保留新注册。
     * 不清除缓存的高亮颜色（组件重建时自动恢复）
     *
     * @param nodeHash 段落节点hash
     * @param owner 组件唯一身份id（allocateOwner分配）
     */
    public static func unregister(nodeHash: Int64, owner: Int64): Unit {
        match(listenerOwners.get(nodeHash)) {
            case Some(o) =>
                if (o == owner) {
                    listeners.remove(nodeHash)
                    listenerOwners.remove(nodeHash)
                }
            case _ => () // 条目无owner记录（旧接口注册），带owner的注销不动它
        }
    }

    /**
     * 注销段落高亮监听器（旧接口）：无条件删除。
     * 不清除缓存的高亮颜色（组件重建时自动恢复）
     *
     * @param nodeHash 段落节点hash
     */
    public static func unregister(nodeHash: Int64): Unit {
        listeners.remove(nodeHash)
        listenerOwners.remove(nodeHash)
    }

    /**
     * 高亮指定段落
     *
     * @param nodeHash 段落节点hash
     * @param color 高亮颜色
     */
    public static func highlight(nodeHash: Int64, color: Color): Bool {
        highlightColors[nodeHash] = color
        if (let Some(listener) <- listeners.get(nodeHash)) {
            listener(Some(color))
            return true
        } else {
            return false
        }
    }

    /**
     * 取消指定段落高亮
     *
     * @param nodeHash 段落节点hash
     */
    public static func clearHighlight(nodeHash: Int64): Bool {
        highlightColors.remove(nodeHash)
        if (let Some(listener) <- listeners.get(nodeHash)) {
            listener(Option<Color>.None)
            return true
        } else {
            return false
        }
    }

    /**
     * 取消所有段落高亮
     * 通知所有已注册的监听器取消高亮，保留监听器注册关系
     */
    public static func clearAll(): Unit {
        for ((_, listener) in listeners) {
            listener(Option<Color>.None)
        }
        highlightColors.clear()
    }

    /**
     * 清空所有数据（监听器+高亮颜色+背景色配置+段落列表）
     * 由MarkdownComponent在aboutToDisappear时调用
     */
    public static func clear(): Unit {
        highlightColors.clear()
        listeners.clear()
        listenerOwners.clear()
        beforeSelectedBackgroundColor = Option<Color>.None
        selectedBackgroundColor = Option<Color>.None
        allParagraphItems.clear()
    }
}
