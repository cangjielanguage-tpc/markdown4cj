package markdown.components

import ohos.state_macro_manage.*

/**
 * RawFile入参的图片
 */
@Component
public class MarkdownImageCallbackRawFileComponent {
    @Prop
    var rawFileCallbackMarkdownTheme: MarkdownTheme // markdown配置
    var rawFileCallbackDestination: String // 图片链接
    @Prop
    @Watch[refreshRawFileCallbackImageSize]
    var rawFileCallbackComponentWidth: Float64 // 控件宽度 - 单位vp
    var rawFileCallbackImageReplaceCallback: (String) -> ?Array<UInt8> // 图片替换事件
    var rawFileCallbackImageDownloadCallback: ?(String) -> Unit // 图片下载的点击事件
    var rawFileCallbackImageCallback: (String) -> Unit // 图片点击事件
    var rawFileCallbackLinkCallback: ?(String) -> Unit // 链接点击事件
    var rawFileCallbackLink: Bool // 是否是链接
    var rawFileCallbackLinkUrl: Option<String> // 链接URL
    var rawFileCallbackImageWidth: Option<Length> // 图片宽度
    var rawFileCallbackImageHeight: Option<Length> // 图片高度
    var rawFileCallbackImageRadius: Option<Length> // 图片圆角
    var rawFileCallbackImageAlign: Option<HorizontalAlign> // 图片对齐方式
    var rawFileCallbackImageNode: NodeView // 图片节点（缓存原始尺寸与最终显示宽高，对齐ArkUI item引用）
    @State
    var rawFileCallbackImageType: Int64 = 0 // 图片加载 0：开始加载。1：加载成功完成。2：加载失败
    @State
    var rawFileCallbackImagePixelMap: Option<PixelMap> = Option<PixelMap>.None // 图片数据
    @Consume
    var placeholderPixelMap: ?PixelMap // 占位图预解码缓存（@Consume自MarkdownComponent，双端同参原尺寸解码）
    @Consume
    var placeholderImageWidth: Float64 // 占位图自然宽（@Consume自MarkdownComponent）- 单位px
    @Consume
    var placeholderImageHeight: Float64 // 占位图自然高（@Consume自MarkdownComponent）- 单位px
    @State
    var rawFileCallbackHeight: Float64 = 0.0 // 图片最终高度 - 单位px
    @State
    var rawFileCallbackWidth: Float64 = 0.0 // 图片最终宽度 - 单位px
    @State
    var rawFileCallbackRadiusTopLeft: Float64 = 0.0 // 图片左上圆角 - 单位vp
    @State
    var rawFileCallbackRadiusTopRight: Float64 = 0.0 // 图片右上圆角 - 单位vp
    @State
    var rawFileCallbackRadiusBottomLeft: Float64 = 0.0 // 图片左下圆角 - 单位vp
    @State
    var rawFileCallbackRadiusBottomRight: Float64 = 0.0 // 图片右下圆角 - 单位vp
    @State
    var rawFileCallbackThemeHeight: Option<Float64> = Option<Float64>.None // 图片设置高度 - 单位px
    @State
    var rawFileCallbackThemeWidth: Option<Float64> = Option<Float64>.None // 图片设置宽度 - 单位px
    @State
    var rawFileCallbackReplaceWidth: Float64 = 0.0 // 替换之后的图片宽度 - 单位px（未算出时0.0，最终宽高 ?? 占位图尺寸兜底链由placeholderRenderSize处理）
    @State
    var rawFileCallbackReplaceHeight: Float64 = 0.0 // 替换之后的图片高度 - 单位px
    @State
    var rawFileCallbackReplaceImagePixelMap: Option<PixelMap> = Option<PixelMap>.None // 替换之后的图片数据
    @State
    var rawFileCallbackReplaceImageType: Int64 = 0 // 解析加载 0：开始解析。1：解析成功完成。2：解析失败
    var rawFileCallbackReplaceFut: ?Future<Unit> = Option<Future<Unit>>.None // 替换子线程
    @State
    var rawFileCallbackComponentImageWidth: Float64 = 0.0 // 图片最大宽度 - 单位px
    var rawFileCallbackFut: ?Future<Unit> = Option<Future<Unit>>.None // 解析子线程
    var isAlive: Bool = false // 组件是否存活（销毁后在途解码回调不再回写，防位图泄漏）
    @State
    var rawFileCallbackHorizontalAlign: HorizontalAlign = HorizontalAlign.Start // 图片对齐

