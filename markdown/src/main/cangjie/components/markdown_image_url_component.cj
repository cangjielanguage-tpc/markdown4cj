package markdown.components

import ohos.state_macro_manage.*

/**
 * URL
 */
@Component
public class MarkdownImageUrlComponent {
    @Prop
    var urlMarkdownTheme: MarkdownTheme // markdown配置
    var urlDestination: String // 图片链接
    @Prop
    @Watch[refreshImageUrlSize]
    var urlComponentWidth: Float64 // 控件宽度 - 单位vp
    var urlImageDownloadCallback: ?(String) -> Unit // 图片下载的点击事件
    var urlImageCallback: (String) -> Unit // 图片点击事件
    var urlLinkCallback: ?(String) -> Unit // 链接点击事件
    var urlLink: Bool // 是否是链接
    var urlLinkUrl: Option<String> // 链接URL
    var urlImageWidth: Option<Length> // 图片宽度
    var urlImageHeight: Option<Length> // 图片高度
    var urlImageRadius: Option<Length> // 图片圆角
    var urlImageAlign: Option<HorizontalAlign> // 图片对齐方式
    var urlImageNode: NodeView // 图片节点（缓存原始尺寸与最终显示宽高，对齐ArkUI item引用）
    @Consume
    var placeholderPixelMap: ?PixelMap // 占位图预解码缓存（@Consume自MarkdownComponent，双端同参原尺寸解码）
    @Consume
    var placeholderImageWidth: Float64 // 占位图自然宽（@Consume自MarkdownComponent）- 单位px
    @Consume
    var placeholderImageHeight: Float64 // 占位图自然高（@Consume自MarkdownComponent）- 单位px
    @State
    var urlHeight: Float64 = 0.0 // 图片最终高度 - 单位px
    @State
    var urlWidth: Float64 = 0.0 // 图片最终宽度 - 单位px
    @State
    var urlRadiusTopLeft: Float64 = 0.0 // 图片左上圆角 - 单位vp
    @State
    var urlRadiusTopRight: Float64 = 0.0 // 图片右上圆角 - 单位vp
    @State
    var urlRadiusBottomLeft: Float64 = 0.0 // 图片左下圆角 - 单位vp
    @State
    var urlRadiusBottomRight: Float64 = 0.0 // 图片右下圆角 - 单位vp
    @State
    var urlThemeHeight: Option<Float64> = Option<Float64>.None // 图片设置高度 - 单位px
    @State
    var urlThemeWidth: Option<Float64> = Option<Float64>.None // 图片设置宽度 - 单位px
    @State
    var urlComponentImageWidth: Float64 = 0.0 // 图片最大宽度 - 单位px
    @State
    var urlHorizontalAlign: HorizontalAlign = HorizontalAlign.Start // 图片对齐

    protected override func aboutToAppear(): Unit {
        // 注册就地刷新（对齐ArkUI @Watch refreshData）：contentHash变化（nodeHash不变）时
        // 由MarkdownRefreshRegistry回调本组件应用新样式，避免组件实例复用时旧样式残留
        MarkdownRefreshRegistry.register(urlImageNode.nodeHash, refreshUrlImageData)
        refreshImageUrlSize()
    }

    protected override func aboutToDisappear(): Unit {
        MarkdownRefreshRegistry.unregister(urlImageNode.nodeHash)
    }

    /**
     * 就地刷新：更新图片样式成员（样式串属contentHash，nodeHash不变时组件实例复用）
     * 并基于新节点缓存重算显示宽高
     */
    func refreshUrlImageData(newNodeView: NodeView): Unit {
        urlImageWidth = newNodeView.imageWidth
        urlImageHeight = newNodeView.imageHeight
        urlImageRadius = newNodeView.imageRadius
        urlImageAlign = newNodeView.imageAlign
        urlImageNode = newNodeView
        refreshImageUrlSize()
    }

    /**
     * vp→px换算：vp2px返回Option<Length>，UI实例未就绪等场景返回None时不裸解包，
     * 兜底按默认虚拟像素比3.0换算（与markdown_height_estimator.px2vpSafe策略一致）
     */
    func urlComponentWidthPx(): Float64 {
        return match (vp2px(urlComponentWidth.vp)) {
            case Some(pxLen) => pxLen.value
            case None => urlComponentWidth / 3.0
        }
    }

