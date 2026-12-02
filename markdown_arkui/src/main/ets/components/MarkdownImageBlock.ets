import { image } from "@kit.ImageKit"
import { NodeView } from "../model/NodeView"
import { ImageTheme } from "../theme/ImageTheme"
import {
  imageUrlHandle, imageWidthAndHeight, imageStyleWidthPx, imageStyleHeightPx, imageMaxHeightConstraint,
  imageMaxWidthConstraint
} from "../utils/MarkdownUtils"

/**
 * 块级图片控件
 *
 * 当段落/标题仅含单张图片且isImageMixedLayout=false时使用。
 * 以块级Image（非ImageSpan）渲染，支持：
 * - onComplete自动计算宽高
 * - 图片替换回调（imageReplaceCallback）：宿主拦截URL返回原始字节，转为PixelMap渲染
 * - 下载按钮（imageDownloadButtonVisible=true时显示）
 */
@Component
export struct MarkdownImageBlock {
  @Consume placeholderImage: Resource | undefined // 图片占位图（直接透传资源，渲染链路对齐仓颉Image(resource)按autoResize解码）
  @ObjectLink @Watch('refreshData') item: NodeView // 图片节点数据
  @ObjectLink imageTheme: ImageTheme // 图片样式
  @Prop componentWidth: number = 0.0 // 父布局控件宽度
  imageCallback?: (url: string) => void // 图片点击事件
  imageDownloadCallback?: (url: string) => void // 图片下载点击事件
  imageReplaceCallback?: (url: string) => Promise<ArrayBuffer | undefined> // 图片替换回调
  @State replacePixelMap: PixelMap | undefined = undefined // 替换后的PixelMap
  @State replaceFailed: boolean = false // 图片替换失败，回退到URL加载
  private isAlive: boolean = false // 组件是否存活
  private replaceToken: number = 0 // 替换请求令牌（防stale回调覆盖新数据）

  aboutToAppear(): void {
    this.isAlive = true
    this.tryReplaceImage()
    this.recalculateImageDimensions()
  }

  /**
   * 刷新数据
   */
  refreshData(): void {
    if (this.replacePixelMap !== undefined) {
      try {
        this.replacePixelMap.release()
      } catch (e) {
        console.error('ImageBlock replacePixelMap release failed: ' + (e instanceof Error ? e.stack : String(e)))
      }
      this.replacePixelMap = undefined
    }
    this.replaceFailed = false
    this.tryReplaceImage()
    this.recalculateImageDimensions()
  }

  /**
   * 利用已缓存的图片原始宽高（imageNaturalWidth/Height）重新计算最终控件宽高。
   * 增量加载时图片URL不变→Image组件不重新加载→onComplete不回调，
   * 但imageStyleWidth/Height可能已变化，需用缓存的原始尺寸重新算最终尺寸。
   */
  private recalculateImageDimensions(): void {
    if (this.item.imageNaturalWidth === undefined || this.item.imageNaturalHeight === undefined) {
      return
    }
    if (this.item.imageNaturalWidth <= 0 || this.item.imageNaturalHeight <= 0) {
      return
    }
    const effectiveWidth: number = this.componentWidth > 0
      ? this.componentWidth
      : 0
    if (effectiveWidth <= 0) {
      return
    }
    const l = imageWidthAndHeight(
      effectiveWidth,
      this.item.imageNaturalWidth,
      this.item.imageNaturalHeight,
      imageStyleWidthPx(this.item, vp2px(effectiveWidth)) ??
      (this.imageTheme.imageWidth !== undefined ? vp2px(this.imageTheme.imageWidth) : undefined),
      imageStyleHeightPx(this.item, vp2px(effectiveWidth)) ??
      (this.imageTheme.imageHeight !== undefined ? vp2px(this.imageTheme.imageHeight) : undefined),
      this.imageTheme.imageMaxWidth,
      this.imageTheme.imageMaxHeight,
      this.imageTheme.imageFixedRatioWidth,
      this.imageTheme.imageMaximumWidth
    )
    if (l[0] > 0 && l[1] > 0) {
      const newWidth = px2vp(l[0])
      const newHeight = px2vp(l[1])
      if (this.item.imageWidth !== newWidth || this.item.imageHeight !== newHeight) {
        this.item.imageWidth = newWidth
        this.item.imageHeight = newHeight
      }
    }
  }