    protected override func aboutToAppear(): Unit {
        isAlive = true
        // 注册就地刷新（对齐ArkUI @Watch refreshData）：contentHash变化（nodeHash不变）时
        // 由MarkdownRefreshRegistry回调本组件应用新样式，避免组件实例复用时旧样式残留
        MarkdownRefreshRegistry.register(rawFileCallbackImageNode.nodeHash, refreshRawFileCallbackImageData)
        refreshRawFileCallbackImageSize()
        imageCallbackPixelmap()
        localRowImageToPixelMap()
    }

    protected override func aboutToDisappear(): Unit {
        isAlive = false
        MarkdownRefreshRegistry.unregister(rawFileCallbackImageNode.nodeHash)
        // 清除缓存数据
        rawFileCallbackReplaceImagePixelMap?.Release()
        rawFileCallbackReplaceImagePixelMap = Option<PixelMap>.None
        rawFileCallbackReplaceFut?.cancel()
        rawFileCallbackImagePixelMap?.Release()
        rawFileCallbackImagePixelMap = Option<PixelMap>.None
        rawFileCallbackFut?.cancel()
    }

    /**
     * 就地刷新：更新图片样式成员（样式串属contentHash，nodeHash不变时组件实例复用）
     * 并基于新节点缓存重算显示宽高
     */
    func refreshRawFileCallbackImageData(newNodeView: NodeView): Unit {
        rawFileCallbackImageWidth = newNodeView.imageWidth
        rawFileCallbackImageHeight = newNodeView.imageHeight
        rawFileCallbackImageRadius = newNodeView.imageRadius
        rawFileCallbackImageAlign = newNodeView.imageAlign
        rawFileCallbackImageNode = newNodeView
        refreshRawFileCallbackImageSize()
    }

    /**
     * 图片尺寸初始化
     */
    func refreshRawFileCallbackImageSize(): Unit {
        rawFileCallbackComponentImageWidth = vp2px(rawFileCallbackComponentWidth.vp)().value // 图片最大宽度单位转换
         // 图片圆角
        let radius = imageSpanBorderRadius(rawFileCallbackImageRadius, rawFileCallbackMarkdownTheme.imageTheme.imageRadiusTopLeft, rawFileCallbackMarkdownTheme.imageTheme.imageRadiusTopRight, rawFileCallbackMarkdownTheme.imageTheme.imageRadiusBottomLeft, rawFileCallbackMarkdownTheme.imageTheme.imageRadiusBottomRight)
        rawFileCallbackRadiusTopLeft =  radius[0] // 图片左上圆角
        rawFileCallbackRadiusTopRight =  radius[1] // 图片右上圆角
        rawFileCallbackRadiusBottomLeft =  radius[2] // 图片左下圆角
        rawFileCallbackRadiusBottomRight =  radius[3] // 图片右下圆角
        rawFileCallbackThemeWidth = widthHeightLength2FloatPx(rawFileCallbackImageWidth, rawFileCallbackMarkdownTheme.imageTheme.imageWidth, rawFileCallbackComponentImageWidth) // 图片设置宽度
        rawFileCallbackThemeHeight = widthHeightLength2FloatPx(rawFileCallbackImageHeight, rawFileCallbackMarkdownTheme.imageTheme.imageHeight, rawFileCallbackComponentImageWidth) // 图片设置高度
        // 图片对齐
        rawFileCallbackHorizontalAlign = if (rawFileCallbackImageAlign.isSome()) {
            rawFileCallbackImageAlign()
        } else {
            HorizontalAlign.Start
        }
        // 读取缓存：优先用缓存原始尺寸重算宽高（对齐ArkUI item.imageNaturalWidth复用）
        let rawFileCallbackCachedSize = recalcImageSizeFromCache(rawFileCallbackComponentImageWidth, rawFileCallbackImageNode, rawFileCallbackThemeWidth, rawFileCallbackThemeHeight, rawFileCallbackMarkdownTheme)
        if (rawFileCallbackCachedSize.size == 2) {
            rawFileCallbackWidth = rawFileCallbackCachedSize[0]
            rawFileCallbackHeight = rawFileCallbackCachedSize[1]
            // 替换图已就绪时，节点缓存自然尺寸即替换图自然尺寸（rawFileCallbackPixelmap解码成功后写回），
            // 重算结果同步替换图宽高：样式串/控件宽度变化的就地刷新下，替换分支渲染宽高同步跟随，
            // 对齐ArkUI refreshData→recalculateImageDimensions写回item.imageWidth供替换分支读取的语义
            if (rawFileCallbackReplaceImagePixelMap.isSome()) {
                rawFileCallbackReplaceWidth = rawFileCallbackCachedSize[0]
                rawFileCallbackReplaceHeight = rawFileCallbackCachedSize[1]
            }
        } else {
            // 兜底1：直接复用节点缓存的最终显示宽高
            if (let Some(cacheWidth) <- rawFileCallbackImageNode.imageDisplayWidth) {
                rawFileCallbackWidth = cacheWidth
            } else if (rawFileCallbackComponentImageWidth > 0.0) {
                // 兜底2：控件宽度*图片缩放百分比（对齐url/callback_url兜底链，消除rawfile系缺失兜底的不对称）
                rawFileCallbackWidth = rawFileCallbackComponentImageWidth * rawFileCallbackMarkdownTheme.imageTheme.imageMaximumWidth
            }
            if (let Some(cacheHeight) <- rawFileCallbackImageNode.imageDisplayHeight) {
                rawFileCallbackHeight = cacheHeight
            }
        }
    }