    /**
     * 图片尺寸初始化
     */
    func refreshImageUrlSize(): Unit {
        urlComponentImageWidth = urlComponentWidthPx() // 图片最大宽度单位转换
        // 图片圆角
        let radius = imageSpanBorderRadius(urlImageRadius, urlMarkdownTheme.imageTheme.imageRadiusTopLeft, urlMarkdownTheme.imageTheme.imageRadiusTopRight, urlMarkdownTheme.imageTheme.imageRadiusBottomLeft, urlMarkdownTheme.imageTheme.imageRadiusBottomRight)
        urlRadiusTopLeft =  radius[0] // 图片左上圆角
        urlRadiusTopRight =  radius[1] // 图片右上圆角
        urlRadiusBottomLeft =  radius[2] // 图片左下圆角
        urlRadiusBottomRight =  radius[3] // 图片右下圆角
        urlThemeWidth = widthHeightLength2FloatPx(urlImageWidth, urlMarkdownTheme.imageTheme.imageWidth, urlComponentImageWidth) // 图片设置宽度
        urlThemeHeight = widthHeightLength2FloatPx(urlImageHeight, urlMarkdownTheme.imageTheme.imageHeight, urlComponentImageWidth) // 图片设置高度
        // 图片对齐
        urlHorizontalAlign = if (urlImageAlign.isSome()) {
            urlImageAlign()
        } else {
            HorizontalAlign.Start
        }
        // 对齐ArkUI recalculateImageDimensions：用节点缓存的原始尺寸重算最终宽高（增量刷新时onComplete不回调）
        let urlCachedSize = recalcImageSizeFromCache(urlComponentImageWidth, urlImageNode, urlThemeWidth, urlThemeHeight, urlMarkdownTheme)
        if (urlCachedSize.size == 2) {
            urlWidth = urlCachedSize[0]
            urlHeight = urlCachedSize[1]
        } else {
            // 兜底1：直接复用节点缓存的最终显示宽高
            if (let Some(cacheWidth) <- urlImageNode.imageDisplayWidth) {
                urlWidth = cacheWidth
            } else if (urlComponentImageWidth > 0.0) {
                // 兜底2：控件宽度*图片缩放百分比（对齐ArkUI .width兜底链）
                urlWidth = urlComponentImageWidth * urlMarkdownTheme.imageTheme.imageMaximumWidth
            }
            if (let Some(cacheHeight) <- urlImageNode.imageDisplayHeight) {
                urlHeight = cacheHeight
            }
        }
    }

    /**
     * URL图渲染尺寸（对齐ArkUI imageWidth ?? 占位图尺寸 ?? 0）：加载完成用最终显示宽高；
     * 加载中/加载失败用占位图尺寸（受图片style宽高/主题宽高/最大宽高/占父布局比例/最大宽度比例约束），未配置占位图为0x0
     *
     * @return (宽度px, 高度px)
     */
    func urlRenderSize(): (Float64, Float64) {
        return placeholderRenderSize(urlWidth, urlHeight, urlImageNode, placeholderImageWidth, placeholderImageHeight, urlComponentImageWidth, urlMarkdownTheme)
    }

