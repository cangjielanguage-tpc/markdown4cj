package markdown_hybrid

var arkImgPreprocessFunc: ?(String) -> ?Array<Byte> = None

class cbRet {
    var value: ?Array<UInt8> = None
    var sem: Semaphore = Semaphore(1)
}

public func registerImgPreprocessCallback(context: JSContext, callInfo: JSCallInfo): JSValue {
    if (callInfo[0].typeof() == JSType.UNDEFINED) {
        arkImgPreprocessFunc = None
        return context.undefined().toJSValue()
    }
    let arktsCB = callInfo[0].asFunction(context)
    if (let Some(c) <- ctx) {
        arkImgPreprocessFunc = {
            url =>
                let ret: cbRet = cbRet()
                ret.sem.acquire()
                c.postJSTask {
                    context.newScope() {
                        try {
                            let _url = url.toJSValue(context)
                            let _ret = arktsCB.call([_url]).asPromise()
                            let onFulfilled = context.function {
                                context, callInfo =>
                                    let bufferValue = Option<Array<Byte>>.fromJSValue(context, callInfo[0])
                                    if (let Some(v) <- bufferValue) {
                                        ret.value = v
                                    }
                                    ret.sem.release()
                                    context.undefined().toJSValue()
                            }
                            // 回调返回 rejected Promise 时也要释放信号量，否则主线程会永久阻塞在 acquire
                            let onRejected = context.function {
                                context, callInfo =>
                                    ret.sem.release()
                                    context.undefined().toJSValue()
                            }
                            _ret.then(onFulfilled, onRejected: onRejected)
                        } catch (e: Exception) {
                            // 回调抛异常或返回值不是 Promise 时释放信号量，避免死锁
                            ret.sem.release()
                        }
                    }
                }
                ret.sem.acquire()
                let retValue = ret.value
                ret.sem.release()
                retValue
        }
    } else {
        arkImgPreprocessFunc = None
    }
    context.undefined().toJSValue()
}

class latexStrCbRet {
    var value: String = ""
    var sem: Semaphore = Semaphore(1)
}

/**
 * 包装 ArkTS 侧数学公式字符串预处理回调
 *
 * 纯仓颉库在 spawn 后台线程中调用 latexStrCallback，而 ArkTS 回调持有的 JS 引用只能在
 * ArkTS 线程访问（跨线程会抛 Thread mismatch 异常，被渲染层 catch 吞掉后导致公式图片生成失败）。
 * 这里通过 postJSTask 把调用切回 ArkTS 线程，并用信号量同步等待返回结果；回调异常或任务提交失败时
 * 回退为公式原文，保证调用线程不会永久阻塞。
 *
 * @param arktsCB ArkTS 侧传入的回调包装
 * @return 可在后台线程安全调用的仓颉回调
 */
func wrapLatexStrCallback(arktsCB: (String) -> String): (String) -> String {
    if (let Some(context) <- ctx) {
        let wrapped: (String) -> String = {
            formula =>
                let ret: latexStrCbRet = latexStrCbRet()
                ret.value = formula // 兜底：回调未执行或异常时返回公式原文
                ret.sem.acquire()
                try {
                    context.postJSTask {
                        try {
                            context.newScope() {
                                ret.value = arktsCB(formula)
                            }
                        } catch (e: Exception) {
                            // 回调异常时保持公式原文兜底值
                        } finally {
                            // 无论回调正常或异常都必须释放信号量，避免调用线程永久阻塞
                            ret.sem.release()
                        }
                    }
                } catch (e: Exception) {
                    // 任务提交失败时释放信号量，避免调用线程死锁
                    ret.sem.release()
                }
                ret.sem.acquire()
                let retValue = ret.value
                ret.sem.release()
                retValue
        }
        return wrapped
    }
    return arktsCB
}

/**
 * 获取加载仓颉页面互操作函数
 *
 * @param runtime JSContext
 * @param callInfo 接口数据
 * @return JSValue 返回更新函数
 */