    func build() {
        Column() {
             Column() {
                if (rawFileCallbackReplaceImageType == 1) {
                    // 替换之后的图片（宽高：最终宽高已算出沿用，未算出时取占位图尺寸，未配置占位图0x0）
                    Image(rawFileCallbackReplaceImagePixelMap())
                        .borderRadius(topLeft: rawFileCallbackRadiusTopLeft, topRight: rawFileCallbackRadiusTopRight, bottomLeft: rawFileCallbackRadiusBottomLeft, bottomRight: rawFileCallbackRadiusBottomRight)
                        .borderWidth(rawFileCallbackMarkdownTheme.imageTheme.imageBorderWidth)
                        .borderColor(rawFileCallbackMarkdownTheme.imageTheme.imageBorderColor)
                        .borderStyle(rawFileCallbackMarkdownTheme.imageTheme.imageBorderStyle)
                        .width(rawFileCallbackReplaceRenderSize()[0].px)
                        .height(rawFileCallbackReplaceRenderSize()[1].px)
                        .objectFit(rawFileCallbackMarkdownTheme.imageTheme.imageFitType)
                        .autoResize(rawFileCallbackMarkdownTheme.imageTheme.imageAutoResize)
                        .constraintSize(maxWidth: imageSpanConstraintMaxWidth(Option<Float64>.None, rawFileCallbackMarkdownTheme.imageTheme.imageMaxWidth), maxHeight: imageMaxHeightLength(rawFileCallbackMarkdownTheme.imageTheme.imageMaxHeight))
                        .onClick {
                            evt => imageSpanOnClick(rawFileCallbackLink, rawFileCallbackImageCallback, rawFileCallbackLinkCallback, rawFileCallbackLinkUrl, rawFileCallbackDestination)
                        }
                } else if (rawFileCallbackReplaceImageType == 2) {
                    // 替换解析失败：回退显示本地图/占位图（对齐ArkUI replaceFailed回退分支）
                    if (rawFileCallbackImageType == 1) {
                        // 加载图片
                        Image(rawFileCallbackImagePixelMap())
                            .borderRadius(topLeft: rawFileCallbackRadiusTopLeft, topRight: rawFileCallbackRadiusTopRight, bottomLeft: rawFileCallbackRadiusBottomLeft, bottomRight: rawFileCallbackRadiusBottomRight)
                            .borderWidth(rawFileCallbackMarkdownTheme.imageTheme.imageBorderWidth)
                            .borderColor(rawFileCallbackMarkdownTheme.imageTheme.imageBorderColor)
                            .borderStyle(rawFileCallbackMarkdownTheme.imageTheme.imageBorderStyle)
                            .width(rawFileCallbackRenderSize()[0].px)
                            .height(rawFileCallbackRenderSize()[1].px)
                            .objectFit(rawFileCallbackMarkdownTheme.imageTheme.imageFitType)
                            .constraintSize(maxWidth: imageSpanConstraintMaxWidth(Option<Float64>.None, rawFileCallbackMarkdownTheme.imageTheme.imageMaxWidth), maxHeight: imageMaxHeightLength(rawFileCallbackMarkdownTheme.imageTheme.imageMaxHeight))
                            .onClick {
                                evt => imageSpanOnClick(rawFileCallbackLink, rawFileCallbackImageCallback, rawFileCallbackLinkCallback, rawFileCallbackLinkUrl, rawFileCallbackDestination)
                            }
                    }
                    if (placeholderPixelMap.isSome() && rawFileCallbackImageType != 1) {
                        // 图片占位图：宽高 = 图片最终宽高已算出时沿用，未算出时取占位图尺寸（与原图同一套约束算法）
                        imagePlaceholderComponent(
                            placeholderPixelMap.getOrThrow(),
                            rawFileCallbackRenderSize(),
                            rawFileCallbackRadiusTopLeft,
                            rawFileCallbackRadiusTopRight,
                            rawFileCallbackRadiusBottomLeft,
                            rawFileCallbackRadiusBottomRight,
                            rawFileCallbackMarkdownTheme.imageTheme.imageBorderWidth,
                            rawFileCallbackMarkdownTheme.imageTheme.imageBorderColor,
                            rawFileCallbackMarkdownTheme.imageTheme.imageBorderStyle,
                            rawFileCallbackMarkdownTheme.imageTheme.imageFitType,
                            rawFileCallbackMarkdownTheme.imageTheme.imageMaxWidth,
                            rawFileCallbackMarkdownTheme.imageTheme.imageMaxHeight
                        )
                    }
                } else {
                    // 替换进行中：仅渲染占位图，不显示本地图（对齐ArkUI MarkdownImageBlock替换中分支，
                    // 避免先渲染本地图再切换替换图导致闪屏）
                    if (placeholderPixelMap.isSome()) {
                        // 图片占位图：宽高 = 图片最终宽高已算出时沿用，未算出时取占位图尺寸（与原图同一套约束算法）
                        imagePlaceholderComponent(
                            placeholderPixelMap.getOrThrow(),
                            rawFileCallbackRenderSize(),
                            rawFileCallbackRadiusTopLeft,
                            rawFileCallbackRadiusTopRight,
                            rawFileCallbackRadiusBottomLeft,
                            rawFileCallbackRadiusBottomRight,
                            rawFileCallbackMarkdownTheme.imageTheme.imageBorderWidth,
                            rawFileCallbackMarkdownTheme.imageTheme.imageBorderColor,
                            rawFileCallbackMarkdownTheme.imageTheme.imageBorderStyle,
                            rawFileCallbackMarkdownTheme.imageTheme.imageFitType,
                            rawFileCallbackMarkdownTheme.imageTheme.imageMaxWidth,
                            rawFileCallbackMarkdownTheme.imageTheme.imageMaxHeight
                        )
                    }
                }
            }
            .alignItems(rawFileCallbackHorizontalAlign)
            // 边距挂在图片容器上（对齐ArkUI：下载按钮在图片下边距之外）
            .margin(top: rawFileCallbackMarkdownTheme.imageTheme.imageMarginTop, right: rawFileCallbackMarkdownTheme.imageTheme.imageMarginRight, bottom: rawFileCallbackMarkdownTheme.imageTheme.imageMarginBottom, left: rawFileCallbackMarkdownTheme.imageTheme.imageMarginLeft)
            if (rawFileCallbackMarkdownTheme.imageTheme.imageDownloadButtonVisible) {
                MarkdownImageDownloadComponent(
                    markdownTheme: rawFileCallbackMarkdownTheme,
                    destination: rawFileCallbackDestination,
                    imageDownloadCallback: rawFileCallbackImageDownloadCallback
                )
            }
        }
    }

