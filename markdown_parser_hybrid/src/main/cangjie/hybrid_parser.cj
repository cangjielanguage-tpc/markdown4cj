package markdown_parser_hybrid

// 仓颉调用 ArkTS 的互操作方法(JS 函数)最多支持 255 个实参, 超过会直接崩溃。
// buildNodes 是变长参数方法, 其单次调用的实参个数必须严格受此约束。
const MAX_BUILD_NODES_ARGS: Int64 = 255

public class HybridParser <: SharedObject & JSInteropType<HybridParser> {
    static init() {
        JSModule.registerClass("HybridParser") {
            context =>
                let clazz = context.clazz(jsConstructor)
                clazz.addMethod("parse", context.function(parse_ArkTS_Interop_Identifier))
                return clazz
        }
    }

    // debug 来自 Options.debug: 开启时把每个节点的 toString() 一并传给 builder(供 printNode 等调试输出),
    // 关闭时传空串。默认关闭, 省掉每个节点一次含文本的完整字符串构造与跨语言拷贝。
    public HybridParser(chunkSize: Int64, let includeSourceSpans: Int64, let debug: Bool, let parser: Markdown,
        let jsNodeTreeBuilder: JSObject) {
        // 参数合法性校验:
        // - 非正值(含 undefined→0)回退默认 200(对齐旧协议实证安全的最大实参数量);
        // - 超过 255 时钳制到 255: 仓颉调用 ArkTS 的互操作方法最多支持 255 个实参, 再多会直接崩溃。
        buildNodesChunkSize = if (chunkSize <= 0) {
            200
        } else if (chunkSize > MAX_BUILD_NODES_ARGS) {
            MAX_BUILD_NODES_ARGS
        } else {
            chunkSize
        }
    }

    // 批量建树单次推送的事件实参上限(事件边界分块, 单事件不拆分), 来自 Options.buildNodesChunkSize。
    // 同时作为单个 postJSTask 内累积的事件实参上限: task 边界跟随包边界, 推送次数可预估。
    let buildNodesChunkSize: Int64

