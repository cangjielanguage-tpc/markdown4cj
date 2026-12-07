package markdown.components

import ohos.state_macro_manage.*

/**
 * RawFile入参的图片
 */
@Component
public class MarkdownImageRawFileComponent {
    @Prop
    var rawFileMarkdownTheme: MarkdownTheme // markdown配置
    var rawFileDestination: String // 图片链接
    @Prop
    @Watch[refreshRawFileImageSize]
    var rawFileComponentWidth: Float64 // 控件宽度 - 单位vp
    var rawFileImageDownloadCallback: ?(String) -> Unit // 图片下载的点击事件
    var rawFileImageCallback: (String) -> Unit // 图片点击事件
    var rawFileLinkCallback: ?(String) -> Unit // 链接点击事件
    var rawFileLink: Bool // 是否是链接
    var rawFileLinkUrl: Option<String> // 链接URL
    var rawFileImageWidth: Option<Length> // 图片宽度
    var rawFileImageHeight: Option<Length> // 图片高度
    var rawFileImageRadius: Option<Length> // 图片圆角
    var rawFileImageAlign: Option<HorizontalAlign> // 图片对齐方式
    var rawFileImageNode: NodeView // 图片节点（缓存原始尺寸与最终显示宽高，对齐ArkUI item引用）
    @State
    var rawFileImageType: Int64 = 0 // 图片加载 0：开始加载。1：加载成功完成。2：加载失败
    @State
    var rawFileImagePixelMap: Option<PixelMap> = Option<PixelMap>.None // 图片数据
    @Consume
    var placeholderPixelMap: ?PixelMap // 占位图预解码缓存（@Consume自MarkdownComponent，双端同参原尺寸解码）
    @Consume
    var placeholderImageWidth: Float64 // 占位图自然宽（@Consume自MarkdownComponent）- 单位px
    @Consume
    var placeholderImageHeight: Float64 // 占位图自然高（@Consume自MarkdownComponent）- 单位px
    @State
    var rawFileHeight: Float64 = 0.0 // 图片最终高度 - 单位px
    @State
    var rawFileWidth: Float64 = 0.0 // 图片最终宽度 - 单位px
    @State
    var rawFileRadiusTopLeft: Float64 = 0.0 // 图片左上圆角 - 单位vp
    @State
    var rawFileRadiusTopRight: Float64 = 0.0 // 图片右上圆角 - 单位vp
    @State
    var rawFileRadiusBottomLeft: Float64 = 0.0 // 图片左下圆角 - 单位vp
    @State
    var rawFileRadiusBottomRight: Float64 = 0.0 // 图片右下圆角 - 单位vp
    @State
    var rawFileThemeHeight: Option<Float64> = Option<Float64>.None // 图片设置高度 - 单位px
    @State
    var rawFileThemeWidth: Option<Float64> = Option<Float64>.None // 图片设置宽度 - 单位px
    @State
    var rawFileComponentImageWidth: Float64 = 0.0 // 图片最大宽度 - 单位px
    @State
    var rawFileHorizontalAlign: HorizontalAlign = HorizontalAlign.Start // 图片对齐
    var rawFileFut: ?Future<Unit> = Option<Future<Unit>>.None // 解析子线程
    var isAlive: Bool = false // 组件是否存活（销毁后在途解码回调不再回写，防位图泄漏）

    protected override func aboutToAppear(): Unit {
        isAlive = true
        // 注册就地刷新（对齐ArkUI @Watch refreshData）：contentHash变化（nodeHash不变）时
        // 由MarkdownRefreshRegistry回调本组件应用新样式，避免组件实例复用时旧样式残留
        MarkdownRefreshRegistry.register(rawFileImageNode.nodeHash, refreshRawFileImageData)
        refreshRawFileImageSize()
        imageRawFilePixelMap()
    }

    protected override func aboutToDisappear(): Unit {
        isAlive = false
        MarkdownRefreshRegistry.unregister(rawFileImageNode.nodeHash)
        // 清除缓存数据
        rawFileImagePixelMap?.Release()
        rawFileImagePixelMap = Option<PixelMap>.None
        rawFileFut?.cancel()
    }

    /**
     * 就地刷新：更新图片样式成员（样式串属contentHash，nodeHash不变时组件实例复用）
     * 并基于新节点缓存重算显示宽高
     */
    func refreshRawFileImageData(newNodeView: NodeView): Unit {
        rawFileImageWidth = newNodeView.imageWidth
        rawFileImageHeight = newNodeView.imageHeight
        rawFileImageRadius = newNodeView.imageRadius
        rawFileImageAlign = newNodeView.imageAlign
        rawFileImageNode = newNodeView
        refreshRawFileImageSize()
    }