public func getLoadCJPage(ctx: JSContext, callInfo: JSCallInfo): JSValue {
    let mdStr: String = callInfo[0].asString().toString()
    let isInputEnded: Bool = callInfo[1].asBoolean().toBool()
    let incrementalAnalysis: Bool = callInfo[2].asBoolean().toBool()
    var cfg: ?CJMarkdownConfig = None
    if (callInfo[3].typeof() != JSType.UNDEFINED) {
        let cfgObj: JSObject = callInfo[3].asObject(ctx)
        let cfgExt: Option<JSExternal> = cfgObj.getAttachInfo()
        if (let Some(v) <- cfgExt) {
            cfg = v.cast<CJMarkdownConfig>()
        }
    }
    var plugin: ?CJMarkdownPlugin = None
    if (callInfo[4].typeof() != JSType.UNDEFINED) {
        let cfgObj: JSObject = callInfo[4].asObject(ctx)
        let cfgExt: Option<JSExternal> = cfgObj.getAttachInfo()
        if (let Some(v) <- cfgExt) {
            plugin = v.cast<CJMarkdownPlugin>()
        }
    }
    var listScroller: ?CJMarkdownScroller = None
    if (callInfo[5].typeof() != JSType.UNDEFINED) {
        let scrollerObj: JSObject = callInfo[5].asObject()
        let scrollerExt: Option<JSExternal> = scrollerObj.getAttachInfo()
        if (let Some(v) <- scrollerExt) {
            listScroller = v.cast<CJMarkdownScroller>()
        }
    }
    let elementId = ViewStackProcessor.AllocateNewElmetIdForNextComponent()
    ViewStackProcessor.StartGetAccessRecordingFor(elementId)
    let comp = CJMarkdownComponent(
        Option<CustomView>.None,
        mdStr: ObservedProperty<String>("", mdStr),
        isInputEnded: ObservedProperty<Bool>("", isInputEnded),
        incrementalAnalysis: ObservedProperty<Bool>("", incrementalAnalysis),
        cfg: ObservedProperty<Option<CJMarkdownConfig>>("", cfg),
        plugin: ObservedProperty<Option<CJMarkdownPlugin>>("", plugin),
        listScroller: ObservedProperty<Option<CJMarkdownScroller>>("", listScroller)
    )
    CustomView.create(comp)
    ViewStackProcessor.StopGetAccessRecording()
    return ctx.function(
            {
                ctx1: JSContext, callInfo1: JSCallInfo =>
                    let mdStr = String.fromJSValue(ctx1, callInfo1[0])
                    let isInputEnded = Bool.fromJSValue(ctx1, callInfo1[1])
                    let incrementalAnalysis = Bool.fromJSValue(ctx1, callInfo1[2])
                    comp.updateMarkDown(mdStr, isInputEnded, incrementalAnalysis)
                    return ctx1.undefined().toJSValue()
            }
        ).toJSValue()
}

var codeFullScreenIcon: ?AppResource = None
var codeCopyIcon: ?AppResource = None
var audioIcon: ?AppResource = None
var videoImage: ?AppResource = None
var playCircleFillIcon: ?AppResource = None
var bannerImage: ?AppResource = None
var imageResource: ?AppResource = None
var videoReleaseImage: ?AppResource = None
var videoDownloadImage: ?AppResource = None
var imageDownloadImage: ?AppResource = None
var tableHeadCopyIcon: ?AppResource = None

