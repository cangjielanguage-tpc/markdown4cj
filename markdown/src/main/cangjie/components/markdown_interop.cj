package markdown.components

/**
 * JSContext
 */
public var context: ?JSContext = None

let _ = {
    => JSModule.registerModule(
        {
            ctx, exports =>
                context = ctx
                exports
        }
    )
}()

public func getCtx(): JSContext {
    let content = context ?? throw JSInteropNativeError("Component InterOp: get global context failed.")
    return content
}

/**
 * 互操作全局类对象缓存
 * globalThis上的Column/List/Text/Span类对象与组件实例无关，但每次"属性查找+asObject转换"
 * 都是一次跨语言往返。表格场景下每个Cell每轮重渲染都会注册一次onSizeChange，大表格收敛期间
 * 注册上千次，类查找是稳定的固定开销，故按名字缓存（context为应用级单例，缓存与应用同生命周期；
 * 仅UI主线程build路径访问，无需加锁）
 */
let interopGlobalClassCache: HashMap<String, JSObject> = HashMap<String, JSObject>()

func getInteropGlobalClass(name: String): JSObject {
    if (let Some(cached) <- interopGlobalClassCache.get(name)) {
        return cached
    }
    let ctx = getCtx()
    let obj = ctx.global[name].asObject(ctx)
    interopGlobalClassCache.add(name, obj)
    return obj
}

public func jsObjApiCall(obj: JSObject, funcName: String, args: (JSContext) -> Array<JSValue>): Unit {
    try {
        obj.callMethod(funcName, args(getCtx()))
    } catch (e: Exception) {
        throw BusinessException(10000, "Cannot find the ${funcName}")
    }
}

public func jsObjApiCall(obj: JSObject, funcName: String): Unit {
    try {
        obj.callMethod(funcName)
    } catch (e: JSCodeError) {
        throw BusinessException(10000, "Cannot execute the ${funcName} function")
    }
}

public open class InteropObjectBase {
    protected var jsObj: ?JSObject = None
    private let globalThis = getCtx().global

    init() {}

    protected init(obj: JSObject) {
        jsObj = obj
    }

    protected init(objName: JSKeyable) {
        if (!globalThis.hasProperty(objName)) {
            throw IllegalArgumentException("there is no ${objName} in globalThis")
        }
        jsObj = globalThis[objName].asClass().new().asObject()
    }

    protected init(objName: JSKeyable, args: Array<JSValue>) {
        if (!globalThis.hasProperty(objName)) {
            throw IllegalArgumentException("there is no ${objName} in globalThis")
        }
        jsObj = globalThis[objName].asClass().new(args).asObject()
    }

    protected func getObjectName(): String {
        let constructor = jsObj.getOrThrow()["constructor"]
        if (constructor.isUndefined()) {
            "object"
        } else {
            String.fromJSValue(getCtx(), constructor.asObject()["name"])
        }
    }

    protected func callMethod(key: JSKeyable, args: (JSContext) -> Array<JSValue>): JSValue {
        jsObj.getOrThrow().callMethod(key, args(getCtx()))
    }

    protected func callMethod(key: JSKeyable): JSValue {
        jsObj.getOrThrow().callMethod(key)
    }

    protected func getObj(): JSObject {
        jsObj.getOrThrow()
    }

    protected func getProp(key: JSKeyable): JSValue {
        jsObj.getOrThrow()[key]
    }

    protected func setProp(key: JSKeyable, value: JSValue) {
        jsObj.getOrThrow()[key] = value
    }

    protected open func toJSValue(_: JSContext): JSValue {
        jsObj.getOrThrow().toJSValue()
    }

    public static func fromJSValue(_: JSContext, input: JSValue): InteropObjectBase {
        InteropObjectBase(input.asObject())
    }
}

public class CJSizeOptions <: InteropObjectBase {
    public CJSizeOptions(width: Float64, height: Float64) {
        super(getCtx().object())
        setProp("width", width.toJSValue(getCtx()))
        setProp("height", height.toJSValue(getCtx()))
    }

    public prop width: Float64 {
        get() {
            Float64.fromJSValue(getCtx(), getProp("width"))
        }
    }

