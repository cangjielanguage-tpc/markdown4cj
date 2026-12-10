package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

// 高度估算统一封装：preMarkwonHeightByNode 内部依赖 Measure.MeasureTextSize/MeasureText
// 做 ArkUI 文本测高——该 API 仅限主线程调用，子线程（spawn）中测量结果无效会导致估算恒为 0，
// 因此此处必须保持主线程同步执行。
// 遗留说明：大数据文件估算（解析+测量）在主线程执行会阻塞加载；若要异步化需将估算器
// 重构为两阶段——"解析+测量请求收集"（纯计算，可进子线程）与"测量求值"（必须主线程
// 批量执行）分离，currentMeasure 调用点遍布树遍历全程，重构前不可简单 spawn 包裹。
public func estimateHeightByNodeAsync(content: String, config: MarkdownConfiguration, heightPlugin: Markdown, componentWidth: Float64, onEstimated: (Float64) -> Unit): Unit {
    onEstimated(preMarkwonHeightByNode(content, config, heightPlugin, componentWidth: componentWidth))
}