  /**
   * 统一宽高计算：写回图片原始宽高缓存，并用 imageWidthAndHeight 重算最终显示宽高。
   * URL图onComplete与替换图就绪两条路径共用（对齐仓颉 cacheImageSizeToNode + imageWidthAndHeight）。
   * fallbackRenderWidthPx：componentWidth未测量时用Image组件实际渲染宽度(px)兜底（仅onComplete路径有）。
   */
  private applyImageDimensions(rawWidth: number, rawHeight: number, fallbackRenderWidthPx?: number): void {
    if (rawWidth <= 0 || rawHeight <= 0) {
      return
    }
    this.item.imageNaturalWidth = rawWidth
    this.item.imageNaturalHeight = rawHeight
    const effectiveWidth: number = this.componentWidth > 0
      ? this.componentWidth
      : (fallbackRenderWidthPx !== undefined ? px2vp(fallbackRenderWidthPx) : 0)
    if (effectiveWidth <= 0) {
      return
    }
    const l = imageWidthAndHeight(
      effectiveWidth,
      rawWidth,
      rawHeight,
      imageStyleWidthPx(this.item, vp2px(effectiveWidth)) ??
      (this.imageTheme.imageWidth !== undefined ? vp2px(this.imageTheme.imageWidth) : undefined),
      imageStyleHeightPx(this.item, vp2px(effectiveWidth)) ??
      (this.imageTheme.imageHeight !== undefined ? vp2px(this.imageTheme.imageHeight) : undefined),
      this.imageTheme.imageMaxWidth,
      this.imageTheme.imageMaxHeight,
      this.imageTheme.imageFixedRatioWidth,
      this.imageTheme.imageMaximumWidth
    )
    if (l[0] > 0 && l[1] > 0) {
      const newWidth = px2vp(l[0])
      const newHeight = px2vp(l[1])
      if (this.item.imageWidth !== newWidth || this.item.imageHeight !== newHeight) {
        this.item.imageWidth = newWidth
        this.item.imageHeight = newHeight
      }
    }
  }

  aboutToDisappear(): void {
    this.isAlive = false
    if (this.replacePixelMap !== undefined) {
      try {
        this.replacePixelMap.release()
      } catch (e) {
        console.error('ImageBlock replacePixelMap release failed: ' + (e instanceof Error ? e.stack : String(e)))
      }
      this.replacePixelMap = undefined
    }
  }