    public prop height: Float64 {
        get() {
            Float64.fromJSValue(getCtx(), getProp("height"))
        }
    }

    public static func fromJSValue(context: JSContext, input: JSValue): CJSizeOptions {
        let width = Float64.fromJSValue(context, input.getProperty(context, "width"))
        let height = Float64.fromJSValue(context, input.getProperty(context, "height"))
        CJSizeOptions(width, height)
    }
}

public class SelectionMenuOptions {
    public SelectionMenuOptions(
        public let onAppear!: Option<(Int64, Int64) -> Unit> = Option.None,
        public let onDisappear!: Option<() -> Unit> = Option.None,
        public let onMenuShow!: Option<(Int64, Int64) -> Unit> = Option.None,
        public let onMenuHide!: Option<() -> Unit> = Option.None
    ) {}

    func toJSValue(context: JSContext): JSValue {
        let obj = context.object()
        match (onAppear) {
            case Some(callback) =>
                let argFunc = getCtx().function(
                    {
                        context: JSContext, callInfo: JSCallInfo =>
                        let arg0 = Int64.fromJSValue(getCtx(), callInfo[0])
                        let arg1 = Int64.fromJSValue(getCtx(), callInfo[1])
                        let ret = callback(arg0, arg1)
                        ret.toJSValue(context)
                    }
                ).toJSValue()
                obj.setProperty("onAppear", argFunc)
            case None => ()
        }

        match (onDisappear) {
            case Some(callback) =>
                let argFunc = getCtx().function(
                    {
                        context: JSContext, callInfo: JSCallInfo =>
                        let ret = callback()
                        ret.toJSValue(context)
                    }
                ).toJSValue()
                obj.setProperty("onDisappear", argFunc)
            case None => ()
        }

        match (onMenuShow) {
            case Some(callback) =>
                let argFunc = getCtx().function(
                    {
                        context: JSContext, callInfo: JSCallInfo =>
                        let arg0 = Int64.fromJSValue(getCtx(), callInfo[0])
                        let arg1 = Int64.fromJSValue(getCtx(), callInfo[1])
                        let ret = callback(arg0, arg1)
                        ret.toJSValue(context)
                    }
                ).toJSValue()
                obj.setProperty("onMenuShow", argFunc)
            case None => ()
        }

        match (onMenuHide) {
            case Some(callback) =>
                let argFunc = getCtx().function(
                    {
                        context: JSContext, callInfo: JSCallInfo =>
                        let ret = callback()
                        ret.toJSValue(context)
                    }
                ).toJSValue()
                obj.setProperty("onMenuHide", argFunc)
            case None => ()
        }
        return obj.toJSValue()
    }
}

extend Span {
    func interopDecorationStyle(decorationStyle: (TextDecorationType, Color, Int32)): Span {
        try {
            let dType: Float64 = match (decorationStyle[0]) {
                case Underline => 1.0
                case Overline => 2.0
                case LineThrough => 3.0
                case _ => 0.0
            }

            let dColor: UInt32 = decorationStyle[1].toUInt32()
            let colorString: String = dColor.format("08X")

            let dStyle: Float64 = if (decorationStyle[2] < 0 || decorationStyle[2] > 4) {
                0.0 // 负数和超出枚举范围，设置为0
            } else {
                Float64(decorationStyle[2])
            }

            let ctx = getCtx()
            let span = getInteropGlobalClass("Span")

            let decoration = span["decoration"].asFunction(ctx)
            let param: JSObject = ctx.object()
            param["type"] = ctx.number(dType).toJSValue()
            param["color"] = ctx.string("#${colorString}").toJSValue()
            param["style"] = ctx.number(dStyle).toJSValue()
            decoration.call(param.toJSValue())
        } catch (e: Exception) {
        }
        return this
    }
}

/**
 * 组件尺寸变化回调注册表（interopOnSizeChange 泄漏修复中转层）
 * 修复前：注册进 ArkTS 侧 shim 的闭包直接捕获组件状态（componentWidth 等 @State），
 * shim 累积闭包且无注销路径（真机 F 组实测 ~1.94MB/轮被钉，GC 0 回收），页面销毁后整图不可回收。
 * 修复后：shim 闭包只捕获 Int64 id（百字节级，即使桥接层累积也无量级危害），
 * 真实回调存本 Registry，组件 aboutToDisappear 时 unregister（与 MarkdownRefreshRegistry 同款生命周期模式）。
 */