    func build() {
        Column() {
            Column() {
                // 解构一次读取占位图：条件判断与值绑定同时完成，避免if条件与else分支对@Consume状态
                // 二次读取不一致（销毁/刷新竞态下第二次读为None）抛NoneValueException导致rerender崩溃
                if (let Some(placeholder) <- placeholderPixelMap) {
                    // 已配置占位图：加载前后始终是同一个Image(url).alt(placeholder)节点（对齐ArkUI），
                    // 不按加载态切换分支重建；加载中/失败显示alt，宽高未算出时取占位图显示尺寸
                    Image(urlDestination)
                        .alt(placeholder)
                        .borderRadius(topLeft: urlRadiusTopLeft, topRight: urlRadiusTopRight, bottomLeft: urlRadiusBottomLeft, bottomRight: urlRadiusBottomRight)
                        .borderWidth(urlMarkdownTheme.imageTheme.imageBorderWidth)
                        .borderColor(urlMarkdownTheme.imageTheme.imageBorderColor)
                        .borderStyle(urlMarkdownTheme.imageTheme.imageBorderStyle)
                        .width(urlRenderSize()[0].px)
                        .height(urlRenderSize()[1].px)
                        .objectFit(urlMarkdownTheme.imageTheme.imageFitType)
                        .autoResize(urlMarkdownTheme.imageTheme.imageAutoResize)
                        .constraintSize(maxWidth: imageSpanConstraintMaxWidth(Option<Float64>.None, urlMarkdownTheme.imageTheme.imageMaxWidth), maxHeight: imageMaxHeightLength(urlMarkdownTheme.imageTheme.imageMaxHeight))
                        .onClick {
                            evt => imageSpanOnClick(urlLink, urlImageCallback, urlLinkCallback, urlLinkUrl, urlDestination)
                        }
                        .onComplete {
                            imageLoadResult =>
                                let res = imageWidthAndHeight(
                                    urlComponentWidthPx(),
                                    imageLoadResult.width,
                                    imageLoadResult.height,
                                    urlThemeWidth,
                                    urlThemeHeight,
                                    urlMarkdownTheme.imageTheme.imageMaxWidth,
                                    urlMarkdownTheme.imageTheme.imageMaxHeight,
                                    urlMarkdownTheme.imageTheme.imageFixedRatioWidth,
                                    urlMarkdownTheme.imageTheme.imageMaximumWidth
                                )
                                // 对齐ArkUI applyImageDimensions：自然尺寸先写回节点缓存（最终宽高未算出时，后续控件宽度就绪可凭缓存重算）
                                if (imageLoadResult.width > 0.0 && imageLoadResult.height > 0.0) {
                                    urlImageNode.imageNaturalWidth = Some(imageLoadResult.width)
                                    urlImageNode.imageNaturalHeight = Some(imageLoadResult.height)
                                }
                                // 对齐ArkUI：仅计算结果有效时写回，避免异常结果覆盖已有宽高
                                if (res[0] > 0.0 && res[1] > 0.0) {
                                    urlWidth = res[0]
                                    urlHeight = res[1]
                                    // 对齐ArkUI：最终显示宽高写回节点缓存，供增量刷新复用
                                    cacheImageSizeToNode(urlImageNode, imageLoadResult.width, imageLoadResult.height, res[0], res[1])
                                }
                        }
                } else {
                    // 未配置占位图：直接渲染URL图（宽高未算出时0x0）
                    Image(urlDestination)
                        .borderRadius(topLeft: urlRadiusTopLeft, topRight: urlRadiusTopRight, bottomLeft: urlRadiusBottomLeft, bottomRight: urlRadiusBottomRight)
                        .borderWidth(urlMarkdownTheme.imageTheme.imageBorderWidth)
                        .borderColor(urlMarkdownTheme.imageTheme.imageBorderColor)
                        .borderStyle(urlMarkdownTheme.imageTheme.imageBorderStyle)
                        .width(urlRenderSize()[0].px)
                        .height(urlRenderSize()[1].px)
                        .objectFit(urlMarkdownTheme.imageTheme.imageFitType)
                        .autoResize(urlMarkdownTheme.imageTheme.imageAutoResize)
                        .constraintSize(maxWidth: imageSpanConstraintMaxWidth(Option<Float64>.None, urlMarkdownTheme.imageTheme.imageMaxWidth), maxHeight: imageMaxHeightLength(urlMarkdownTheme.imageTheme.imageMaxHeight))
                        .onClick {
                            evt => imageSpanOnClick(urlLink, urlImageCallback, urlLinkCallback, urlLinkUrl, urlDestination)
                        }
                        .onComplete {
                            imageLoadResult =>
                                let res = imageWidthAndHeight(
                                    urlComponentWidthPx(),
                                    imageLoadResult.width,
                                    imageLoadResult.height,
                                    urlThemeWidth,
                                    urlThemeHeight,
                                    urlMarkdownTheme.imageTheme.imageMaxWidth,
                                    urlMarkdownTheme.imageTheme.imageMaxHeight,
                                    urlMarkdownTheme.imageTheme.imageFixedRatioWidth,
                                    urlMarkdownTheme.imageTheme.imageMaximumWidth
                                )
                                // 对齐ArkUI applyImageDimensions：自然尺寸先写回节点缓存（最终宽高未算出时，后续控件宽度就绪可凭缓存重算）
                                if (imageLoadResult.width > 0.0 && imageLoadResult.height > 0.0) {
                                    urlImageNode.imageNaturalWidth = Some(imageLoadResult.width)
                                    urlImageNode.imageNaturalHeight = Some(imageLoadResult.height)
                                }
                                // 对齐ArkUI：仅计算结果有效时写回，避免异常结果覆盖已有宽高
                                if (res[0] > 0.0 && res[1] > 0.0) {
                                    urlWidth = res[0]
                                    urlHeight = res[1]
                                    // 对齐ArkUI：最终显示宽高写回节点缓存，供增量刷新复用
                                    cacheImageSizeToNode(urlImageNode, imageLoadResult.width, imageLoadResult.height, res[0], res[1])
                                }
                        }
                }
            }
            .alignItems(urlHorizontalAlign)
            // 边距挂在图片容器上（对齐ArkUI：下载按钮在图片下边距之外）
            .margin(top: urlMarkdownTheme.imageTheme.imageMarginTop, right: urlMarkdownTheme.imageTheme.imageMarginRight, bottom: urlMarkdownTheme.imageTheme.imageMarginBottom, left: urlMarkdownTheme.imageTheme.imageMarginLeft)
            if (urlMarkdownTheme.imageTheme.imageDownloadButtonVisible) {
                MarkdownImageDownloadComponent(
                    markdownTheme: urlMarkdownTheme,
                    destination: urlDestination,
                    imageDownloadCallback: urlImageDownloadCallback
                )
            }
        }
    }
}