    /**
     * 图片尺寸初始化
     */
    func refreshRawFileImageSize(): Unit {
        rawFileComponentImageWidth = vp2px(rawFileComponentWidth.vp)().value // 图片最大宽度单位转换
        // 图片圆角
        let radius = imageSpanBorderRadius(rawFileImageRadius, rawFileMarkdownTheme.imageTheme.imageRadiusTopLeft, rawFileMarkdownTheme.imageTheme.imageRadiusTopRight, rawFileMarkdownTheme.imageTheme.imageRadiusBottomLeft, rawFileMarkdownTheme.imageTheme.imageRadiusBottomRight)
        rawFileRadiusTopLeft =  radius[0] // 图片左上圆角
        rawFileRadiusTopRight =  radius[1] // 图片右上圆角
        rawFileRadiusBottomLeft =  radius[2] // 图片左下圆角
        rawFileRadiusBottomRight =  radius[3] // 图片右下圆角
        rawFileThemeWidth = widthHeightLength2FloatPx(rawFileImageWidth, rawFileMarkdownTheme.imageTheme.imageWidth, rawFileComponentImageWidth) // 图片设置宽度
        rawFileThemeHeight = widthHeightLength2FloatPx(rawFileImageHeight, rawFileMarkdownTheme.imageTheme.imageHeight, rawFileComponentImageWidth) // 图片设置高度
        // 图片对齐
        rawFileHorizontalAlign = if (rawFileImageAlign.isSome()) {
            rawFileImageAlign()
        } else {
            HorizontalAlign.Start
        }
        // 读取缓存：优先用缓存原始尺寸重算宽高（对齐ArkUI item.imageNaturalWidth复用）
        let rawFileCachedSize = recalcImageSizeFromCache(rawFileComponentImageWidth, rawFileImageNode, rawFileThemeWidth, rawFileThemeHeight, rawFileMarkdownTheme)
        if (rawFileCachedSize.size == 2) {
            rawFileWidth = rawFileCachedSize[0]
            rawFileHeight = rawFileCachedSize[1]
        } else {
            // 兜底1：直接复用节点缓存的最终显示宽高
            if (let Some(cacheWidth) <- rawFileImageNode.imageDisplayWidth) {
                rawFileWidth = cacheWidth
            } else if (rawFileComponentImageWidth > 0.0) {
                // 兜底2：控件宽度*图片缩放百分比（对齐url/callback_url兜底链，消除rawfile系缺失兜底的不对称）
                rawFileWidth = rawFileComponentImageWidth * rawFileMarkdownTheme.imageTheme.imageMaximumWidth
            }
            if (let Some(cacheHeight) <- rawFileImageNode.imageDisplayHeight) {
                rawFileHeight = cacheHeight
            }
        }
    }

    func build() {
        Column() {
            Column() {
                if (rawFileImageType == 1) {
                    // 加载图片
                    Image(rawFileImagePixelMap())
                        .borderRadius(topLeft: rawFileRadiusTopLeft, topRight: rawFileRadiusTopRight, bottomLeft: rawFileRadiusBottomLeft, bottomRight: rawFileRadiusBottomRight)
                        .borderWidth(rawFileMarkdownTheme.imageTheme.imageBorderWidth)
                        .borderColor(rawFileMarkdownTheme.imageTheme.imageBorderColor)
                        .borderStyle(rawFileMarkdownTheme.imageTheme.imageBorderStyle)
                        .width(rawFileRenderSize()[0].px)
                        .height(rawFileRenderSize()[1].px)
                        .objectFit(rawFileMarkdownTheme.imageTheme.imageFitType)
                        .constraintSize(maxWidth: imageSpanConstraintMaxWidth(Option<Float64>.None, rawFileMarkdownTheme.imageTheme.imageMaxWidth), maxHeight: imageMaxHeightLength(rawFileMarkdownTheme.imageTheme.imageMaxHeight))
                        .onClick {
                            evt => imageSpanOnClick(rawFileLink, rawFileImageCallback, rawFileLinkCallback, rawFileLinkUrl, rawFileDestination)
                        }
                }
                if (placeholderPixelMap.isSome() && rawFileImageType != 1) {
                    // 图片占位图：宽高 = 图片最终宽高已算出时沿用，未算出时取占位图尺寸（与原图同一套约束算法）
                    imagePlaceholderComponent(
                        placeholderPixelMap.getOrThrow(),
                        rawFileRenderSize(),
                        rawFileRadiusTopLeft,
                        rawFileRadiusTopRight,
                        rawFileRadiusBottomLeft,
                        rawFileRadiusBottomRight,
                        rawFileMarkdownTheme.imageTheme.imageBorderWidth,
                        rawFileMarkdownTheme.imageTheme.imageBorderColor,
                        rawFileMarkdownTheme.imageTheme.imageBorderStyle,
                        rawFileMarkdownTheme.imageTheme.imageFitType,
                        rawFileMarkdownTheme.imageTheme.imageMaxWidth,
                        rawFileMarkdownTheme.imageTheme.imageMaxHeight
                    )
                }
            }
            .alignItems(rawFileHorizontalAlign)
            // 边距挂在图片容器上（对齐ArkUI：下载按钮在图片下边距之外）
            .margin(top: rawFileMarkdownTheme.imageTheme.imageMarginTop, right: rawFileMarkdownTheme.imageTheme.imageMarginRight, bottom: rawFileMarkdownTheme.imageTheme.imageMarginBottom, left: rawFileMarkdownTheme.imageTheme.imageMarginLeft)
            if (rawFileMarkdownTheme.imageTheme.imageDownloadButtonVisible) {
                MarkdownImageDownloadComponent(
                    markdownTheme: rawFileMarkdownTheme,
                    destination: rawFileDestination,
                    imageDownloadCallback: rawFileImageDownloadCallback
                )
            }
        }
    }

