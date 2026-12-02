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
    @State
    var urlImageType: Int64 = 0 // 图片加载 0：开始加载。1：加载成功完成。2：加载失败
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
     * 图片尺寸初始化
     */
    func refreshImageUrlSize(): Unit {
        urlComponentImageWidth = vp2px(urlComponentWidth.vp)().value // 图片最大宽度单位转换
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

    func build() {
        Column() {
            Column() {
                if (urlImageType == 1) {
                    // 图片加载成功：按 imageWidthAndHeight 重算的最终宽高渲染
                    Image(urlDestination)
                        .borderRadius(topLeft: urlRadiusTopLeft, topRight: urlRadiusTopRight, bottomLeft: urlRadiusBottomLeft, bottomRight: urlRadiusBottomRight)
                        .borderWidth(urlMarkdownTheme.imageTheme.imageBorderWidth)
                        .borderColor(urlMarkdownTheme.imageTheme.imageBorderColor)
                        .borderStyle(urlMarkdownTheme.imageTheme.imageBorderStyle)
                        .width(imageBlockDisplayWidth(urlWidth, urlComponentWidth, urlMarkdownTheme.imageTheme.imageMaximumWidth))
                        .height(urlHeight.px)
                        .objectFit(urlMarkdownTheme.imageTheme.imageFitType)
                        .autoResize(urlMarkdownTheme.imageTheme.imageAutoResize)
                        .constraintSize(maxWidth: imageSpanConstraintMaxWidth(Option<Float64>.None, urlMarkdownTheme.imageTheme.imageMaxWidth), maxHeight: imageMaxHeightLength(urlMarkdownTheme.imageTheme.imageMaxHeight))
                        .onClick {
                            evt => imageSpanOnClick(urlLink, urlImageCallback, urlLinkCallback, urlLinkUrl, urlDestination)
                        }
                        .onComplete {
                            imageLoadResult =>
                                let res = imageWidthAndHeight(
                                    vp2px(urlComponentWidth.vp)().value,
                                    imageLoadResult.width,
                                    imageLoadResult.height,
                                    urlThemeWidth,
                                    urlThemeHeight,
                                    urlMarkdownTheme.imageTheme.imageMaxWidth,
                                    urlMarkdownTheme.imageTheme.imageMaxHeight,
                                    urlMarkdownTheme.imageTheme.imageFixedRatioWidth,
                                    urlMarkdownTheme.imageTheme.imageMaximumWidth
                                )
                                // 对齐ArkUI：仅计算结果有效时写回，避免异常结果覆盖已有宽高
                                if (res[0] > 0.0 && res[1] > 0.0) {
                                    urlWidth = res[0]
                                    urlHeight = res[1]
                                    // 对齐ArkUI：原始尺寸与最终显示宽高写回节点缓存，供增量刷新复用
                                    cacheImageSizeToNode(urlImageNode, imageLoadResult.width, imageLoadResult.height, res[0], res[1])
                                    urlImageType = 1
                                }
                        }
                } else if (urlMarkdownTheme.imageTheme.imagePlaceholder.isSome()) {
                    // 加载中/加载失败：占位图作为alt渲染，对齐ArkUI MarkdownImageBlock的Image(url).alt(placeholder)机制：
                    // width兜底控件宽*imageMaximumWidth，height不设置由alt按占位图资源真实比例自适应，constraintSize钳制最大宽高
                    Image(urlDestination)
                        .alt(urlMarkdownTheme.imageTheme.imagePlaceholder())
                        .borderRadius(topLeft: urlRadiusTopLeft, topRight: urlRadiusTopRight, bottomLeft: urlRadiusBottomLeft, bottomRight: urlRadiusBottomRight)
                        .borderWidth(urlMarkdownTheme.imageTheme.imageBorderWidth)
                        .borderColor(urlMarkdownTheme.imageTheme.imageBorderColor)
                        .borderStyle(urlMarkdownTheme.imageTheme.imageBorderStyle)
                        .width(imageBlockDisplayWidth(0.0, urlComponentWidth, urlMarkdownTheme.imageTheme.imageMaximumWidth))
                        .objectFit(urlMarkdownTheme.imageTheme.imageFitType)
                        .autoResize(urlMarkdownTheme.imageTheme.imageAutoResize)
                        .constraintSize(maxWidth: imageSpanConstraintMaxWidth(Option<Float64>.None, urlMarkdownTheme.imageTheme.imageMaxWidth), maxHeight: imageMaxHeightLength(urlMarkdownTheme.imageTheme.imageMaxHeight))
                        .onClick {
                            evt => imageSpanOnClick(urlLink, urlImageCallback, urlLinkCallback, urlLinkUrl, urlDestination)
                        }
                        .onComplete {
                            imageLoadResult =>
                                let res = imageWidthAndHeight(
                                    vp2px(urlComponentWidth.vp)().value,
                                    imageLoadResult.width,
                                    imageLoadResult.height,
                                    urlThemeWidth,
                                    urlThemeHeight,
                                    urlMarkdownTheme.imageTheme.imageMaxWidth,
                                    urlMarkdownTheme.imageTheme.imageMaxHeight,
                                    urlMarkdownTheme.imageTheme.imageFixedRatioWidth,
                                    urlMarkdownTheme.imageTheme.imageMaximumWidth
                                )
                                // 对齐ArkUI：仅计算结果有效时写回，避免异常结果覆盖已有宽高
                                if (res[0] > 0.0 && res[1] > 0.0) {
                                    urlWidth = res[0]
                                    urlHeight = res[1]
                                    // 对齐ArkUI：原始尺寸与最终显示宽高写回节点缓存，供增量刷新复用
                                    cacheImageSizeToNode(urlImageNode, imageLoadResult.width, imageLoadResult.height, res[0], res[1])
                                    urlImageType = 1
                                }
                        }
                        .onError {
                            imageError => urlImageType = 2
                        }
                } else {
                    // 加载中/加载失败且未配置占位图：维持无alt渲染（兜底宽受constraintSize钳制）
                    Image(urlDestination)
                        .borderRadius(topLeft: urlRadiusTopLeft, topRight: urlRadiusTopRight, bottomLeft: urlRadiusBottomLeft, bottomRight: urlRadiusBottomRight)
                        .borderWidth(urlMarkdownTheme.imageTheme.imageBorderWidth)
                        .borderColor(urlMarkdownTheme.imageTheme.imageBorderColor)
                        .borderStyle(urlMarkdownTheme.imageTheme.imageBorderStyle)
                        .width(imageBlockDisplayWidth(0.0, urlComponentWidth, urlMarkdownTheme.imageTheme.imageMaximumWidth))
                        .objectFit(urlMarkdownTheme.imageTheme.imageFitType)
                        .autoResize(urlMarkdownTheme.imageTheme.imageAutoResize)
                        .constraintSize(maxWidth: imageSpanConstraintMaxWidth(Option<Float64>.None, urlMarkdownTheme.imageTheme.imageMaxWidth), maxHeight: imageMaxHeightLength(urlMarkdownTheme.imageTheme.imageMaxHeight))
                        .onClick {
                            evt => imageSpanOnClick(urlLink, urlImageCallback, urlLinkCallback, urlLinkUrl, urlDestination)
                        }
                        .onComplete {
                            imageLoadResult =>
                                let res = imageWidthAndHeight(
                                    vp2px(urlComponentWidth.vp)().value,
                                    imageLoadResult.width,
                                    imageLoadResult.height,
                                    urlThemeWidth,
                                    urlThemeHeight,
                                    urlMarkdownTheme.imageTheme.imageMaxWidth,
                                    urlMarkdownTheme.imageTheme.imageMaxHeight,
                                    urlMarkdownTheme.imageTheme.imageFixedRatioWidth,
                                    urlMarkdownTheme.imageTheme.imageMaximumWidth
                                )
                                // 对齐ArkUI：仅计算结果有效时写回，避免异常结果覆盖已有宽高
                                if (res[0] > 0.0 && res[1] > 0.0) {
                                    urlWidth = res[0]
                                    urlHeight = res[1]
                                    // 对齐ArkUI：原始尺寸与最终显示宽高写回节点缓存，供增量刷新复用
                                    cacheImageSizeToNode(urlImageNode, imageLoadResult.width, imageLoadResult.height, res[0], res[1])
                                    urlImageType = 1
                                }
                        }
                        .onError {
                            imageError => urlImageType = 2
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
