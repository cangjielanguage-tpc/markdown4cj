package markdown.components

import ohos.state_macro_manage.*

/**
 * URL
 */
@Component
public class MarkdownImageCallbackUrlComponent {
    @Prop
    var urlCallbackMarkdownTheme: MarkdownTheme // markdown配置
    var urlCallbackDestination: String // 图片链接
    @Prop
    @Watch[refreshUrlCallbackImageSize]
    var urlCallbackComponentWidth: Float64 // 控件宽度 - 单位vp
    var urlCallbackImageReplaceCallback: (String) -> ?Array<UInt8> // 图片替换事件
    var urlCallbackImageDownloadCallback: ?(String) -> Unit // 图片下载的点击事件
    var urlCallbackImageCallback: (String) -> Unit // 图片点击事件
    var urlCallbackLinkCallback: ?(String) -> Unit // 链接点击事件
    var urlCallbackLink: Bool // 是否是链接
    var urlCallbackLinkUrl: Option<String> // 链接URL
    var urlCallbackImageWidth: Option<Length> // 图片宽度
    var urlCallbackImageHeight: Option<Length> // 图片高度
    var urlCallbackImageRadius: Option<Length> // 图片圆角
    var urlCallbackImageAlign: Option<HorizontalAlign> // 图片对齐方式
    var urlCallbackImageNode: NodeView // 图片节点（缓存原始尺寸与最终显示宽高，对齐ArkUI item引用）
    @Consume
    var placeholderPixelMap: ?PixelMap // 占位图预解码缓存（@Consume自MarkdownComponent，双端同参原尺寸解码）
    @Consume
    var placeholderImageWidth: Float64 // 占位图自然宽（@Consume自MarkdownComponent）- 单位px
    @Consume
    var placeholderImageHeight: Float64 // 占位图自然高（@Consume自MarkdownComponent）- 单位px
    @State
    var urlCallbackHeight: Float64 = 0.0 // 图片最终高度 - 单位px
    @State
    var urlCallbackWidth: Float64 = 0.0 // 图片最终宽度 - 单位px
    @State
    var urlCallbackRadiusTopLeft: Float64 = 0.0 // 图片左上圆角 - 单位vp
    @State
    var urlCallbackRadiusTopRight: Float64 = 0.0 // 图片右上圆角 - 单位vp
    @State
    var urlCallbackRadiusBottomLeft: Float64 = 0.0 // 图片左下圆角 - 单位vp
    @State
    var urlCallbackRadiusBottomRight: Float64 = 0.0 // 图片右下圆角 - 单位vp
    @State
    var urlCallbackThemeHeight: Option<Float64> = Option<Float64>.None // 图片设置高度 - 单位px
    @State
    var urlCallbackThemeWidth: Option<Float64> = Option<Float64>.None // 图片设置宽度 - 单位px
    @State
    var urlCallbackReplaceWidth: Float64 = 0.0 // 替换之后的图片宽度 - 单位px（未算出时0.0，最终宽高 ?? 占位图尺寸兜底链由placeholderRenderSize处理）
    @State
    var urlCallbackReplaceHeight: Float64 = 0.0 // 替换之后的图片高度 - 单位px
    @State
    var urlCallbackReplaceImagePixelMap: Option<PixelMap> = Option<PixelMap>.None // 替换之后的图片数据
    @State
    var urlCallbackReplaceImageType: Int64 = 0 // 解析加载 0：开始解析。1：解析成功完成。2：解析失败
    var urlCallbackReplaceFut: ?Future<Unit> = Option<Future<Unit>>.None // 替换子线程
    var isAlive: Bool = false // 组件是否存活（销毁后在途解码回调不再回写，防位图泄漏）
    @State
    var urlCallbackComponentImageWidth: Float64 = 0.0 // 图片最大宽度 - 单位px
    @State
    var urlCallbackHorizontalAlign: HorizontalAlign = HorizontalAlign.Start // 图片对齐