public class MarkdownSizeChangeRegistry {
    private static let map: HashMap<Int64, (Float64, Float64, Float64, Float64) -> Unit> = HashMap<Int64, (Float64, Float64, Float64, Float64) -> Unit>()
    // id 全局自增分配器（组件重建频度下无溢出风险）
    private static var seq: Int64 = 0

    public static func allocateId(): Int64 {
        seq += 1
        return seq
    }

    public static func register(id: Int64, callback: (Float64, Float64, Float64, Float64) -> Unit): Unit {
        map[id] = callback
    }

    public static func unregister(id: Int64): Unit {
        map.remove(id)
    }

    public static func dispatch(id: Int64, oldWidth: Float64, oldHeight: Float64, newWidth: Float64, newHeight: Float64): Unit {
        match (map.get(id)) {
            case Some(cb) => cb(oldWidth, oldHeight, newWidth, newHeight)
            case _ => () // 已注销/未注册（页面销毁后 shim 残余回调触发）：静默丢弃
        }
    }
}

/**
 * 段落选择菜单回调注册表（interopBindSelectionMenu 泄漏修复中转层）
 * 修复前：menu builder 闭包 bind(customSelectionMenu, this) 直接捕获段落组件 this，
 * options 的 onMenuShow/onMenuHide 闭包捕获组件成员（needHideMenu/startDelay），
 * 全部存进 ArkTS 侧 shim 且无注销路径，每段落 3 处注册各钉一份段落对象图。
 * 修复后：shim 闭包与轻量 options 只捕获 Int64 id，真实回调存本 Registry，
 * 段落 aboutToDisappear 时注销（与 MarkdownSizeChangeRegistry 同款生命周期模式）。
 */
public class MenuCallbackEntry {
    var content: Option<() -> Unit> = None // 长按菜单内容 builder
    var onMenuShow: Option<(Int64, Int64) -> Unit> = None // 菜单显示回调（selectionStart/End）
    var onMenuHide: Option<() -> Unit> = None // 菜单隐藏回调
}

public class MarkdownMenuCallbackRegistry {
    private static let map: HashMap<Int64, MenuCallbackEntry> = HashMap<Int64, MenuCallbackEntry>()
    // id 全局自增分配器（TEXT/IMAGE/MIXED 各占一个，段落重建频度下无溢出风险）
    private static var seq: Int64 = 0

    public static func allocateId(): Int64 {
        seq += 1
        return seq
    }

    public static func register(id: Int64, content: () -> Unit): Unit {
        let entry = MenuCallbackEntry()
        entry.content = Some(content)
        map[id] = entry
    }

    public static func registerOnShow(id: Int64, callback: (Int64, Int64) -> Unit): Unit {
        if (let Some(entry) <- map.get(id)) {
            entry.onMenuShow = Some(callback)
        }
    }

    public static func registerOnHide(id: Int64, callback: () -> Unit): Unit {
        if (let Some(entry) <- map.get(id)) {
            entry.onMenuHide = Some(callback)
        }
    }

    public static func unregister(id: Int64): Unit {
        map.remove(id)
    }

    public static func dispatchContent(id: Int64): Unit {
        if (let Some(entry) <- map.get(id)) {
            if (let Some(cb) <- entry.content) {
                cb()
            }
        }
    }

    public static func dispatchShow(id: Int64, start: Int64, end: Int64): Unit {
        if (let Some(entry) <- map.get(id)) {
            if (let Some(cb) <- entry.onMenuShow) {
                cb(start, end)
            }
        }
    }

    public static func dispatchHide(id: Int64): Unit {
        if (let Some(entry) <- map.get(id)) {
            if (let Some(cb) <- entry.onMenuHide) {
                cb()
            }
        }
    }
}