    /**
     * 本地图渲染尺寸（对齐ArkUI item.imageWidth ?? 占位图尺寸 ?? 0）：最终宽高已算出沿用，
     * 未算出时取占位图尺寸（受图片style宽高/主题宽高/最大宽高/占父布局比例/最大宽度比例约束），未配置占位图为0x0
     *
     * @return (宽度px, 高度px)
     */
    func rawFileCallbackRenderSize(): (Float64, Float64) {
        return placeholderRenderSize(rawFileCallbackWidth, rawFileCallbackHeight, rawFileCallbackImageNode, placeholderImageWidth, placeholderImageHeight, rawFileCallbackComponentImageWidth, rawFileCallbackMarkdownTheme)
    }

    /**
     * 替换图渲染尺寸（对齐ArkUI 替换分支 item.imageWidth ?? 占位图尺寸 ?? 0）
     *
     * @return (宽度px, 高度px)
     */
    func rawFileCallbackReplaceRenderSize(): (Float64, Float64) {
        return placeholderRenderSize(rawFileCallbackReplaceWidth, rawFileCallbackReplaceHeight, rawFileCallbackImageNode, placeholderImageWidth, placeholderImageHeight, rawFileCallbackComponentImageWidth, rawFileCallbackMarkdownTheme)
    }