    protected override func aboutToAppear(): Unit {
        isAlive = true
        // 注册就地刷新（对齐ArkUI @Watch refreshData）：contentHash变化（nodeHash不变）时
        // 由MarkdownRefreshRegistry回调本组件应用新样式，避免组件实例复用时旧样式残留
        MarkdownRefreshRegistry.register(urlCallbackImageNode.nodeHash, refreshUrlCallbackImageData)
        refreshUrlCallbackImageSize()
        imageCallbackPixelmap()
    }

    protected override func aboutToDisappear(): Unit {
        isAlive = false
        MarkdownRefreshRegistry.unregister(urlCallbackImageNode.nodeHash)
        // 清除缓存数据
        urlCallbackReplaceImagePixelMap?.Release()
        urlCallbackReplaceImagePixelMap = Option<PixelMap>.None
        urlCallbackReplaceFut?.cancel()
    }

    /**
     * 就地刷新：更新图片样式成员（样式串属contentHash，nodeHash不变时组件实例复用）
     * 并基于新节点缓存重算显示宽高
     */
    func refreshUrlCallbackImageData(newNodeView: NodeView): Unit {
        urlCallbackImageWidth = newNodeView.imageWidth
        urlCallbackImageHeight = newNodeView.imageHeight
        urlCallbackImageRadius = newNodeView.imageRadius
        urlCallbackImageAlign = newNodeView.imageAlign
        urlCallbackImageNode = newNodeView
        refreshUrlCallbackImageSize()
    }

    /**
     * 图片尺寸初始化
     */
    func refreshUrlCallbackImageSize(): Unit {
        urlCallbackComponentImageWidth = vp2px(urlCallbackComponentWidth.vp)().value // 图片最大宽度单位转换
        // 图片圆角
        let radius = imageSpanBorderRadius(urlCallbackImageRadius, urlCallbackMarkdownTheme.imageTheme.imageRadiusTopLeft, urlCallbackMarkdownTheme.imageTheme.imageRadiusTopRight, urlCallbackMarkdownTheme.imageTheme.imageRadiusBottomLeft, urlCallbackMarkdownTheme.imageTheme.imageRadiusBottomRight)
        urlCallbackRadiusTopLeft =  radius[0] // 图片左上圆角
        urlCallbackRadiusTopRight =  radius[1] // 图片右上圆角
        urlCallbackRadiusBottomLeft =  radius[2] // 图片左下圆角
        urlCallbackRadiusBottomRight =  radius[3] // 图片右下圆角
        urlCallbackThemeWidth = widthHeightLength2FloatPx(urlCallbackImageWidth, urlCallbackMarkdownTheme.imageTheme.imageWidth, urlCallbackComponentImageWidth) // 图片设置宽度
        urlCallbackThemeHeight = widthHeightLength2FloatPx(urlCallbackImageHeight, urlCallbackMarkdownTheme.imageTheme.imageHeight, urlCallbackComponentImageWidth) // 图片设置高度
        // 图片对齐
        urlCallbackHorizontalAlign = if (urlCallbackImageAlign.isSome()) {
            urlCallbackImageAlign()
        } else {
            HorizontalAlign.Start
        }
        // 对齐ArkUI recalculateImageDimensions：用节点缓存的原始尺寸重算最终宽高（增量刷新时onComplete不回调）
        let urlCallbackCachedSize = recalcImageSizeFromCache(urlCallbackComponentImageWidth, urlCallbackImageNode, urlCallbackThemeWidth, urlCallbackThemeHeight, urlCallbackMarkdownTheme)
        if (urlCallbackCachedSize.size == 2) {
            urlCallbackWidth = urlCallbackCachedSize[0]
            urlCallbackHeight = urlCallbackCachedSize[1]
            // 替换图已就绪时，节点缓存自然尺寸即替换图自然尺寸（imageCallbackPixelmap解码成功后写回），
            // 重算结果同步替换图宽高：样式串/控件宽度变化的就地刷新下，替换分支渲染宽高同步跟随，
            // 对齐ArkUI refreshData→recalculateImageDimensions写回item.imageWidth供替换分支读取的语义
            if (urlCallbackReplaceImagePixelMap.isSome()) {
                urlCallbackReplaceWidth = urlCallbackCachedSize[0]
                urlCallbackReplaceHeight = urlCallbackCachedSize[1]
            }
        } else {
            // 兜底1：直接复用节点缓存的最终显示宽高
            if (let Some(cacheWidth) <- urlCallbackImageNode.imageDisplayWidth) {
                urlCallbackWidth = cacheWidth
            } else if (urlCallbackComponentImageWidth > 0.0) {
                // 兜底2：控件宽度*图片缩放百分比（对齐ArkUI .width兜底链）
                urlCallbackWidth = urlCallbackComponentImageWidth * urlCallbackMarkdownTheme.imageTheme.imageMaximumWidth
            }
            if (let Some(cacheHeight) <- urlCallbackImageNode.imageDisplayHeight) {
                urlCallbackHeight = cacheHeight
            }
        }
    }

