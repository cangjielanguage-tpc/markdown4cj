import { image } from "@kit.ImageKit"
import { queuedGetRawFileContent } from "../utils/MarkdownUtils"
import { NodeView } from "../model/NodeView"
import { ImageTheme } from "../theme/ImageTheme"
import {
  imageUrlHandle, imageWidthAndHeight, imageStyleWidthPx, imageStyleHeightPx, imageMaxHeightConstraint,
  imageMaxWidthConstraint, resolveRawfilePath, placeholderSpanSize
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
  @Consume placeholderImage: PixelMap | undefined // 图片占位图（预解码PixelMap：双端同参数原尺寸解码后1:1渲染，规避两端Image组件各自降采样的线条灰度差异）
  @Consume placeholderImageWidth: number = 0 // 占位图自然宽（vp）
  @Consume placeholderImageHeight: number = 0 // 占位图自然高（vp）
  @ObjectLink @Watch('refreshData') item: NodeView // 图片节点数据
  @ObjectLink imageTheme: ImageTheme // 图片样式
  @Prop componentWidth: number = 0.0 // 父布局控件宽度
  // 占位图显示尺寸[宽,高]（vp）：与行内图片同一算法，图片style/主题宽高与最大宽高约束同原图计算
  private placeholderSize(): number[] {
    return placeholderSpanSize(this.item, this.placeholderImageWidth, this.placeholderImageHeight, this.componentWidth,
      this.imageTheme.imageWidth, this.imageTheme.imageHeight, this.imageTheme.imageMaxWidth,
      this.imageTheme.imageMaxHeight, this.imageTheme.imageFixedRatioWidth, this.imageTheme.imageMaximumWidth)
  }
  imageCallback?: (url: string) => void // 图片点击事件
  imageDownloadCallback?: (url: string) => void // 图片下载点击事件
  imageReplaceCallback?: (url: string) => Promise<ArrayBuffer | undefined> // 图片替换回调
  @State replacePixelMap: PixelMap | undefined = undefined // 替换后的PixelMap
  @State replaceFailed: boolean = false // 图片替换失败，回退到URL加载
  @State rawFileImagePixelMap: image.PixelMap | undefined = undefined // 本地图片字节预解码PixelMap（对齐仓颉rawfile组件：字节原尺寸解码后1:1渲染，替代$rawfile句柄解码）
  @State rawFileImageType: number = 0 // 本地图片解码状态 0：解码中。1：成功。2：失败
  private isAlive: boolean = false // 组件是否存活
  private replaceToken: number = 0 // 替换请求令牌（防stale回调覆盖新数据）

  aboutToAppear(): void {
    this.isAlive = true
    this.tryReplaceImage()
    this.decodeRawFileImage()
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
    if (this.rawFileImagePixelMap !== undefined) {
      try {
        this.rawFileImagePixelMap.release()
      } catch (e) {
        console.error('ImageBlock rawFileImagePixelMap release failed: ' + (e instanceof Error ? e.stack : String(e)))
      }
      this.rawFileImagePixelMap = undefined
    }
  }

  /**
   * 本地图片字节预解码（对齐仓颉 rawfileToPixelmap：getRawFileContent → createImageSource →
   * createPixelMap() 无desiredSize原尺寸解码，与仓颉位图逐字节一致，消除$rawfile句柄
   * autoResize解码与仓颉字节解码的采样差异）。URL图片直接返回走Image(url)通道。
   */
  private async decodeRawFileImage(): Promise<void> {
    const url = this.item.imageUrl ?? ""
    if (!(url.startsWith('./') || url.startsWith('../'))) {
      return
    }
    const path = resolveRawfilePath(url)
    if (path === "") {
      return // 非法路径走占位图分支，不解码
    }
    try {
      // 显示不依赖此解码（渲染链兜底Image($rawfile)）；解码仅用于PixelMap复用与尺寸预测量，失败走占位图分支
      const bytes = await queuedGetRawFileContent(getContext(this).resourceManager, path)
      const source: image.ImageSource = image.createImageSource(new Uint8Array(bytes).slice(0, bytes.byteLength).buffer as ArrayBuffer) // 与占位图成功路径逐字节一致：Uint8Array.slice拷贝出引擎侧新ArrayBuffer
      const pm: image.PixelMap = await source.createPixelMap()
      await source.release()
      if (!this.isAlive) {
        pm.release()
        return
      }
      const info = pm.getImageInfoSync()
      this.rawFileImagePixelMap = pm
      this.rawFileImageType = 1
      // 对齐仓颉rawfile组件：字节解码自带尺寸，直接走统一宽高算法（无需等Image onComplete）
      this.applyImageDimensions(info.size.width, info.size.height)
    } catch (e) {
      this.rawFileImageType = 2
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
            .width(this.item.imageWidth ?? ((this.placeholderImage !== undefined) ? this.placeholderSize()[0] : 0))
            .height(this.item.imageHeight ?? ((this.placeholderImage !== undefined) ? this.placeholderSize()[1] : 0))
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
        } else if (imageUrlHandle(this.item.imageUrl) === undefined) {
          // 非法rawfile路径（含".."段）：直接走占位图分支，不渲染Image（对齐仓颉resolveRawfilePath拒绝语义）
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
              .width(this.item.imageWidth ?? ((this.placeholderImage !== undefined) ? this.placeholderSize()[0] : 0))
              .height(this.item.imageHeight ?? ((this.placeholderImage !== undefined) ? this.placeholderSize()[1] : 0))
              .objectFit(this.imageTheme.imageFitType)
              .constraintSize({
                maxWidth: imageMaxWidthConstraint(this.imageTheme.imageMaxWidth),
                maxHeight: imageMaxHeightConstraint(this.imageTheme.imageMaxHeight)
              })
          }
        } else if (this.item.imageUrl !== undefined &&
          (this.item.imageUrl.startsWith('./') || this.item.imageUrl.startsWith('../'))) {
          // 本地图片：字节预解码PixelMap渲染（对齐仓颉rawfile/callback_rawfile组件的三态语义）
          if (this.imageReplaceCallback === undefined || this.replaceFailed) {
            // 未配置替换 或 替换失败 → 渲染解码后的本地图；未就绪/失败时显示占位图
            if (this.rawFileImageType == 1 && this.rawFileImagePixelMap !== undefined) {
              Image(this.rawFileImagePixelMap)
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
                .width(this.item.imageWidth ?? ((this.placeholderImage !== undefined) ? this.placeholderSize()[0] : 0))
                .height(this.item.imageHeight ?? ((this.placeholderImage !== undefined) ? this.placeholderSize()[1] : 0))
                .objectFit(this.imageTheme.imageFitType)
                .constraintSize({
                  maxWidth: imageMaxWidthConstraint(this.imageTheme.imageMaxWidth),
                  maxHeight: imageMaxHeightConstraint(this.imageTheme.imageMaxHeight)
                })
                .onClick(() => {
                  this.imageCallback?.(this.item.imageUrl ?? "")
                })
            } else {
              // 解码中(type==0)/失败(type==2) → 占位图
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
                  .width(this.item.imageWidth ?? ((this.placeholderImage !== undefined) ? this.placeholderSize()[0] : 0))
                  .height(this.item.imageHeight ?? ((this.placeholderImage !== undefined) ? this.placeholderSize()[1] : 0))
                  .objectFit(this.imageTheme.imageFitType)
                  .constraintSize({
                    maxWidth: imageMaxWidthConstraint(this.imageTheme.imageMaxWidth),
                    maxHeight: imageMaxHeightConstraint(this.imageTheme.imageMaxHeight)
                  })
              }
            }
          } else {
            // 替换进行中 → 仅显示占位图（对齐仓颉callback_rawfile替换中分支）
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
                .width(this.item.imageWidth ?? ((this.placeholderImage !== undefined) ? this.placeholderSize()[0] : 0))
                .height(this.item.imageHeight ?? ((this.placeholderImage !== undefined) ? this.placeholderSize()[1] : 0))
                .objectFit(this.imageTheme.imageFitType)
                .constraintSize({
                  maxWidth: imageMaxWidthConstraint(this.imageTheme.imageMaxWidth),
                  maxHeight: imageMaxHeightConstraint(this.imageTheme.imageMaxHeight)
                })
            }
          }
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
            .width(this.item.imageWidth ?? ((this.placeholderImage !== undefined) ? this.placeholderSize()[0] : 0))
            .height(this.item.imageHeight ?? ((this.placeholderImage !== undefined) ? this.placeholderSize()[1] : 0))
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
              .width(this.item.imageWidth ?? ((this.placeholderImage !== undefined) ? this.placeholderSize()[0] : 0))
              .height(this.item.imageHeight ?? ((this.placeholderImage !== undefined) ? this.placeholderSize()[1] : 0))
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
      const imageSource: image.ImageSource = image.createImageSource(new Uint8Array(buffer).slice(0, buffer.byteLength).buffer as ArrayBuffer) // 与占位图成功路径逐字节一致：Uint8Array.slice拷贝出引擎侧新ArrayBuffer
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