public func getCJResource(ctx: JSContext, callInfo: JSCallInfo): JSValue {
    if (callInfo[0].typeof() != JSType.UNDEFINED) {
        codeFullScreenIcon = arktsRes2CJResource(ctx, callInfo[0])
    } else {
        codeFullScreenIcon = None
    }
    if (callInfo[1].typeof() != JSType.UNDEFINED) {
        codeCopyIcon = arktsRes2CJResource(ctx, callInfo[1])
    } else {
        codeCopyIcon = None
    }
    if (callInfo[2].typeof() != JSType.UNDEFINED) {
        audioIcon = arktsRes2CJResource(ctx, callInfo[2])
    } else {
        audioIcon = None
    }
    if (callInfo[3].typeof() != JSType.UNDEFINED) {
        videoImage = arktsRes2CJResource(ctx, callInfo[3])
    } else {
        videoImage = None
    }
    if (callInfo[4].typeof() != JSType.UNDEFINED) {
        playCircleFillIcon = arktsRes2CJResource(ctx, callInfo[4])
    } else {
        playCircleFillIcon = None
    }
    if (callInfo[5].typeof() != JSType.UNDEFINED) {
        bannerImage = arktsRes2CJResource(ctx, callInfo[5])
    } else {
        bannerImage = None
    }
    if (callInfo[6].typeof() != JSType.UNDEFINED) {
        imageResource = arktsRes2CJResource(ctx, callInfo[6])
    } else {
        imageResource = None
    }
    if (callInfo[7].typeof() != JSType.UNDEFINED) {
        videoReleaseImage = arktsRes2CJResource(ctx, callInfo[7])
    } else {
        videoReleaseImage = None
    }
    if (callInfo[8].typeof() != JSType.UNDEFINED) {
        videoDownloadImage = arktsRes2CJResource(ctx, callInfo[8])
    } else {
        videoDownloadImage = None
    }
    if (callInfo[9].typeof() != JSType.UNDEFINED) {
        imageDownloadImage = arktsRes2CJResource(ctx, callInfo[9])
    } else {
        imageDownloadImage = None
    }
    if (callInfo[10].typeof() != JSType.UNDEFINED) {
        tableHeadCopyIcon = arktsRes2CJResource(ctx, callInfo[10])
    } else {
        tableHeadCopyIcon = None
    }
    return ctx.undefined().toJSValue()
}

func arktsRes2CJResource(ctx: JSContext, value: JSValue): AppResource {
    let obj = value.asObject()
    AppResource(
        String.fromJSValue(ctx, obj["bundleName"]),
        String.fromJSValue(ctx, obj["moduleName"]),
        Int32.fromJSValue(ctx, obj["id"]),
        params: [],
        resType: Int32.fromJSValue(ctx, obj["type"]),
    )
}

/**
 * 互操作透明颜色处理
 *
 * @param value 颜色值
 * @return Color Color对象
 *
 */
func transColorForTransparent(value: UInt32): Color {
    if (value >> 24 == 0) {
        Color.TRANSPARENT
    } else {
        Color(value)
    }
}

/**
 * 将Int64转换为FontStyle
 *
 * @param style 字体样式代码
 * @return FontStyle枚举值
 */
func convertFontStyle(style: Int64): FontStyle {
    match (style) {
        case 0 => FontStyle.Normal
        case 1 => FontStyle.Italic
        case _ => FontStyle.Normal
    }
}

/**
 * 将Int64转换为FontWeight
 *
 * @param weight 字体粗细代码
 * @return FontWeight枚举值
 */
func convertFontWeight(weight: Int64): FontWeight {
    match (weight) {
        case 0 => FontWeight.Lighter
        case 1 => FontWeight.Normal
        case 2 => FontWeight.Regular
        case 3 => FontWeight.Medium
        case 4 => FontWeight.Bold
        case 5 => FontWeight.Bolder
        case 100 => FontWeight.W100
        case 200 => FontWeight.W200
        case 300 => FontWeight.W300
        case 400 => FontWeight.W400
        case 500 => FontWeight.W500
        case 600 => FontWeight.W600
        case 700 => FontWeight.W700
        case 800 => FontWeight.W800
        case 900 => FontWeight.W900
        case _ => FontWeight.Normal
    }
}

/**
 * 将Int64转换为BorderStyle（ArkUI运行时BorderStyle枚举数值 -> 仓颉BorderStyle）
 *
 * 注意：ArkUI运行时实际数值为 Solid=0、Dashed=1、Dotted=2（与d.ts声明顺序 Dotted/Dashed/Solid 不一致，以运行时为准）
 *
 * @param style 边框样式代码（ETS侧 BorderStyle 枚举数值）
 * @return BorderStyle枚举值，未识别的值回退为 BorderStyle.Solid
 */