    /**
     * URL图渲染尺寸（对齐ArkUI imageWidth ?? 占位图尺寸 ?? 0）：加载完成用最终显示宽高；
     * 加载中/加载失败用占位图尺寸（受图片style宽高/主题宽高/最大宽高/占父布局比例/最大宽度比例约束），未配置占位图为0x0
     *
     * @return (宽度px, 高度px)
     */
    func urlCallbackRenderSize(): (Float64, Float64) {
        return placeholderRenderSize(urlCallbackWidth, urlCallbackHeight, urlCallbackImageNode, placeholderImageWidth, placeholderImageHeight, urlCallbackComponentImageWidth, urlCallbackMarkdownTheme)
    }

    /**
     * 替换图渲染尺寸（对齐ArkUI 替换分支 item.imageWidth ?? 占位图尺寸 ?? 0）
     *
     * @return (宽度px, 高度px)
     */
    func urlCallbackReplaceRenderSize(): (Float64, Float64) {
        return placeholderRenderSize(urlCallbackReplaceWidth, urlCallbackReplaceHeight, urlCallbackImageNode, placeholderImageWidth, placeholderImageHeight, urlCallbackComponentImageWidth, urlCallbackMarkdownTheme)
    }

    func build() {
         Column() {
             Column() {
                if (urlCallbackReplaceImageType == 1) {
                    // 替换之后的图片（宽高：最终宽高已算出沿用，未算出时取占位图尺寸，未配置占位图0x0）
                    Image(urlCallbackReplaceImagePixelMap())
                        .borderRadius(topLeft: urlCallbackRadiusTopLeft, topRight: urlCallbackRadiusTopRight, bottomLeft: urlCallbackRadiusBottomLeft, bottomRight: urlCallbackRadiusBottomRight)
                        .borderWidth(urlCallbackMarkdownTheme.imageTheme.imageBorderWidth)
                        .borderColor(urlCallbackMarkdownTheme.imageTheme.imageBorderColor)
                        .borderStyle(urlCallbackMarkdownTheme.imageTheme.imageBorderStyle)
                        .width(urlCallbackReplaceRenderSize()[0].px)
                        .height(urlCallbackReplaceRenderSize()[1].px)
                        .objectFit(urlCallbackMarkdownTheme.imageTheme.imageFitType)
                        .autoResize(urlCallbackMarkdownTheme.imageTheme.imageAutoResize)
                        .constraintSize(maxWidth: imageSpanConstraintMaxWidth(Option<Float64>.None, urlCallbackMarkdownTheme.imageTheme.imageMaxWidth), maxHeight: imageMaxHeightLength(urlCallbackMarkdownTheme.imageTheme.imageMaxHeight))
                        .onClick {
                            evt => imageSpanOnClick(urlCallbackLink, urlCallbackImageCallback, urlCallbackLinkCallback, urlCallbackLinkUrl, urlCallbackDestination)
                        }
                } else if (urlCallbackReplaceImageType == 2) {
                    // 替换解析失败：回退加载URL（对齐ArkUI replaceFailed回退分支 Image(url).alt(placeholder)）
                    if (placeholderPixelMap.isNone()) {
                        // 未配置占位图：直接渲染URL图（宽高未算出时0x0）
                        Image(urlCallbackDestination)
                            .borderRadius(topLeft: urlCallbackRadiusTopLeft, topRight: urlCallbackRadiusTopRight, bottomLeft: urlCallbackRadiusBottomLeft, bottomRight: urlCallbackRadiusBottomRight)
                            .borderWidth(urlCallbackMarkdownTheme.imageTheme.imageBorderWidth)
                            .borderColor(urlCallbackMarkdownTheme.imageTheme.imageBorderColor)
                            .borderStyle(urlCallbackMarkdownTheme.imageTheme.imageBorderStyle)
                            .width(urlCallbackRenderSize()[0].px)
                            .height(urlCallbackRenderSize()[1].px)
                            .objectFit(urlCallbackMarkdownTheme.imageTheme.imageFitType)
                            .autoResize(urlCallbackMarkdownTheme.imageTheme.imageAutoResize)
                            .constraintSize(maxWidth: imageSpanConstraintMaxWidth(Option<Float64>.None, urlCallbackMarkdownTheme.imageTheme.imageMaxWidth), maxHeight: imageMaxHeightLength(urlCallbackMarkdownTheme.imageTheme.imageMaxHeight))
                            .onClick {
                                evt => imageSpanOnClick(urlCallbackLink, urlCallbackImageCallback, urlCallbackLinkCallback, urlCallbackLinkUrl, urlCallbackDestination)
                            }
                            .onComplete {
                                imageLoadResult =>
                                    let res = imageWidthAndHeight(
                                        vp2px(urlCallbackComponentWidth.vp)().value,
                                        imageLoadResult.width,
                                        imageLoadResult.height,
                                        urlCallbackThemeWidth,
                                        urlCallbackThemeHeight,
                                        urlCallbackMarkdownTheme.imageTheme.imageMaxWidth,
                                        urlCallbackMarkdownTheme.imageTheme.imageMaxHeight,
                                        urlCallbackMarkdownTheme.imageTheme.imageFixedRatioWidth,
                                        urlCallbackMarkdownTheme.imageTheme.imageMaximumWidth
                                    )
                                    // 对齐ArkUI applyImageDimensions：自然尺寸先写回节点缓存（最终宽高未算出时，后续控件宽度就绪可凭缓存重算）
                                    if (imageLoadResult.width > 0.0 && imageLoadResult.height > 0.0) {
                                        urlCallbackImageNode.imageNaturalWidth = Some(imageLoadResult.width)
                                        urlCallbackImageNode.imageNaturalHeight = Some(imageLoadResult.height)
                                    }
                                    // 对齐ArkUI：仅计算结果有效时写回，避免异常结果覆盖已有宽高
                                    if (res[0] > 0.0 && res[1] > 0.0) {
                                        urlCallbackWidth = res[0]
                                        urlCallbackHeight = res[1]
                                        // 对齐ArkUI：最终显示宽高写回节点缓存，供增量刷新复用
                                        cacheImageSizeToNode(urlCallbackImageNode, imageLoadResult.width, imageLoadResult.height, res[0], res[1])
                                    }
                            }
                    } else {
                        // 已配置占位图：加载前后始终是同一个Image(url).alt(placeholder)节点（对齐ArkUI），
                    // 不按加载态切换分支重建；加载中/失败显示alt，宽高未算出时取占位图显示尺寸（与原图同一套约束算法）
                        Image(urlCallbackDestination)
                            .alt(placeholderPixelMap.getOrThrow())
                            .borderRadius(topLeft: urlCallbackRadiusTopLeft, topRight: urlCallbackRadiusTopRight, bottomLeft: urlCallbackRadiusBottomLeft, bottomRight: urlCallbackRadiusBottomRight)
                            .borderWidth(urlCallbackMarkdownTheme.imageTheme.imageBorderWidth)
                            .borderColor(urlCallbackMarkdownTheme.imageTheme.imageBorderColor)
                            .borderStyle(urlCallbackMarkdownTheme.imageTheme.imageBorderStyle)
                            .width(urlCallbackRenderSize()[0].px)
                            .height(urlCallbackRenderSize()[1].px)
                            .objectFit(urlCallbackMarkdownTheme.imageTheme.imageFitType)
                            .autoResize(urlCallbackMarkdownTheme.imageTheme.imageAutoResize)
                            .constraintSize(maxWidth: imageSpanConstraintMaxWidth(Option<Float64>.None, urlCallbackMarkdownTheme.imageTheme.imageMaxWidth), maxHeight: imageMaxHeightLength(urlCallbackMarkdownTheme.imageTheme.imageMaxHeight))
                            .onClick {
                                evt => imageSpanOnClick(urlCallbackLink, urlCallbackImageCallback, urlCallbackLinkCallback, urlCallbackLinkUrl, urlCallbackDestination)
                            }
                            .onComplete {
                                imageLoadResult =>
                                    let res = imageWidthAndHeight(
                                        vp2px(urlCallbackComponentWidth.vp)().value,
                                        imageLoadResult.width,
                                        imageLoadResult.height,
                                        urlCallbackThemeWidth,
                                        urlCallbackThemeHeight,
                                        urlCallbackMarkdownTheme.imageTheme.imageMaxWidth,
                                        urlCallbackMarkdownTheme.imageTheme.imageMaxHeight,
                                        urlCallbackMarkdownTheme.imageTheme.imageFixedRatioWidth,
                                        urlCallbackMarkdownTheme.imageTheme.imageMaximumWidth
                                    )
                                    // 对齐ArkUI applyImageDimensions：自然尺寸先写回节点缓存（最终宽高未算出时，后续控件宽度就绪可凭缓存重算）
                                    if (imageLoadResult.width > 0.0 && imageLoadResult.height > 0.0) {
                                        urlCallbackImageNode.imageNaturalWidth = Some(imageLoadResult.width)
                                        urlCallbackImageNode.imageNaturalHeight = Some(imageLoadResult.height)
                                    }
                                    // 对齐ArkUI：仅计算结果有效时写回，避免异常结果覆盖已有宽高
                                    if (res[0] > 0.0 && res[1] > 0.0) {
                                        urlCallbackWidth = res[0]
                                        urlCallbackHeight = res[1]
                                        // 对齐ArkUI：最终显示宽高写回节点缓存，供增量刷新复用
                                        cacheImageSizeToNode(urlCallbackImageNode, imageLoadResult.width, imageLoadResult.height, res[0], res[1])
                                    }
                            }
                    }
                } else {
                    // 替换进行中：仅渲染占位图，不加载URL（对齐ArkUI MarkdownImageBlock替换中分支，
                    // 避免先渲染URL图片再切换替换图导致闪屏）
                    if (placeholderPixelMap.isSome()) {
                        // 图片占位图：宽高 = 图片最终宽高已算出时沿用，未算出时取占位图尺寸（与原图同一套约束算法）
                        imagePlaceholderComponent(
                            placeholderPixelMap.getOrThrow(),
                            placeholderRenderSize(urlCallbackWidth, urlCallbackHeight, urlCallbackImageNode, placeholderImageWidth, placeholderImageHeight, urlCallbackComponentImageWidth, urlCallbackMarkdownTheme),
                            urlCallbackRadiusTopLeft,
                            urlCallbackRadiusTopRight,
                            urlCallbackRadiusBottomLeft,
                            urlCallbackRadiusBottomRight,
                            urlCallbackMarkdownTheme.imageTheme.imageBorderWidth,
                            urlCallbackMarkdownTheme.imageTheme.imageBorderColor,
                            urlCallbackMarkdownTheme.imageTheme.imageBorderStyle,
                            urlCallbackMarkdownTheme.imageTheme.imageFitType,
                            urlCallbackMarkdownTheme.imageTheme.imageMaxWidth,
                            urlCallbackMarkdownTheme.imageTheme.imageMaxHeight
                        )
                    }
                }
            }
            .alignItems(urlCallbackHorizontalAlign)
            // 边距挂在图片容器上（对齐ArkUI：下载按钮在图片下边距之外）
            .margin(top: urlCallbackMarkdownTheme.imageTheme.imageMarginTop, right: urlCallbackMarkdownTheme.imageTheme.imageMarginRight, bottom: urlCallbackMarkdownTheme.imageTheme.imageMarginBottom, left: urlCallbackMarkdownTheme.imageTheme.imageMarginLeft)
            if (urlCallbackMarkdownTheme.imageTheme.imageDownloadButtonVisible) {
                MarkdownImageDownloadComponent(
                    markdownTheme: urlCallbackMarkdownTheme,
                    destination: urlCallbackDestination,
                    imageDownloadCallback: urlCallbackImageDownloadCallback
                )
            }
        }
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
                    // 对齐ArkUI：替换图解码成功即显示（不因最终宽高未算出而丢弃替换图回退URL）。
                    // 先换新图再释放旧图：保证重渲染帧不会引用已释放的旧位图（对齐块级rawfile版写法）
                    let oldReplacePixelMap = this.urlCallbackReplaceImagePixelMap
                    this.urlCallbackReplaceImagePixelMap = imagePixelMap
                    let res = imageWidthAndHeight(
                        vp2px(urlCallbackComponentWidth.vp)().value,
                        imageResWidth(),
                        imageResHeight(),
                        urlCallbackThemeWidth,
                        urlCallbackThemeHeight,
                        urlCallbackMarkdownTheme.imageTheme.imageMaxWidth,
                        urlCallbackMarkdownTheme.imageTheme.imageMaxHeight,
                        urlCallbackMarkdownTheme.imageTheme.imageFixedRatioWidth,
                        urlCallbackMarkdownTheme.imageTheme.imageMaximumWidth
                    )
                    // 对齐ArkUI applyImageDimensions：自然尺寸先写回节点缓存（最终宽高未算出时，后续控件宽度就绪可凭缓存重算）
                    urlCallbackImageNode.imageNaturalWidth = Some(imageResWidth())
                    urlCallbackImageNode.imageNaturalHeight = Some(imageResHeight())
                    // 对齐ArkUI：仅计算结果有效时写回，避免异常结果覆盖已有宽高
                    if (res[0] > 0.0 && res[1] > 0.0) {
                        urlCallbackReplaceWidth = res[0]
                        urlCallbackReplaceHeight = res[1]
                        cacheImageSizeToNode(urlCallbackImageNode, imageResWidth(), imageResHeight(), res[0], res[1])
                    }
                    urlCallbackReplaceImageType = 1
                    // 旧位图已不再被渲染引用，此处统一释放（正常生命周期旧值恒为None，防御复用路径变化引入泄漏）
                    oldReplacePixelMap?.Release()
                } else {
                    // 替换数据缺失/解码失败：置失败标记回退URL（对齐ArkUI replaceFailed回退分支，
                    // 避免type停留0永久停留占位图不回退）。位图非None时释放，防丢弃泄漏
                    imagePixelMap?.Release()
                    urlCallbackReplaceImageType = 2
                }
            }
        }
        urlCallbackReplaceFut = MarkdownParseImageUtil.callbackToPixelmap(
            urlCallbackDestination,
            urlCallbackImageReplaceCallback,
            callback
        )
    }
}