  build() {
    Column() {
      Column() {
        if (this.replacePixelMap !== undefined) {
          Image(this.replacePixelMap)
            .alt(this.placeholderImage)
            .margin({
              top: this.imageTheme.imageMarginTop,
              right: this.imageTheme.imageMarginRight,
              bottom: this.imageTheme.imageMarginBottom,
              left: this.imageTheme.imageMarginLeft
            })
            .borderRadius({
              topLeft: this.item.imageRadius ?? this.imageTheme.imageRadiusTopLeft,
              topRight: this.item.imageRadius ?? this.imageTheme.imageRadiusTopRight,
              bottomLeft: this.item.imageRadius ?? this.imageTheme.imageRadiusBottomLeft,
              bottomRight: this.item.imageRadius ?? this.imageTheme.imageRadiusBottomRight
            })
            .borderWidth(this.imageTheme.imageBorderWidth)
            .borderColor(this.imageTheme.imageBorderColor)
            .borderStyle(this.imageTheme.imageBorderStyle)
            .width(this.item.imageWidth ?? (this.componentWidth > 0 ? this.componentWidth * this.imageTheme.imageMaximumWidth : undefined))
            .height(this.item.imageHeight)
            .objectFit(this.imageTheme.imageFitType)
            .autoResize(this.imageTheme.imageAutoResize)
            .constraintSize({
              maxWidth: imageMaxWidthConstraint(this.imageTheme.imageMaxWidth),
              maxHeight: imageMaxHeightConstraint(this.imageTheme.imageMaxHeight)
            })
            .onClick(() => {
              this.imageCallback?.(this.item.imageUrl ?? "")
            })
            .onComplete((imageLoadResult) => {
              if (imageLoadResult === undefined || imageLoadResult === null) {
                return
              }
              this.applyImageDimensions(imageLoadResult.width, imageLoadResult.height, imageLoadResult.componentWidth)
            })
        } else if (this.imageReplaceCallback === undefined || this.replaceFailed) {
          // 未配置图片替换 或 替换失败 → 直接用URL加载
          Image(imageUrlHandle(this.item.imageUrl))
            .alt(this.placeholderImage)
            .margin({
              top: this.imageTheme.imageMarginTop,
              right: this.imageTheme.imageMarginRight,
              bottom: this.imageTheme.imageMarginBottom,
              left: this.imageTheme.imageMarginLeft
            })
            .borderRadius({
              topLeft: this.item.imageRadius ?? this.imageTheme.imageRadiusTopLeft,
              topRight: this.item.imageRadius ?? this.imageTheme.imageRadiusTopRight,
              bottomLeft: this.item.imageRadius ?? this.imageTheme.imageRadiusBottomLeft,
              bottomRight: this.item.imageRadius ?? this.imageTheme.imageRadiusBottomRight
            })
            .borderWidth(this.imageTheme.imageBorderWidth)
            .borderColor(this.imageTheme.imageBorderColor)
            .borderStyle(this.imageTheme.imageBorderStyle)
            .width(this.item.imageWidth ?? (this.componentWidth > 0 ? this.componentWidth * this.imageTheme.imageMaximumWidth : undefined))
            .height(this.item.imageHeight)
            .objectFit(this.imageTheme.imageFitType)
            .autoResize(this.imageTheme.imageAutoResize)
            .constraintSize({
              maxWidth: imageMaxWidthConstraint(this.imageTheme.imageMaxWidth),
              maxHeight: imageMaxHeightConstraint(this.imageTheme.imageMaxHeight)
            })
            .onClick(() => {
              this.imageCallback?.(this.item.imageUrl ?? "")
            })
            .onComplete((imageLoadResult) => {
              if (imageLoadResult === undefined || imageLoadResult === null) {
                return
              }
              this.applyImageDimensions(imageLoadResult.width, imageLoadResult.height, imageLoadResult.componentWidth)
            })
        } else {
          // 图片替换中 → 仅显示占位图，避免先渲染URL图片再切换导致闪屏
          if (this.placeholderImage !== undefined) {
            Image(this.placeholderImage)
              .margin({
                top: this.imageTheme.imageMarginTop,
                right: this.imageTheme.imageMarginRight,
                bottom: this.imageTheme.imageMarginBottom,
                left: this.imageTheme.imageMarginLeft
              })
              .borderRadius({
                topLeft: this.item.imageRadius ?? this.imageTheme.imageRadiusTopLeft,
                topRight: this.item.imageRadius ?? this.imageTheme.imageRadiusTopRight,
                bottomLeft: this.item.imageRadius ?? this.imageTheme.imageRadiusBottomLeft,
                bottomRight: this.item.imageRadius ?? this.imageTheme.imageRadiusBottomRight
              })
              .borderWidth(this.imageTheme.imageBorderWidth)
              .borderColor(this.imageTheme.imageBorderColor)
              .borderStyle(this.imageTheme.imageBorderStyle)
              .width(this.item.imageWidth ?? (this.componentWidth > 0 ? this.componentWidth * this.imageTheme.imageMaximumWidth : undefined))
              .height(this.item.imageHeight)
              .objectFit(this.imageTheme.imageFitType)
              .constraintSize({
                maxWidth: imageMaxWidthConstraint(this.imageTheme.imageMaxWidth),
                maxHeight: imageMaxHeightConstraint(this.imageTheme.imageMaxHeight)
              })
          }
        }

      }
      .alignItems(this.item.imageAlign ?? HorizontalAlign.Start) // 图片对齐：节点值优先，未设置时默认Start（对齐仓颉内层图片容器 urlHorizontalAlign）

      if (this.imageTheme.imageDownloadButtonVisible) {
        this.downloadButtonComponent()
      }
    }
    .alignItems(HorizontalAlign.Center) // 对齐仓颉：外层Column默认Center，下载按钮相对图片水平居中
  }