extend Column {
    /**
     * 注册onSizeChange回调（泄漏修复版：真实回调进 MarkdownSizeChangeRegistry，
     * shim 闭包只捕获 Int64 id；回调内仍直读4个Float64，互操作性能特征不变）
     */
    func interopOnSizeChange(id: Int64, callback: (Float64, Float64, Float64, Float64) -> Unit): Column {
        try {
            MarkdownSizeChangeRegistry.register(id, callback)
            let ctx = getCtx()
            let column = getInteropGlobalClass("Column")
            let callBackFunc = ctx.function {
                ctx, callInfo =>
                    let oldWidth = Float64.fromJSValue(ctx, callInfo[0].getProperty(ctx, "width"))
                    let oldHeight = Float64.fromJSValue(ctx, callInfo[0].getProperty(ctx, "height"))
                    let newWidth = Float64.fromJSValue(ctx, callInfo[1].getProperty(ctx, "width"))
                    let newHeight = Float64.fromJSValue(ctx, callInfo[1].getProperty(ctx, "height"))
                    MarkdownSizeChangeRegistry.dispatch(id, oldWidth, oldHeight, newWidth, newHeight)
                    getCtx().undefined().toJSValue()
            }
            column.callMethod("onSizeChange", [callBackFunc.toJSValue()])
        } catch (e: Exception) {
            Hilog.error(1, "MD-Interop", "Column.interopOnSizeChange 注册失败: ${e.message}")
        }
        return this
    }
}

extend List {
    /**
     * 注册onSizeChange回调（泄漏修复版：与 Column.interopOnSizeChange 同构，
     * 真实回调进 MarkdownSizeChangeRegistry，shim 闭包只捕获 Int64 id）
     */
    func interopOnSizeChange(id: Int64, callback: (Float64, Float64, Float64, Float64) -> Unit): List {
        try {
            MarkdownSizeChangeRegistry.register(id, callback)
            let ctx = getCtx()
            let list = getInteropGlobalClass("List")
            let callBackFunc = ctx.function {
                ctx, callInfo =>
                    let oldWidth = Float64.fromJSValue(ctx, callInfo[0].getProperty(ctx, "width"))
                    let oldHeight = Float64.fromJSValue(ctx, callInfo[0].getProperty(ctx, "height"))
                    let newWidth = Float64.fromJSValue(ctx, callInfo[1].getProperty(ctx, "width"))
                    let newHeight = Float64.fromJSValue(ctx, callInfo[1].getProperty(ctx, "height"))
                    MarkdownSizeChangeRegistry.dispatch(id, oldWidth, oldHeight, newWidth, newHeight)
                    getCtx().undefined().toJSValue()
            }
            list.callMethod("onSizeChange", [callBackFunc.toJSValue()])
        } catch (e: Exception) {
            Hilog.error(1, "MD-Interop", "List.interopOnSizeChange 注册失败: ${e.message}")
        }
        return this
    }
}