    /**
     * 图片渲染尺寸（对齐ArkUI item.imageWidth ?? 占位图尺寸 ?? 0）：最终宽高已算出沿用，
     * 未算出时取占位图尺寸（受图片style宽高/主题宽高/最大宽高/占父布局比例/最大宽度比例约束），未配置占位图为0x0
     *
     * @return (宽度px, 高度px)
     */
    func rawFileRenderSize(): (Float64, Float64) {
        return placeholderRenderSize(rawFileWidth, rawFileHeight, rawFileImageNode, placeholderImageWidth, placeholderImageHeight, rawFileComponentImageWidth, rawFileMarkdownTheme)
    }

    /**
     * 本地图片加载
     */
    func imageRawFilePixelMap() {
        let callback: (?PixelMap, ?Float64, ?Float64) -> Unit = {
            rawFileImagePixelMap, imageResWidth, imageResHeight => launch {
                if (!isAlive) {
                    // 组件已销毁：释放刚解码的位图，防止死组件回写泄漏
                    rawFileImagePixelMap?.Release()
                    return
                }
                if (rawFileImagePixelMap.isSome() && imageResWidth.isSome() && imageResHeight.isSome()) {
                    // 对齐ArkUI decodeRawFileImage：字节解码成功即显示（不因最终宽高未算出而停留在占位态）
                    // 先换新图再释放旧图：保证重渲染帧不会引用已释放的旧位图
                    let oldPixelMap = this.rawFileImagePixelMap
                    this.rawFileImagePixelMap = rawFileImagePixelMap
                    let res = imageWidthAndHeight(
                        vp2px(rawFileComponentWidth.vp)().value,
                        imageResWidth(),
                        imageResHeight(),
                        rawFileThemeWidth,
                        rawFileThemeHeight,
                        rawFileMarkdownTheme.imageTheme.imageMaxWidth,
                        rawFileMarkdownTheme.imageTheme.imageMaxHeight,
                        rawFileMarkdownTheme.imageTheme.imageFixedRatioWidth,
                        rawFileMarkdownTheme.imageTheme.imageMaximumWidth
                    )
                    // 对齐ArkUI applyImageDimensions：自然尺寸先写回节点缓存（最终宽高未算出时，后续控件宽度就绪可凭缓存重算）
                    rawFileImageNode.imageNaturalWidth = Some(imageResWidth())
                    rawFileImageNode.imageNaturalHeight = Some(imageResHeight())
                    // 对齐ArkUI：仅计算结果有效时写回，避免异常结果覆盖已有宽高
                    if (res[0] > 0.0 && res[1] > 0.0) {
                        rawFileWidth = res[0]
                        rawFileHeight = res[1]
                        cacheImageSizeToNode(rawFileImageNode, imageResWidth(), imageResHeight(), res[0], res[1])
                    }
                    rawFileImageType = 1
                    oldPixelMap?.Release()
                } else {
                    // 解码结果被丢弃（尺寸缺失/失败）：释放位图防泄漏
                    rawFileImagePixelMap?.Release()
                    rawFileImageType = 2
                }
            }
        }
        rawFileFut = MarkdownParseImageUtil.rawfileToPixelmap(
            rawFileDestination,
            rawFileMarkdownTheme.globalTheme.uiAbilityContext,
            rawFileMarkdownTheme.globalTheme.stageContext,
            callback
        )
    }
}