  /**
   * 下载按钮
   */
  @Builder
  downloadButtonComponent() {
    Row() {
      if (this.imageTheme.imageDownloadButtonIcon !== undefined) {
        Image(this.imageTheme.imageDownloadButtonIcon)
          .width(this.imageTheme.imageDownloadButtonIconWidth)
          .height(this.imageTheme.imageDownloadButtonIconHeight)
          .objectFit(ImageFit.Contain)
          .fillColor(this.imageTheme.imageDownloadButtonTextFontColor as ResourceColor)
      }

      Blank()
        .width(this.imageTheme.imageDownloadButtonIconTextGap)
        .visibility(this.imageTheme.imageDownloadButtonIcon !== undefined ? Visibility.Visible : Visibility.None)

      Text(this.imageTheme.imageDownloadButtonText)
        .fontFamily(this.imageTheme.imageDownloadButtonTextFontFamily)
        .fontSize(this.imageTheme.imageDownloadButtonTextFontSize)
        .fontWeight(this.imageTheme.imageDownloadButtonTextFontWeight)
        .fontStyle(this.imageTheme.imageDownloadButtonTextFontStyle)
        .fontColor(this.imageTheme.imageDownloadButtonTextFontColor)
        .lineHeight(this.imageTheme.imageDownloadButtonTextLineHeight)
        .align(Alignment.Center)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width(this.imageTheme.imageDownloadButtonWidth)
    .height(this.imageTheme.imageDownloadButtonHeight)
    .borderRadius({
      topLeft: this.imageTheme.imageDownloadButtonRadiusTopLeft,
      topRight: this.imageTheme.imageDownloadButtonRadiusTopRight,
      bottomLeft: this.imageTheme.imageDownloadButtonRadiusBottomLeft,
      bottomRight: this.imageTheme.imageDownloadButtonRadiusBottomRight
    })
    .backgroundColor(this.imageTheme.imageDownloadButtonBackgroundColor)
    .margin({ top: this.imageTheme.imageBottomLayoutMarginTop })
    .justifyContent(FlexAlign.Center)
    .alignItems(VerticalAlign.Center)
    .onClick(() => {
      this.imageDownloadCallback?.(this.item.imageUrl ?? "")
    })
  }

  /**
   * 尝试用imageReplaceCallback替换图片
   * 宿主返回原始字节→转为PixelMap→渲染替换后的图片；失败则回退到URL加载
   */
  private tryReplaceImage(): void {
    if (this.imageReplaceCallback === undefined) {
      return
    }
    if (this.item.imageUrl === undefined) {
      this.replaceFailed = true
      return
    }
    const myToken = ++this.replaceToken
    this.imageReplaceCallback(this.item.imageUrl).then((buffer: ArrayBuffer | undefined) => {
      if (!this.isAlive) {
        return
      }
      if (buffer === undefined || myToken !== this.replaceToken) {
        if (myToken === this.replaceToken) {
          this.replaceFailed = true
        }
        return
      }
      const imageSource: image.ImageSource = image.createImageSource(buffer)
      imageSource.createPixelMap().then((pm: PixelMap) => {
        try {
          imageSource.release()
        } catch (e) {
          console.error('ImageBlock imageSource release failed: ' + (e instanceof Error ? e.stack : String(e)))
        }
        if (!this.isAlive || myToken !== this.replaceToken) {
          try {
            pm.release()
          } catch (e) {
            console.error('ImageBlock pm release failed: ' + (e instanceof Error ? e.stack : String(e)))
          }
          return
        }
        if (this.replacePixelMap !== undefined) {
          try {
            this.replacePixelMap.release()
          } catch (e) {
            console.error('ImageBlock replacePixelMap release failed: ' + (e instanceof Error ? e.stack : String(e)))
          }
        }
        this.replacePixelMap = pm
        // 对齐仓颉 imageCallbackPixelmap：用替换图自身原始宽高重算最终显示尺寸并写回节点缓存
        //（替换图与原URL图宽高比可能不同，沿用原图尺寸会拉伸变形；写回imageNatural*供增量刷新复用）
        const pmInfo = pm.getImageInfoSync()
        this.applyImageDimensions(pmInfo.size.width, pmInfo.size.height)
      }).catch((e: Error) => {
        console.error('ImageBlock createPixelMap failed: ' + (e instanceof Error ? e.stack : String(e)))
        try {
          imageSource.release()
        } catch (err) {
          console.error('ImageBlock imageSource release failed: ' + (err instanceof Error ? err.stack : String(err)))
        }
        if (this.isAlive && myToken === this.replaceToken) {
          this.replaceFailed = true
        }
      })
    }).catch((e: Error) => {
      console.error('ImageBlock imageReplaceCallback failed: ' + (e instanceof Error ? e.stack : String(e)))
      if (this.isAlive && myToken === this.replaceToken) {
        this.replaceFailed = true
      }
    })
  }
}