    public static func jsConstructor(context: JSContext, callInfo: JSCallInfo): JSValue {
        JSCurrentJSContext.set(context)
        let opt = callInfo[0].asObject()
        let jsNodeTreeBuilder = opt['jsNodeTreeBuilder'].asObject()
        let includeSourceSpans = Int64.fromJSValue(context, opt['includeSourceSpans'])
        let debug = opt.get('debug', false, context)
        // SourceSpan 归入 debug 选项管理: 只在 debug 开启时才生成并传输, 默认(debug 关闭)整体跳过。
        // 关闭时解析器按 includeSourceSpans=0 建 AST(不做 span 构造), builder 也不会读取/发射 span 事件,
        // 同时省掉解析期每条输入行的 SourceSpan 分配与序列化期每 span 4 个数字的跨语言传输。
        let effectiveSpans = if (debug) { includeSourceSpans } else { 0 }
        // 批量建树分块阈值(可选): 字段未配置时为 undefined/null, 直接回退默认 200;
        // 已配置时才做数值转换(Int64.fromJSValue 不接受 undefined, 需先判空)。
        let chunkSizeValue = opt['buildNodesChunkSize']
        let buildNodesChunkSize = if (chunkSizeValue.isUndefined() || chunkSizeValue.isNull()) {
            200
        } else {
            Int64.fromJSValue(context, chunkSizeValue)
        }
        let builder = Markdown.builder().includeSourceSpans(effectiveSpans)
        if (opt.get('ADPlugin', false, context)) {
            builder.usePlugin(ADPlugin.create())
        }
        if (opt.get('BlockAudioPlugin', false, context)) {
            builder.usePlugin(BlockAudioPlugin.create())
        }
        if (opt.get('BlockVideoPlugin', false, context)) {
            builder.usePlugin(BlockVideoPlugin.create())
        }
        if (opt.get('CodeListPlugin', false, context)) {
            builder.usePlugin(CodeListPlugin.create())
        }
        if (opt.get('HtmlPlugin', false, context)) {
            builder.usePlugin(HtmlPlugin.create())
        }
        if (opt.get('TablePlugin', false, context)) {
            builder.usePlugin(TablePlugin.create())
        }
        if (opt.get('TaskListPlugin', false, context)) {
            builder.usePlugin(TaskListPlugin.create())
        }
        if (opt.get('StrikethroughPlugin', false, context)) {
            builder.usePlugin(StrikethroughPlugin.create())
        }
        if (opt.get('LinkifyPlugin', false, context)) {
            var LinkifyPlugin_regs: Array<String> = if (let Some(jsarray) <- opt.get<JSArrayEx<String>>(
                'LinkifyPlugin_regs', context)) {
                jsarray.toArray()
            } else {
                []
            }
            builder.usePlugin(LinkifyPlugin.create(LinkifyPlugin_regs))
        }
        if (opt.get('LinkViewPlugin', false, context)) {
            builder.usePlugin(LinkViewPlugin.create())
        }
        if (opt.get('LatexMathPluginV2', false, context)) {
            builder.usePlugin(LatexMathPluginV2.create())
        }
        if (opt.get('ImageStylePlugin', false, context)) {
            builder.usePlugin(ImageStylePlugin.create())
        }
        if (opt.get('ImageSlidePlugin', false, context)) {
            builder.usePlugin(ImageSlidePlugin.create())
        }
        if (opt.get('ImageTextMixPlugin', false, context)) {
            builder.usePlugin(ImageTextMixPlugin.create())
        }
        if (opt.get('DescListPlugin', false, context)) {
            builder.usePlugin(DescListPlugin.create())
        }
        if (opt.get('IdHeadingPlugin', false, context)) {
            builder.usePlugin(IdHeadingPlugin.create())
        }
        // setextEnabled 默认 true(保留 setext), 不传或传 true 均不加载插件;
        // 仅显式 false 时加载 CustomHeadingParserPlugin 关闭 setext。
        // 该插件会整体替换 enabledBlockTypes(CorePlugin 默认集去掉 "Heading"),
        // 必须在 CorePlugin 之后注册; Markdown.builder() 已保证 CorePlugin 最先配置。
        if (!opt.get('setextEnabled', true, context)) {
            builder.usePlugin(CustomHeadingParserPlugin(false))
        }
        if (opt.get('FootnotePlugin', false, context)) {
            builder.usePlugin(FootnotePlugin.create())
        }
        if (opt.get('ImageCollectPlugin', false, context)) {
            builder.usePlugin(ImageCollectPlugin.create())
        }
        if (opt.get('SubPlugin', false, context)) {
            builder.usePlugin(SubPlugin.create())
        }
        if (opt.get('SupPlugin', false, context)) {
            builder.usePlugin(SupPlugin.create())
        }
        if (opt.get('EmojiPlugin', false, context)) {
            let EmojiPlugin_light = opt.get('EmojiPlugin_light', false, context)
            builder.usePlugin(EmojiPlugin.create(EmojiPlugin_light))
        }
        if (opt.get('HighlightDelimeterPlugin', false, context)) {
            builder.usePlugin(HighlightDelimeterPlugin.create())
        }
        if (opt.get('WhitelistLooseDelimiterPlugin', false, context)) {
            let jv = opt["WhitelistLooseDelimiterPlugin_DelimiterFilterMode"]
            let mode = if (jv.isUndefined() || jv.isNull()) {
                DelimiterFilterMode.Permissive
            } else if (jv.isString()) {
                match (String.fromJSValue(context, jv)) {
                    case "Strict" => DelimiterFilterMode.Strict
                    case _ => DelimiterFilterMode.Permissive
                }
            } else if (jv.isArray()) {
                DelimiterFilterMode.Selective(JSArrayEx<String>.fromJSValue(context, jv).toArray())
            } else {
                DelimiterFilterMode.Permissive
            }
            builder.usePlugin(WhitelistLooseDelimiterPlugin.create(mode))
        }
        if (opt.get('TocPlugin', false, context)) {
            builder.usePlugin(TocPlugin.create())
        }
        if (opt.get('BlockCustomCardPlugin', false, context)) {
            builder.usePlugin(createCustomCardPlugin(opt, context))
        }
        if (opt.get('NodeIdPlugin', false, context)) {
            builder.usePlugin(NodeIdPlugin.create())
        }

        let parser = builder.build()
        let clazz = HybridParser(buildNodesChunkSize, effectiveSpans, debug, parser, jsNodeTreeBuilder)

        JSCurrentJSContext.unset()
        let thisArg = callInfo.thisArg
        let thisObject = thisArg.asObject(context)
        let jsExternal = context.external(clazz)
        thisObject.attachCJObject(jsExternal)
        return thisObject.toJSValue()
    }