func convertBorderStyle(style: Int64): BorderStyle {
    match (style) {
        case 0 => BorderStyle.Solid
        case 1 => BorderStyle.Dashed
        case 2 => BorderStyle.Dotted
        case _ => BorderStyle.Solid
    }
}

/**
 * 将Int64转换为LineCapStyle
 *
 * @param style 分割线端点样式
 * @return LineCapStyle枚举值
 */
func convertLineCapStyle(style: Int64): LineCapStyle {
    match (style) {
        case 0 => LineCapStyle.Butt
        case 1 => LineCapStyle.Round
        case 2 => LineCapStyle.Square
        case _ => LineCapStyle.Butt
    }
}

/**
 * 将Int64转换为TextDecorationType
 *
 * @param decorationType 文本装饰线类型
 * @return TextDecorationType枚举值
 */
func convertTextDecorationType(decorationType: Int64): TextDecorationType {
    match (decorationType) {
        // 序数与 ArkTS declare enum TextDecorationType 一致：None=0、Underline=1、Overline=2、LineThrough=3
        case 0 => TextDecorationType.None // 无装饰线
        case 1 => TextDecorationType.Underline // 下划线
        case 2 => TextDecorationType.Overline // 上划线
        case 3 => TextDecorationType.LineThrough // 中划线（删除线）
        case _ => TextDecorationType.None // 默认无装饰线
    }
}

/**
 * 将Int64转换为CheckBoxShape
 *
 * @param style 多选框形状
 * @return CheckBoxShape枚举值
 */
func convertCheckBoxShape(style: Int64): CheckBoxShape {
    match (style) {
        case 0 => CheckBoxShape.CIRCLE
        case 1 => CheckBoxShape.ROUNDED_SQUARE
        case _ => CheckBoxShape.ROUNDED_SQUARE
    }
}

/**
 * 将Int64转换为BarState
 *
 * @param style 滚动条状态
 * @return BarState枚举值
 */
func convertBarState(style: Int64): BarState {
    match (style) {
        case 0 => BarState.Off
        case 1 => BarState.Auto
        case 2 => BarState.On
        case _ => BarState.Off
    }
}

/**
 * 将Int64转换为ImageFit（ArkUI运行时ImageFit枚举数值 -> 仓颉ImageFit）
 *
 * 注意：ArkUI的ImageFit运行时数值并非d.ts中的声明顺序，官方枚举值为：
 * Fill=0、Contain=1、Cover=2、Auto=3、None=5、ScaleDown=6、TOP_START=7、TOP=8、TOP_END=9、
 * START=10、CENTER=11、END=12、BOTTOM_START=13、BOTTOM=14、BOTTOM_END=15（MATRIX=16等暂不支持）
 * 说明：ImageTheme使用的自定义ImageFitType枚举（Contain=0/Cover=1/Fill=2）不走本函数。
 *
 * @param imageFitType 图片缩放类型（ETS侧 ImageFit 枚举数值）
 * @return ImageFit枚举值，未识别的值回退为 ImageFit.Contain
 */
func convertImageFitType(imageFitType: Int64): ImageFit {
    match (imageFitType) {
        case 0 => ImageFit.Fill
        case 1 => ImageFit.Contain
        case 2 => ImageFit.Cover
        case 3 => ImageFit.Auto
        case 5 => ImageFit.None
        case 6 => ImageFit.ScaleDown
        case 7 => ImageFit.TOP_START
        case 8 => ImageFit.TOP
        case 9 => ImageFit.TOP_END
        case 10 => ImageFit.START
        case 11 => ImageFit.CENTER
        case 12 => ImageFit.END
        case 13 => ImageFit.BOTTOM_START
        case 14 => ImageFit.BOTTOM
        case 15 => ImageFit.BOTTOM_END
        case _ => ImageFit.Contain
    }
}
