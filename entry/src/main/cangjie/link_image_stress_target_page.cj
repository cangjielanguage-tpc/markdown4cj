package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

/*
 * OOM 泄漏本地验证-链接图片压测目标页（临时验证用页面，验证后整组删除）
 * 复刻 HLT LinkImage02 套件场景：链接图片化配置 + Link_01.md，由驱动页
 * （LinkImageStressTestPage）反复进出本页，观察仓颉堆增长。
 * 验证判据配合 hilog：CANGJIE-RUNTIME 的 "allocated size / release" 行看 GC 回收量与堆地板。
 * 历史探针（MD-LeakProbe 注册表快照等）已随验证完成删除，只保留业务日志与 error 级留痕。
 */
/**
 * 最小子组件对照组（模式 'minchild' 专用，验证后随整组删除）
 * 仅一个 Text + 一个 @State，无 interop、无 worker、无插件——
 * 判别"任意仓颉子组件"是否被框架组件注册钉住：
 * 若该组件也按场景泄漏 → 问题在 CJHybrid/框架组件注册层（提 issue）；
 * 若干净 → 泄漏为 MarkdownComponent 特有路径。
 */
@Component
class MiniChildComponent {
    // 对齐库内子组件模式：@Prop 由父组件显式传入（@Prop 不允许声明时赋默认值）
    @Prop
    var label: String

    public func build() {
        Column {
            Text(this.label)
                .fontSize(18)
        }
        .width(100.percent)
        .justifyContent(FlexAlign.Center)
    }
}

/**
 * F 组：最小子组件 + interopOnSizeChange 同款注册（'mininterop' 模式专用）
 * 复刻 markdown_interop.cj 的注册原语（在 globalThis 全局 Column 类对象上注册闭包），
 * 闭包捕获 1MB 缓冲使"该注册路径是否钉住捕获图"在堆地板上肉眼可见：
 * mininterop 泄漏 ~1MB/轮 → interop 属性注册即持有链（闭包被桥接层累积，无注销路径）；
 * mininterop 干净 → 排除 interop 注册，回查 MarkdownComponent 其余构建路径。
 */
@Component
class MiniInteropComponent {
    @Prop
    var label: String
    // 被闭包捕获的 1MB 载荷（对齐 MarkdownComponent 闭包捕获组件状态的形态）
    var bigBuffer: Array<UInt8> = Array<UInt8>(1048576, repeat: 0)

    public func build() {
        Column {
            Text(this.label)
                .fontSize(18)
        }
        .width(100.percent)
        .justifyContent(FlexAlign.Center)
    }

    protected override func aboutToAppear(): Unit {
        // 复刻 interopOnSizeChange 注册：在全局 Column 类对象上注册捕获 bigBuffer 的闭包
        try {
            let ctx = getCtx()
            let column = ctx.global["Column"].asObject(ctx)
            let cb = ctx.function {
                ctx2: JSContext, callInfo: JSCallInfo =>
                    let touch = bigBuffer[0]
                    bigBuffer[0] = touch
                    ctx2.undefined().toJSValue()
            }
            column.callMethod("onSizeChange", [cb.toJSValue()])
        } catch (e: Exception) {
        }
    }
}

@HybridComponentEntry
@Component
class LinkImageStressTargetPage {
    // A/B/C/D/E 对照模式（驱动页选项卡经 AppStorage/globalThis 传入）：
    // true=渲染 Markdown（主场景），false=纯 Text 空白对照（定位第二持有链）
    @State
    var loadMarkdown: Bool = true
    // 'minchild' 模式：渲染最小自定义子组件（判别任意子组件是否被框架注册钉住）
    @State
    var renderMiniChild: Bool = false
    // 'mininterop' 模式：渲染最小子组件+interopOnSizeChange 同款注册（判别 interop 注册是否持有链）
    @State
    var renderMiniInterop: Bool = false
    @State
    var mdStr: String = ""
    var scroller: Scroller = Scroller()
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    // 复用 link_compare_page.cj 的链接图片化插件链（仓颉同包函数名全局唯一）
    // activePlugin 在 aboutToAppear 按 mode 决定：'minplugin' 换成仅 CorePlugin 的最小链
    var activePlugin: Markdown = setLinkPluginInLinkImage()

    protected override func aboutToAppear(): Unit {
        // 读取驱动页选择的渲染模式（'md'=完整渲染，'empty'=组件但空内容，'minplugin'=最小插件链，
        // 'minchild'=最小自定义子组件，'blank'=不创建组件）
        let mode = getGlobalString("linkImageABMode")
        loadMarkdown = (mode == "md") || (mode == "empty") || (mode == "minplugin")
        renderMiniChild = mode == "minchild"
        renderMiniInterop = mode == "mininterop"
        if (mode == "md") {
            // 链接图片化默认主题（原地修改@State对象，对齐 LinkComparePage 写法）
            setDefaultLinkImageByMarkdownTheme(markdownConfiguration)
            // 写死加载 rawfile 下的链接全覆盖用例（与 HLT LinkImage02 数据源同量级，仅数百字节）
            mdStr = loadRawfileText("ImageCompare/Link/Link_01.md")
        }
        if (mode == "minplugin") {
            // 最小插件链：builder().build() 自动挂 CorePlugin，隔离"插件链对象图"是否为被钉载荷
            activePlugin = Markdown.builder().build()
        }
    }

    protected override func aboutToDisappear(): Unit {
        // 兜底：桥接层卸载链 unloadFunc() 不传 id，宏生成的 removeHybridPage(id) 失效，
        // 页面实例永久留在 CJPageEntry.entries_ 进程级注册表（实测 ~2.5MB/页，GC 0 回收）。
        // 注册 key 即本页面实例的 id()（宏生成 load() 的返回值），销毁时主动移除自己防整页对象图被钉住。
        CJPageEntry.getInstance().removeHybridPage(this.id())
    }

    public func build() {
        Column {
            if (loadMarkdown) {
                // A 组：完整 Markdown 渲染（链接图片化主场景）
                Scroll(this.scroller) {
                    Column {
                        MarkdownComponent(
                            output: mdStr,
                            isInputEnded: true,
                            incrementalAnalysis: false,
                            scroller: scroller,
                            markdownConfiguration: markdownConfiguration,
                            markdownPlugin: activePlugin
                        )
                    }
                    .width(100.percent)
                    .padding(5.0)
                    .backgroundColor(0xFFFFFFFF)
                }
                .scrollable(ScrollDirection.Vertical)
                .align(Alignment.Top)
                .layoutWeight(1)
            } else if (renderMiniChild) {
                // E 组：最小自定义子组件（仅 Text+@Prop，无 interop/worker/插件）
                // 注意：调用必须"干净"（不显式传 parent/不链式布局属性），DSL 才会自动注入
                // parent 与 ObservedProperty 包装（与库内 MarkdownParagraphComponent 调用同款写法）
                MiniChildComponent(label: "最小子组件对照组")
            } else if (renderMiniInterop) {
                // F 组：最小子组件 + interopOnSizeChange 同款注册（闭包捕获 1MB 载荷）
                MiniInteropComponent(label: "最小interop对照组")
            } else {
                // B 组：纯 Text 空白对照（不创建 MarkdownComponent，单独压 CJHybrid 框架层）
                Text("空白对照组（渲染模式=空白Text对照）")
                    .fontSize(20)
                    .width(100.percent)
                    .textAlign(TextAlign.Center)
                    .layoutWeight(1)
            }
        }
        .width(100.percent)
        .layoutWeight(1)
        .backgroundColor(0xFFEAEAEA)
        .justifyContent(FlexAlign.Start)
    }
}