extend Text {
    func interopSelectedBackgroundColor(color: Color): Text {
        try {
            let dColor: UInt32 = color.toUInt32()
            let colorString: String = dColor.format("08X")

            let ctx = getCtx()
            let text = getInteropGlobalClass("Text")
            text.callMethod("selectedBackgroundColor", [ctx.string("#${colorString}").toJSValue()])
        } catch (e: Exception) {
        }
        return this
    }

    /**
     * 注册选择菜单（泄漏修复版：真实 builder/show/hide 回调进 MarkdownMenuCallbackRegistry，
     * 传给 shim 的闭包与轻量 options 只捕获 Int64 id，不携带组件对象图）
     */
    func interopBindSelectionMenu(
        id: Int64,
        spanType: TextSpanType,
        content: () -> Unit,
        responseType: TextResponseType,
        options!: SelectionMenuOptions = SelectionMenuOptions()
    ): Text {
        try {
            MarkdownMenuCallbackRegistry.register(id, content)
            if (let Some(cb) <- options.onMenuShow) {
                MarkdownMenuCallbackRegistry.registerOnShow(id, cb)
            }
            if (let Some(cb) <- options.onMenuHide) {
                MarkdownMenuCallbackRegistry.registerOnHide(id, cb)
            }
            let argFunc1 = getCtx().function({ context: JSContext, callInfo: JSCallInfo =>
                MarkdownMenuCallbackRegistry.dispatchContent(id)
                getCtx().undefined().toJSValue()
            }).toJSValue()
            let argObject1: JSObject = getCtx().object()
            argObject1["builder"] = argFunc1

            let contextTmp = context.getOrThrow()
            let sType = match (spanType) {
                case TextSpanType.TEXT => 0.toJSValue(contextTmp)
                case TextSpanType.IMAGE => 1.toJSValue(contextTmp)
                case TextSpanType.MIXED => 2.toJSValue(contextTmp)
                case _ => 3.toJSValue(contextTmp)
            }
            let rType = match (responseType) {
                case TextResponseType.RIGHT_CLICK => 0.toJSValue(contextTmp)
                case TextResponseType.LONG_PRESS => 1.toJSValue(contextTmp)
                case TextResponseType.SELECT => 2.toJSValue(contextTmp)
                case _ => 3.toJSValue(contextTmp)
            }

            // 轻量 options：闭包只捕获 id，替代捕获组件成员的原闭包进 shim
            let lightOptions = SelectionMenuOptions(
                onMenuShow: { selectionStart: Int64, selectionEnd: Int64 =>
                    MarkdownMenuCallbackRegistry.dispatchShow(id, selectionStart, selectionEnd)
                },
                onMenuHide: { =>
                    MarkdownMenuCallbackRegistry.dispatchHide(id)
                }
            )
            let textTmp = getInteropGlobalClass("Text")
            jsObjApiCall(textTmp, "bindSelectionMenu", { ctx =>
                [sType, argObject1.toJSValue(), rType, lightOptions.toJSValue(ctx)]
            })
        } catch (e: Exception) {
            Hilog.error(1, "MD-Interop", "interopBindSelectionMenu 注册失败: ${e.message}")
        }
        return this
    }

    /**
     * 注册onSizeChange回调（泄漏修复版：与 Column.interopOnSizeChange 同构，
     * 真实回调进 MarkdownSizeChangeRegistry，shim 闭包只捕获 Int64 id）
     */
    func interopOnSizeChange(id: Int64, callback: (Float64, Float64, Float64, Float64) -> Unit): Text {
        try {
            MarkdownSizeChangeRegistry.register(id, callback)
            let ctx = getCtx()
            let text = getInteropGlobalClass("Text")
            let callBackFunc = ctx.function {
                ctx, callInfo =>
                    let oldWidth = Float64.fromJSValue(ctx, callInfo[0].getProperty(ctx, "width"))
                    let oldHeight = Float64.fromJSValue(ctx, callInfo[0].getProperty(ctx, "height"))
                    let newWidth = Float64.fromJSValue(ctx, callInfo[1].getProperty(ctx, "width"))
                    let newHeight = Float64.fromJSValue(ctx, callInfo[1].getProperty(ctx, "height"))
                    MarkdownSizeChangeRegistry.dispatch(id, oldWidth, oldHeight, newWidth, newHeight)
                    getCtx().undefined().toJSValue()
            }
            text.callMethod("onSizeChange", [callBackFunc.toJSValue()])
        } catch (e: Exception) {
            Hilog.error(1, "MD-Interop", "Text.interopOnSizeChange 注册失败: ${e.message}")
        }
        return this
    }
}

public func getGlobalString(key: String): String {
    try {
        let ctx = getCtx()
        let global = ctx.global
        if (global.hasProperty(key)) {
            return String.fromJSValue(ctx, global[key])
        }
    } catch (e: Exception) {
    }
    return ""
}

public func callGlobalFunc(funcName: String, arg: String): Unit {
    try {
        let ctx = getCtx()
        let global = ctx.global
        if (global.hasProperty(funcName)) {
            let funcObj = global[funcName].asFunction(ctx)
            funcObj.call([ctx.string(arg).toJSValue()])
        }
    } catch (e: Exception) {
    }
}

public func setGlobalString(key: String, value: String): Unit {
    try {
        let ctx = getCtx()
        let global = ctx.global
        global[key] = ctx.string(value).toJSValue()
    } catch (e: Exception) {
    }
}