    func imageCallbackPixelmap() {
        let callback: (?PixelMap, ?Float64, ?Float64) -> Unit = {
            imagePixelMap, imageResWidth, imageResHeight => launch {
                if (!isAlive) {
                    // 组件已销毁：释放刚解码的替换位图，防止死组件回写泄漏（对齐块级rawfile版守卫）
                    imagePixelMap?.Release()
                    return
                }
                if (imagePixelMap.isSome() && imageResWidth.isSome() && imageResHeight.isSome()) {
                    // 对齐ArkUI：替换图解码成功即显示（不因最终宽高未算出而丢弃替换图回退本地图）。
                    // 先换新图再释放旧图：保证重渲染帧不会引用已释放的旧位图（对齐块级rawfile版写法）
                    let oldReplacePixelMap = this.rawFileCallbackReplaceImagePixelMap
                    this.rawFileCallbackReplaceImagePixelMap = imagePixelMap
                    let res = imageWidthAndHeight(
                        vp2px(rawFileCallbackComponentWidth.vp)().value,
                        imageResWidth(),
                        imageResHeight(),
                        rawFileCallbackThemeWidth,
                        rawFileCallbackThemeHeight,
                        rawFileCallbackMarkdownTheme.imageTheme.imageMaxWidth,
                        rawFileCallbackMarkdownTheme.imageTheme.imageMaxHeight,
                        rawFileCallbackMarkdownTheme.imageTheme.imageFixedRatioWidth,
                        rawFileCallbackMarkdownTheme.imageTheme.imageMaximumWidth
                    )
                    // 对齐ArkUI applyImageDimensions：自然尺寸先写回节点缓存（最终宽高未算出时，后续控件宽度就绪可凭缓存重算）
                    rawFileCallbackImageNode.imageNaturalWidth = Some(imageResWidth())
                    rawFileCallbackImageNode.imageNaturalHeight = Some(imageResHeight())
                    // 对齐ArkUI：仅计算结果有效时写回，避免异常结果覆盖已有宽高
                    if (res[0] > 0.0 && res[1] > 0.0) {
                        rawFileCallbackReplaceWidth = res[0]
                        rawFileCallbackReplaceHeight = res[1]
                        // 替换图成功也写回节点缓存，供增量刷新复用
                        cacheImageSizeToNode(rawFileCallbackImageNode, imageResWidth(), imageResHeight(), res[0], res[1])
                    }
                    rawFileCallbackReplaceImageType = 1
                    // 旧位图已不再被渲染引用，此处统一释放（正常生命周期旧值恒为None，防御复用路径变化引入泄漏）
                    oldReplacePixelMap?.Release()
                } else {
                    // 替换数据缺失/解码失败：置失败标记回退本地图/占位图（对齐ArkUI replaceFailed回退分支，
                    // 避免type停留0永久停留占位图不回退）。位图非None时释放，防丢弃泄漏
                    imagePixelMap?.Release()
                    rawFileCallbackReplaceImageType = 2
                }
            }
        }
        rawFileCallbackReplaceFut = MarkdownParseImageUtil.callbackToPixelmap(
            rawFileCallbackDestination,
            rawFileCallbackImageReplaceCallback,
            callback
        )
    }