    public func parse(md: String, context: JSContext): JSValue {
        let promise = context.promiseCapability()
        spawn {
            try {
                let doc: Node = parser.toMarkdown(md)
                context.postJSTask {
                    try {
                        // 分片构建: 批量路径在任意节点的事件边界累积实参, 达到 buildNodesChunkSize(一个包)
                        // 即 flush 并让出; 非批量兜底在 Root 第一层子节点结束时让出。
                        // onDone 在构造函数中注入(无异常参数): 构建完成后 resolve undefined;
                        // 构建结果(根节点)由 ArkTS 侧通过 jsNodeTreeBuilder.getRoot() 获取, 异常由本 try/catch 捕获。
                        // createJsNodeBuilder 按 builder 是否提供 buildNodes 选择批量/非批量实现。
                        let nodeBuilder = createJsNodeBuilder(buildNodesChunkSize, includeSourceSpans, debug,
                            jsNodeTreeBuilder, context) {
                            promise.resolve(context.undefined().toJSValue())
                        }
                        nodeBuilder.start(doc)
                    } catch (e: Exception) {
                        promise.reject(context.string(e.toString()).toJSValue())
                        Hilog.error(0, 'hybrid Exception 3.1', getStackTrace(e))
                    }
                }
            } catch (e: Exception) {
                // 解析失败必须 reject Promise: 此前 throw e 使后续 reject 不可达, ArkTS 侧 await 永久挂死。
                context.postJSTask {
                    promise.reject(context.string(e.toString()).toJSValue())
                    Hilog.error(0, 'hybrid Exception 2.1', getStackTrace(e))
                }
            }
        }
        return promise.toJSValue()
    }

    public static func parse_ArkTS_Interop_Identifier(context: JSContext, callInfo: JSCallInfo): JSValue {
        try {
            let thisArg = callInfo.thisArg
            let thisObject = thisArg.asObject(context)
            let jsExternal = thisObject.getAttachInfo() ?? throw Exception("class: get external failed.")
            let clazz = jsExternal.cast<HybridParser>() ?? throw Exception("class: get clazz failed.")

            let arg1754444626731223400 = String.fromJSValue(context, callInfo[0])

            JSCurrentJSContext.set(context)
            let RET = clazz.parse(arg1754444626731223400, context)
            JSCurrentJSContext.unset()
            return RET
        } catch (e: Exception) {
            Hilog.error(0, 'hybrid Exception 1.1', e.toString())
        }
        return context.undefined().toJSValue()
    }

    public func toJSValue(context: JSContext): JSValue {
        let ext = context.external(this)
        let obj = context.object()

        obj["parse"] = context.function(parse_ArkTS_Interop_Identifier).toJSValue()

        obj.attachCJObject(ext)
        obj.toJSValue()
    }

    public static func fromJSValue(context: JSContext, input: JSValue): HybridParser {
        let jsObj = input.asObject(context)
        let jsExt = jsObj.getAttachInfo() ?? throw Exception("class: get external failed.")
        let obj = jsExt.cast<HybridParser>() ?? throw Exception("class: get clazz failed.")
        return obj
    }
    public static func toArkTsType(): String {
        "class"
    }
}

/**
@Interop[ArkTS]
public class HybridParser1{
    public init() {

    }
    public func parse(md:String):String{
        throw Exception()
    }
}
 */
