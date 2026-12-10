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

extend Column {
    /**
     * 注册onSizeChange回调
     * 回调内直接读4个Float64（不走CJSizeOptions），省去每次回调2个JS临时对象的构造与
     * 额外的互操作往返；globalThis类对象查找走getInteropGlobalClass缓存
     */
    func interopOnSizeChange(callback: (Float64, Float64, Float64, Float64) -> Unit): Column {
        try {
            let ctx = getCtx()
            let column = getInteropGlobalClass("Column")
            let callBackFunc = ctx.function {
                ctx, callInfo =>
                    let oldWidth = Float64.fromJSValue(ctx, callInfo[0].getProperty(ctx, "width"))
                    let oldHeight = Float64.fromJSValue(ctx, callInfo[0].getProperty(ctx, "height"))
                    let newWidth = Float64.fromJSValue(ctx, callInfo[1].getProperty(ctx, "width"))
                    let newHeight = Float64.fromJSValue(ctx, callInfo[1].getProperty(ctx, "height"))
                    callback(oldWidth, oldHeight, newWidth, newHeight).toJSValue(ctx)
            }
            column.callMethod("onSizeChange", [callBackFunc.toJSValue()])
        } catch (e: Exception) {
        }
        return this
    }
}

extend List {
    /**
     * 注册onSizeChange回调（与Column.interopOnSizeChange同构：直读Float64+类查找缓存）
     */
    func interopOnSizeChange(callback: (Float64, Float64, Float64, Float64) -> Unit): List {
        try {
            let ctx = getCtx()
            let list = getInteropGlobalClass("List")
            let callBackFunc = ctx.function {
                ctx, callInfo =>
                    let oldWidth = Float64.fromJSValue(ctx, callInfo[0].getProperty(ctx, "width"))
                    let oldHeight = Float64.fromJSValue(ctx, callInfo[0].getProperty(ctx, "height"))
                    let newWidth = Float64.fromJSValue(ctx, callInfo[1].getProperty(ctx, "width"))
                    let newHeight = Float64.fromJSValue(ctx, callInfo[1].getProperty(ctx, "height"))
                    callback(oldWidth, oldHeight, newWidth, newHeight).toJSValue(ctx)
            }
            list.callMethod("onSizeChange", [callBackFunc.toJSValue()])
        } catch (e: Exception) {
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

    func interopBindSelectionMenu(
        spanType: TextSpanType,
        content: () -> Unit,
        responseType: TextResponseType,
        options!: SelectionMenuOptions = SelectionMenuOptions()
    ): Text {
        try {
            let argFunc1 = getCtx().function({ context: JSContext, callInfo: JSCallInfo =>
                content()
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

            let textTmp = getInteropGlobalClass("Text")
            jsObjApiCall(textTmp, "bindSelectionMenu", { ctx =>
                [sType, argObject1.toJSValue(), rType, options.toJSValue(ctx)]
            })
        } catch (e: Exception) {}
        return this
    }

    /**
     * 注册onSizeChange回调（与Column.interopOnSizeChange同构：直读Float64+类查找缓存）
     */
    func interopOnSizeChange(callback: (Float64, Float64, Float64, Float64) -> Unit): Text {
        try {
            let ctx = getCtx()
            let text = getInteropGlobalClass("Text")
            let callBackFunc = ctx.function {
                ctx, callInfo =>
                    let oldWidth = Float64.fromJSValue(ctx, callInfo[0].getProperty(ctx, "width"))
                    let oldHeight = Float64.fromJSValue(ctx, callInfo[0].getProperty(ctx, "height"))
                    let newWidth = Float64.fromJSValue(ctx, callInfo[1].getProperty(ctx, "width"))
                    let newHeight = Float64.fromJSValue(ctx, callInfo[1].getProperty(ctx, "height"))
                    callback(oldWidth, oldHeight, newWidth, newHeight).toJSValue(ctx)
            }
            text.callMethod("onSizeChange", [callBackFunc.toJSValue()])
        } catch (e: Exception) {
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