    /**
     * 本地图片加载
     */
    func localRowImageToPixelMap() {
        let callback: (?PixelMap, ?Float64, ?Float64) -> Unit = {
            rawFileCallbackImagePixelMap, imageResWidth, imageResHeight => launch {
                if (!isAlive) {
                    // 组件已销毁：释放刚解码的位图，防止死组件回写泄漏（对齐块级rawfile版守卫）
                    rawFileCallbackImagePixelMap?.Release()
                    return
                }
                if (rawFileCallbackImagePixelMap.isSome() && imageResWidth.isSome() && imageResHeight.isSome()) {
                    // 对齐ArkUI decodeRawFileImage：字节解码成功即显示（不因最终宽高未算出而停留在占位态）。
                    // 先换新图再释放旧图：保证重渲染帧不会引用已释放的旧位图（对齐块级rawfile版写法）
                    let oldLocalPixelMap = this.rawFileCallbackImagePixelMap
                    this.rawFileCallbackImagePixelMap = rawFileCallbackImagePixelMap
                    let res = imageWidthAndHeight(
                        vp2px(rawFileCallbackComponentWidth.vp)().value,
                        imageResWidth(),
                        imageResHeight(),
                        rawFileCallbackThemeWidth,
                        rawFileCallbackThemeHeight,
                        rawFileCallbackMarkdownTheme.imageTheme.imageMaxWidth,
                        rawFileCallbackMarkdownTheme.imageTheme.imageMaxHeight,
                        rawFileCallbackMarkdownTheme.imageTheme.imageFixedRatioWidth,
                        rawFileCallbackMarkdownTheme.imageTheme.imageMaximumWidth
                    )
                    // 对齐ArkUI applyImageDimensions：自然尺寸先写回节点缓存（最终宽高未算出时，后续控件宽度就绪可凭缓存重算）
                    rawFileCallbackImageNode.imageNaturalWidth = Some(imageResWidth())
                    rawFileCallbackImageNode.imageNaturalHeight = Some(imageResHeight())
                    // 对齐ArkUI：仅计算结果有效时写回，避免异常结果覆盖已有宽高
                    if (res[0] > 0.0 && res[1] > 0.0) {
                        rawFileCallbackWidth = res[0]
                        rawFileCallbackHeight = res[1]
                        cacheImageSizeToNode(rawFileCallbackImageNode, imageResWidth(), imageResHeight(), res[0], res[1])
                    }
                    rawFileCallbackImageType = 1
                    // 旧位图已不再被渲染引用，此处统一释放（正常生命周期旧值恒为None，防御复用路径变化引入泄漏）
                    oldLocalPixelMap?.Release()
                } else {
                    // 防御：解码结果被丢弃（宽高缺失/失败，对齐块级rawfile版），释放位图避免泄漏
                    rawFileCallbackImagePixelMap?.Release()
                    rawFileCallbackImageType = 2
                }
            }
        }
        rawFileCallbackFut = MarkdownParseImageUtil.rawfileToPixelmap(
            rawFileCallbackDestination,
            rawFileCallbackMarkdownTheme.globalTheme.uiAbilityContext,
            rawFileCallbackMarkdownTheme.globalTheme.stageContext,
            callback
        )
    }
}
