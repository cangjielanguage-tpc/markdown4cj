package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

// 高度估算异步执行封装：preMarkwonHeightByNode为同步全量解析，大数据文件秒级耗时，
// 直接在UI线程调用会阻塞加载；统一封装"spawn子线程解析 + launch主线程回写"模式，
// 避免每个用例页复制粘贴同样的异步样板代码。
// 说明：回写时机在launch（主线程）执行，组件销毁后到达的结果仅是普通字段赋值，无副作用。
public func estimateHeightByNodeAsync(content: String, config: MarkdownConfiguration, heightPlugin: Markdown, componentWidth: Float64, onEstimated: (Float64) -> Unit): Unit {
    spawn {
        let estimatedHeight = preMarkwonHeightByNode(content, config, heightPlugin, componentWidth: componentWidth)
        launch {
            onEstimated(estimatedHeight)
        }
    }
}
