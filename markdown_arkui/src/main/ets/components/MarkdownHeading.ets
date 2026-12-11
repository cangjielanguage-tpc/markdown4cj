import { image } from "@kit.ImageKit"
import { queuedGetRawFileContent } from "../utils/MarkdownUtils"
import { BusinessError } from '@kit.BasicServicesKit'
import { resourceColorToNumber, LINK_ICON_TYPE_CIRCLE, LINK_ICON_TYPE_RECT, LINK_ICON_TYPE_NONE, COLOR_FFE0E0E0,
  COLOR_FF4A90E2,
  COLOR_TRANSPARENT,
  COLOR_FF808080,
  COLOR_FF191919,
  COLOR_FFF5F2F0,
  COLOR_WHITE} from "../base/Constants"
import { latexStringToImage, LatexMathColorFormat } from "@cangjie-tpc/formula_hybrid"
import {
  headingBackgroundColor,
  headingMarginBottom,
  headingMarginLeft,
  headingMarginRight,
  headingMarginTop,
  headingPaddingBottom,
  headingPaddingLeft,
  headingPaddingRight,
  headingPaddingTop,
  spanBackgroundColor,
  spanBaselineOffset,
  spanDecoration,
  spanFontColor,
  spanFontFamily,
  spanFontSize,
  spanFontStyle,
  spanFontWeight,
  spanLetterSpacing,
  spanLineHeight,
} from '../utils/MarkdownThemeUtils'
import { NodeView } from '../model/NodeView'
import { LatexParseQueue } from '../model/LatexParseQueue'
import { MarkdownTheme } from '../theme/MarkdownTheme'
import { SelectionRange } from '../model/SelectionRange'
import {
  buildInlineItemKey,
  imageUrlHandle,
  resolveRawfilePath,
  imageWidthAndHeight,
  placeholderSpanSize,
  imageMaxHeightConstraint,
  imageMaxWidthConstraint,
  imageStyleWidthPx,
  imageStyleHeightPx,
  spanSoftLineBreak
} from '../utils/MarkdownUtils'
import {
  generateLinkIconPixelMap,
  computeLinkIconInfo,
  LinkIconResult
} from '../utils/MarkdownLinkIconGenerator'
import { MarkdownImageBlock } from './MarkdownImageBlock'
import display from '@ohos.display'
import { text } from '@kit.ArkGraphics2D'
import { MarkdownHighlightParagraph } from '../configs/MarkdownHighlightParagraph'
import { PromptAction } from '@kit.ArkUI'
import { MarkdownExposureEvent } from '../model/MarkdownExposureEvent'
import {
  computeLinkRanges,
  computeLinkBoxes,
  evaluateLinkExposure,
  ParagraphViewport
} from '../utils/MarkdownExposureUtils'
import { MarkdownVisibleRectHolder, MarkdownVisibleRectSnapshot } from '../model/MarkdownVisibleRectHolder'
import { MarkdownExposureAttributeModifier } from '../utils/MarkdownExposureAttributeModifier'
import { MarkdownNodeRectReader } from '../utils/MarkdownNodeRectReader'
import { pasteboard } from "@kit.BasicServicesKit"

/**
 * 标题控件
 */
@Component
export struct MarkdownHeading {
  @Consume isLatexMathEnabled: boolean // 数学公式插件是否启用
  @Consume placeholderImage: PixelMap | undefined // 预解码占位图（恢复61b85d60引入的行内占位图行为：ImageSpan.alt显示预解码PixelMap）
  @Consume placeholderImageWidth: number = 0 // 占位图自然宽（vp）
  @Consume placeholderImageHeight: number = 0 // 占位图自然高（vp）

  // 行内图片加载失败时的占位图尺寸[宽,高]（vp）：图片style/主题宽高与最大宽高约束同原图计算
  private spanPlaceholderSize(item: NodeView): number[] {
    return placeholderSpanSize(item, this.placeholderImageWidth, this.placeholderImageHeight, this.componentWidth,
      this.theme.imageTheme.imageWidth, this.theme.imageTheme.imageHeight, this.theme.imageTheme.imageMaxWidth,
      this.theme.imageTheme.imageMaxHeight, this.theme.imageTheme.imageFixedRatioWidth, this.theme.imageTheme.imageMaximumWidth)
  }
  // CJMarkdown 根节点可见矩形（页面坐标系 px）。链接曝光裁剪窗口=标题全局rect与该矩形求交，
  // 替代整屏高度——避免标题被标题栏/面板/系统栏遮挡时仍判可见（过报）。
  @Consume('mdVisibleRectHolder') visibleRectHolder: MarkdownVisibleRectHolder
  @ObjectLink @Watch('refreshData') node: NodeView // 标题自身节点数据
  @ObjectLink @Watch('onThemeChanged') theme: MarkdownTheme // 聚合主题（方案二：18个子主题收敛为1个@ObjectLink，普通样式走声明式链路，派生资源按代次差分分类刷新）
  @ObjectLink markdownHighlightParagraph: MarkdownHighlightParagraph // 段落高亮配置
  @Prop componentWidth: number = 0.0 // 父布局控件宽度
  textCopyCallback?: (text: string) => void // 文本复制的点击事件
  footnoteCallback?: (index: string) => void // 脚注点击事件
  tocCallback?: (index: number) => void // TOC/标题ID点击事件
  linkCallback?: (url: string) => void // 链接点击事件
  imageCallback?: (url: string) => void // 图片点击事件
  imageDownloadCallback?: (url: string) => void // 图片下载点击事件
  imageReplaceCallback?: (url: string) => Promise<ArrayBuffer | undefined> // 图片替换回调
  latexImageCallback?: (data: ArrayBuffer, height: number, width: number) => void // 数学公式图片点击事件
  latexStrCallback: (str: string) => string = (str: string) => str // 数学公式数据处理事件
  customLongPressCallback?: (str: string) => void = undefined // 自定义长按事件
  @State @Watch('onListChanged') list: NodeView[] = [] // 标题子节点数据源
  private isAlive: boolean = true // 组件是否存活
  // —— 曝光统计（与 MarkdownParagraph 同构） ——
  elementExposureCallback?: (event: MarkdownExposureEvent) => void // 元素曝光回调（透传）
  exposureThreshold: number = 0.5 // 曝光阈值（透传）
  private textController: TextController = new TextController() // 标题Text控制器，用于getRectsForRange拿链接矩形
  private httpLinks: NodeView[] = [] // 标题内参与曝光的http链接（含rangeStart/rangeEnd）
  private httpLinksDirty: boolean = true // httpLinks 是否需重算（首次/config同步后/refreshData后置脏）
  private linkBoxes: Array<Array<text.TextBox>> = [] // 与httpLinks一一对应的链接渲染矩形（滚动期复用，不重算）
  private linkBoxesDirty: boolean = true // linkBoxes 是否需重算（内容/尺寸变化才置脏）
  private headingId: string = '' // 标题Text组件id：曝光评估时 FrameNode 句柄直读定位用
  private rectReader: MarkdownNodeRectReader = new MarkdownNodeRectReader() // 句柄缓存直读器：首次按id取FrameNode句柄，之后O(1)直读窗口矩形（px），无Inspector全树查找
  private exposureTimerId: number = -1 // 曝光评估防抖定时器
  @State exposureModifier: MarkdownExposureAttributeModifier = new MarkdownExposureAttributeModifier() // 曝光回调条件注册（未启用曝光零注册零税）
  private exposureRegistered: boolean = false // modifier 当前是否已按"启用"注册（翻转检测用）
  // 标题在屏可见视口相关：标题全局rect ∩ CJMarkdown根可见矩形（页面坐标系px）→ 平移到Text原点
  private screenHeightPx: number = 0 // 屏幕高度（px，兜底用：visibleRectHolder未就绪时退化裁剪窗口）
  // CJMarkdown根可见矩形变化监听器（滚动/根尺寸变化时重算曝光）。aboutToAppear注册/aboutToDisappear注销。
  private visibleRectListener: (r: MarkdownVisibleRectSnapshot) => void = () => {}

  @State textBackgroundColor: ResourceColor = COLOR_TRANSPARENT // 被长按段落实时背景颜色
  @State selectBackgroundColor: ResourceColor = COLOR_FF4A90E2 // 选中文本的背景颜色
  @State selection: SelectionRange = new SelectionRange(0, 0) // 选中文本起止（方案4.1：两个@State收敛为单状态值，整体替换实例触发一次刷新）
  private lastTheme: MarkdownTheme | undefined = undefined // 聚合主题实例基线（实例替换时重建代次基线，避免跨实例代次差分误判）
  private lastPlainVersion: number = -1 // 上次处理的普通样式总代次
  private lastLinkVersion: number = -1 // 上次处理的链接图标样式代次
  private lastLatexVersion: number = -1 // 上次处理的公式样式代次
  private lastImageVersion: number = -1 // 上次处理的图片样式代次
  private imageNaturalSizes: Map<string, number[]> = new Map() // 图片自然尺寸缓存（url→[宽,高]px），主题变化重算显示尺寸兜底用
  private promptAction: PromptAction = this.getUIContext().getPromptAction()
  private delayTime: number = 300 // 自定义菜单关闭延时时间（毫秒）
  private timerId: number = -1 // 自定义菜单关闭延时定时器 ID
  @State @Watch('onParamChange') needHideMenu: boolean = false // 需要监听的条件参数
  paragraphHeadingAnimationStart?: () => void // 段落动画开始回调
  paragraphHeadingAnimationEnd?: () => void // 段落动画结束回调

  // 是否启用元素曝光统计：仅当 elementExposureCallback 已设置时为 true。
  // 未设回调时短路掉 computeLinkRanges/getRectsForRange/监听器等，省 CPU。
  // 用方法而非 getter：@Component struct 内 `private get exposureEnabled` 在运行时返回 undefined
  //（实测 cbSet=true enabled=undefined），导致运行时门控永久判 false、整条链路死。
  private isExposureEnabled(): boolean {
    return this.elementExposureCallback !== undefined
  }

  aboutToAppear(): void {
    this.headingId = 'md-h-' + this.node.nodeHash // 组件id：供曝光评估的句柄直读定位
    this.rectReader.attach(this.headingId) // 直读器绑定组件id（句柄延迟到首次read时惰性获取）
    for (const child of this.node.children) {
      if (child.nodeType === "LatexMathNode" && child.latexPixelMap === undefined && child.latexIsLoading) {
        child.latexIsLoading = false
      }
    }
    // 聚合主题代次基线：onThemeChanged 按差分判断类别变化，首次建立基线避免把历史代次误判为新变化
    this.lastTheme = this.theme
    this.lastPlainVersion = this.theme.renderPlainVersion
    this.lastLinkVersion = this.theme.renderLinkVersion
    this.lastLatexVersion = this.theme.renderLatexVersion
    this.lastImageVersion = this.theme.renderImageVersion
    this.refreshData() // 首次加载
    // 监听器无条件注册：aboutToAppear 时刻 config 可能尚未与父组件同步（详情页在自身 aboutToAppear
    // 才给 markdownConfiguration 赋带回调的新对象），此刻 elementExposureCallback 可能是 undefined。
    // 若在此一次性门控会永久判 false。改为无条件注册，由 scheduleExposure/回调内部按运行时
    // exposureEnabled 短路。与 MarkdownParagraph/MarkdownTableCell 对称。
    this.visibleRectListener = (_r) => {
      this.scheduleExposure()
    }
    this.visibleRectHolder.addListener(this.visibleRectListener)
  }

  aboutToDisappear(): void {
    this.isAlive = false
    this.imageNaturalSizes.clear() // 图片自然尺寸缓存随组件销毁释放
    // 监听器在 aboutToAppear 无条件注册，故此处无条件移除（removeListener 对未注册者是 no-op，安全）
    this.visibleRectHolder.removeListener(this.visibleRectListener)
    if (this.exposureTimerId !== -1) {
      clearTimeout(this.exposureTimerId)
      this.exposureTimerId = -1
    }
    if (this.timerId !== -1) {
      clearTimeout(this.timerId)
      this.timerId = -1
    }
    // 组件回收时，对当前可见的链接补发一次 visible=false（保证显示/消失成对），再重置标志。
    // 按运行时 exposureEnabled 门控：没回调则 httpLinks 恒空、无可见链接，跳过。
    if (this.isExposureEnabled()) {
      for (const link of this.httpLinks) {
        if (link.isLinkVisible()) {
          link.markLinkHidden()
          this.elementExposureCallback?.({ eventType: 'link', visible: false, data: link.linkUrl ?? '' })
        }
      }
    }
  }

  build() {
    this.headingColumn()
  }

  /**
   * 标题Column
   * 注意：顶层ForEach直接引用this.list(@State)，不通过@Builder参数传递
   * 因为@Builder参数会创建本地副本，导致@State变化无法同步到ForEach
   *
   * 层级结构：Row(背景/边距/转场动画) > Column(layoutWeight(1)撑满父内容区) > Text+下划线。
   * layoutWeight(1)使内层Column精确撑满「父宽-当前标题级别水平margin」，与仓颉库标题渲染一致
   * （此前曾压缩为单Column+blockFillWidth(calc)方案，calc百分比基数解析比layoutWeight
   * 撑满少约3.4vp，标题容器宽度与仓颉库不一致，且标题块比段落块窄3.4vp、右边缘不齐）。
   * 注意：layoutWeight挂内层Column、外层Row挂ListItem时正常生效；若将内层Column直接
   * 挂ListItem（无Row包裹），layoutWeight将失效（layoutWeight仅在Row/Column/Flex主轴
   * 生效，见SDK common.d.ts），勿再压缩层级。
   */
  @Builder
  headingColumn() {
    // 双容器结构（对齐仓颉库渲染）：Row承载背景/边距/转场动画，内层Column以layoutWeight(1)
    // 撑满父内容区（精确=父宽-当前标题级别水平margin）。此前单Column+blockFillWidth(calc)
    // 方案中calc百分比基数解析比layoutWeight撑满少约3.4vp，标题容器宽度与仓颉库不一致，
    // 长标题在断点临界处断行翻转、逐行错位，且标题块比段落块窄3.4vp（右边缘不齐）。
    // layoutWeight挂内层Column、外层Row挂ListItem时正常生效；勿再将内层Column直接挂
    // ListItem（无Row包裹会导致layoutWeight失效）。下划线Divider的width('100%')钉在
    // 内层Column内容区内，随容器宽度同步变化。
    Row() {
      Column() {
        if (!this.theme.imageTheme.isImageMixedLayout
          && this.list.length === 1
          && (this.list[0].nodeType === "Image" || this.list[0].nodeType === "StyleImage" || this.list[0].nodeType === "ImageHtmlNode")) {
          MarkdownImageBlock({
            item: this.list[0],
            imageTheme: this.theme.imageTheme,
            componentWidth: this.componentWidth,
            imageCallback: this.imageCallback,
            imageDownloadCallback: this.imageDownloadCallback,
            imageReplaceCallback: this.imageReplaceCallback
          })
        } else {
          Text(undefined, { controller: this.textController }) {
            ForEach(
              this.list,
              (item: NodeView, index: number) => {
                this.headingInlineItem(item, index)
              },
              (item: NodeView, index: number) => {
                // 纯函数key：不在keygen里做textContent累加等副作用（框架每次diff都会重跑keygen，
                // 副作用会导致文本重复累加与O(n²)字符串拷贝）。文本内容改为使用点惰性计算buildTextContent()
                // key追加componentWidth：控件宽度变化（首次布局收敛/旋转/分屏）时item重建，
                // 公式与图片的显示尺寸按新宽度重算（与仓颉key含控件宽度对齐）
                return buildInlineItemKey(index, item, true,
                  this.theme.linkTheme.linkCircleIconMargin, this.theme.linkTheme.linkRectIconMargin, this.theme.linkTheme.linkRectToolIconMargin) + '-' + this.componentWidth
              }
            )
          }
          .textAlign(TextAlign.Start)
          .copyOption(
            this.theme.globalTheme.isOnCopy ? CopyOptions.LocalDevice : CopyOptions.None
          )
          .onCopy((str) => {
            this.textCopyCallback?.(str)
          })
          .id(this.headingId)
          // 曝光回调条件注册（onSizeChange）：未启用曝光的接入方零注册。
          // 翻转时重建 modifier（@State 引用变化触发 build 重跑重新应用）。
          .attributeModifier(this.exposureModifier)
          .backgroundColor(this.textBackgroundColor)
          .selectedBackgroundColor(this.selectBackgroundColor)
          .selection(this.selection.start, this.selection.end)
          .onTextSelectionChange((selectionStart: number, selectionEnd: number): void => {
            this.updateSelection(selectionStart, selectionEnd)
            this.textBackgroundColor = COLOR_TRANSPARENT
            this.selectBackgroundColor = this.markdownHighlightParagraph.selectedParagraphBackgroundColor
          })
          .parallelGesture(
            LongPressGesture({ repeat: false, duration: 400})
              .onAction((event: GestureEvent) => {
                this.textBackgroundColor = this.markdownHighlightParagraph.beforeSelectedParagraphBackgroundColor
              })
              .onActionEnd((event: GestureEvent) => {
                if (!this.theme.globalTheme.isOnCopy) { // 不启用长按复制时使用自定义方法
                  this.textBackgroundColor = COLOR_TRANSPARENT
                  this.customLongPressCallback?.(this.buildTextContent()) // 调用用户自定义长按回调方法
                }
              })
          )
          .bindSelectionMenu(TextSpanType.TEXT, this.CustomMenu, TextResponseType.LONG_PRESS, {
            onMenuShow: () => {
              this.needHideMenu = false
            },
            onMenuHide: () => {
              this.needHideMenu = true
            }
          })
          .bindSelectionMenu(TextSpanType.IMAGE, this.NullMenu(), TextResponseType.LONG_PRESS, {
            onMenuShow: () => {
              this.needHideMenu = false
            },
            onMenuHide: () => {
              this.needHideMenu = true
            }
          })
          .bindSelectionMenu(TextSpanType.MIXED, this.CustomMenu, TextResponseType.LONG_PRESS, {
            onMenuShow: () => {
              this.needHideMenu = false
            },
            onMenuHide: () => {
              this.needHideMenu = true
            }
          })
        }

        this.headingUnderline()
      }
      .alignItems(HorizontalAlign.Start)
      .justifyContent(FlexAlign.Center)
      .layoutWeight(1)
    }
    .backgroundColor(headingBackgroundColor(
      this.node.headingLevel,
      this.theme.globalTheme,
      this.theme.blockQuoteTheme,
      this.theme.headingTheme,
      this.markdownHighlightParagraph,
      this.node.isQuote,
      this.node.nodeHash
    ))
    .padding({
      top: headingPaddingTop(
        this.node.headingLevel,
        this.theme.headingTheme
      ),
      right: headingPaddingRight(
        this.node.headingLevel,
        this.theme.headingTheme
      ),
      bottom: headingPaddingBottom(
        this.node.headingLevel,
        this.theme.headingTheme
      ),
      left: headingPaddingLeft(
        this.node.headingLevel,
        this.theme.headingTheme
      )
    })
    .margin({
      top: headingMarginTop(
        this.node.headingLevel,
        this.theme.headingTheme
      ),
      right: headingMarginRight(
        this.node.headingLevel,
        this.theme.headingTheme
      ),
      bottom: headingMarginBottom(
        this.node.headingLevel,
        this.theme.headingTheme
      ),
      left: headingMarginLeft(
        this.node.headingLevel,
        this.theme.headingTheme
      )
    }).transition(
      TransitionEffect.asymmetric(
        this.theme.globalTheme.paragraphHeadingAnimationEnabled
          ? TransitionEffect.opacity(0).animation({ duration: this.theme.globalTheme.paragraphHeadingAnimationDuration })
          : TransitionEffect.IDENTITY,
        TransitionEffect.IDENTITY
      ),
      // 官方转场结束回调（@since 12）：transitionIn=true 即出现动画结束，由框架精确触发，
      // 替代 setTimeout 估时（丢帧/动画延迟时估时会误报）
      (transitionIn: boolean) => {
        if (transitionIn && this.isAlive && this.theme.globalTheme.paragraphHeadingAnimationEnabled) {
          this.paragraphHeadingAnimationEnd?.()
        }
      }
    )
    .onAppear(() => {
      if (this.theme.globalTheme.paragraphHeadingAnimationEnabled) {
        this.paragraphHeadingAnimationStart?.()
      }
    })
  }

  /**
   * 渲染单个内联节点（文本/代码/链接/加粗等）
   *
   * @param item 节点视图
   * @param index 索引
   */
  @Builder
  headingInlineItem(item: NodeView, index: number) {
    if ((item.nodeType === "Text" || item.nodeType === "Code" || item.nodeType === "Footnote") && (item.isSupNode || item.isSubNode)) {
      // 上下标：使用baselineOffset，不使用lineHeight（两者不能混用）
      Span(item.nodeText)
        .fontColor(spanFontColor(
          item,
          this.theme.subTheme,
          this.theme.supTheme,
          this.theme.inlineCodeTheme,
          this.theme.boldTheme,
          this.theme.italicTheme,
          this.theme.strikethroughTheme,
          this.theme.highlightTheme,
          this.theme.htmlUnderlineTheme,
          this.theme.linkTheme,
          this.theme.footnoteRefTheme,
          this.theme.headingTheme,
          this.theme.tableTheme,
          this.theme.paragraphTheme
        ))
        .fontSize(spanFontSize(
          item,
          this.theme.subTheme,
          this.theme.supTheme,
          this.theme.inlineCodeTheme,
          this.theme.boldTheme,
          this.theme.italicTheme,
          this.theme.strikethroughTheme,
          this.theme.highlightTheme,
          this.theme.htmlUnderlineTheme,
          this.theme.linkTheme,
          this.theme.footnoteRefTheme,
          this.theme.headingTheme,
          this.theme.tableTheme,
          this.theme.paragraphTheme
        ))
        .fontStyle(spanFontStyle(
          item,
          this.theme.subTheme,
          this.theme.supTheme,
          this.theme.inlineCodeTheme,
          this.theme.boldTheme,
          this.theme.strikethroughTheme,
          this.theme.highlightTheme,
          this.theme.htmlUnderlineTheme,
          this.theme.linkTheme,
          this.theme.footnoteRefTheme,
          this.theme.headingTheme,
          this.theme.tableTheme,
          this.theme.paragraphTheme,
          this.theme.definitionListTheme
        ))
        .fontWeight(spanFontWeight(
          item,
          false,
          this.theme.subTheme,
          this.theme.supTheme,
          this.theme.inlineCodeTheme,
          this.theme.boldTheme,
          this.theme.italicTheme,
          this.theme.strikethroughTheme,
          this.theme.highlightTheme,
          this.theme.htmlUnderlineTheme,
          this.theme.linkTheme,
          this.theme.footnoteRefTheme,
          this.theme.headingTheme,
          this.theme.tableTheme,
          this.theme.paragraphTheme,
          this.theme.definitionListTheme
        ))
        .fontFamily(spanFontFamily(
          item,
          this.theme.subTheme,
          this.theme.supTheme,
          this.theme.inlineCodeTheme,
          this.theme.boldTheme,
          this.theme.italicTheme,
          this.theme.strikethroughTheme,
          this.theme.highlightTheme,
          this.theme.htmlUnderlineTheme,
          this.theme.linkTheme,
          this.theme.footnoteRefTheme,
          this.theme.headingTheme,
          this.theme.tableTheme,
          this.theme.paragraphTheme
        ))
        .letterSpacing(spanLetterSpacing(
          item,
          this.theme.subTheme,
          this.theme.supTheme,
          this.theme.inlineCodeTheme,
          this.theme.boldTheme,
          this.theme.italicTheme,
          this.theme.strikethroughTheme,
          this.theme.highlightTheme,
          this.theme.htmlUnderlineTheme,
          this.theme.linkTheme,
          this.theme.footnoteRefTheme,
          this.theme.headingTheme,
          this.theme.tableTheme,
          this.theme.paragraphTheme
        ))
        .decoration(spanDecoration(
          item,
          this.theme.strikethroughTheme,
          this.theme.htmlUnderlineTheme,
          this.theme.linkTheme,
          this.theme.footnoteRefTheme
        ))
        .textBackgroundStyle(spanBackgroundColor(
          item,
          this.theme.inlineCodeTheme,
          this.theme.highlightTheme,
          this.theme.linkTheme,
          this.theme.footnoteRefTheme
        ))
        .baselineOffset(spanBaselineOffset(
          item,
          this.theme.subTheme,
          this.theme.supTheme
        ))
        .onClick(() => {
          if (item.footnoteID !== undefined) {
            this.footnoteCallback?.(item.footnoteID) // 脚注点击
            return
          }
          if (item.headLinkIndex !== undefined) {
            this.tocCallback?.(item.headLinkIndex) // TOC/标题ID点击
            return
          }
          if (item.linkUrl !== undefined) {
            this.linkCallback?.(item.linkUrl) // 链接点击
            return
          }
        })
    } else if (item.nodeType === "Text" || item.nodeType === "Code" || item.nodeType === "Footnote") {
      // 普通文本/内联代码/内联脚注：使用lineHeight，不使用baselineOffset
      Span(item.nodeText)
        .fontColor(spanFontColor(
          item,
          this.theme.subTheme,
          this.theme.supTheme,
          this.theme.inlineCodeTheme,
          this.theme.boldTheme,
          this.theme.italicTheme,
          this.theme.strikethroughTheme,
          this.theme.highlightTheme,
          this.theme.htmlUnderlineTheme,
          this.theme.linkTheme,
          this.theme.footnoteRefTheme,
          this.theme.headingTheme,
          this.theme.tableTheme,
          this.theme.paragraphTheme
        ))
        .fontSize(spanFontSize(
          item,
          this.theme.subTheme,
          this.theme.supTheme,
          this.theme.inlineCodeTheme,
          this.theme.boldTheme,
          this.theme.italicTheme,
          this.theme.strikethroughTheme,
          this.theme.highlightTheme,
          this.theme.htmlUnderlineTheme,
          this.theme.linkTheme,
          this.theme.footnoteRefTheme,
          this.theme.headingTheme,
          this.theme.tableTheme,
          this.theme.paragraphTheme
        ))
        .fontStyle(spanFontStyle(
          item,
          this.theme.subTheme,
          this.theme.supTheme,
          this.theme.inlineCodeTheme,
          this.theme.boldTheme,
          this.theme.strikethroughTheme,
          this.theme.highlightTheme,
          this.theme.htmlUnderlineTheme,
          this.theme.linkTheme,
          this.theme.footnoteRefTheme,
          this.theme.headingTheme,
          this.theme.tableTheme,
          this.theme.paragraphTheme,
          this.theme.definitionListTheme
        ))
        .fontWeight(spanFontWeight(
          item,
          false,
          this.theme.subTheme,
          this.theme.supTheme,
          this.theme.inlineCodeTheme,
          this.theme.boldTheme,
          this.theme.italicTheme,
          this.theme.strikethroughTheme,
          this.theme.highlightTheme,
          this.theme.htmlUnderlineTheme,
          this.theme.linkTheme,
          this.theme.footnoteRefTheme,
          this.theme.headingTheme,
          this.theme.tableTheme,
          this.theme.paragraphTheme,
          this.theme.definitionListTheme
        ))
        .fontFamily(spanFontFamily(
          item,
          this.theme.subTheme,
          this.theme.supTheme,
          this.theme.inlineCodeTheme,
          this.theme.boldTheme,
          this.theme.italicTheme,
          this.theme.strikethroughTheme,
          this.theme.highlightTheme,
          this.theme.htmlUnderlineTheme,
          this.theme.linkTheme,
          this.theme.footnoteRefTheme,
          this.theme.headingTheme,
          this.theme.tableTheme,
          this.theme.paragraphTheme
        ))
        .letterSpacing(spanLetterSpacing(
          item,
          this.theme.subTheme,
          this.theme.supTheme,
          this.theme.inlineCodeTheme,
          this.theme.boldTheme,
          this.theme.italicTheme,
          this.theme.strikethroughTheme,
          this.theme.highlightTheme,
          this.theme.htmlUnderlineTheme,
          this.theme.linkTheme,
          this.theme.footnoteRefTheme,
          this.theme.headingTheme,
          this.theme.tableTheme,
          this.theme.paragraphTheme
        ))
        .decoration(spanDecoration(
          item,
          this.theme.strikethroughTheme,
          this.theme.htmlUnderlineTheme,
          this.theme.linkTheme,
          this.theme.footnoteRefTheme
        ))
        .textBackgroundStyle(spanBackgroundColor(
          item,
          this.theme.inlineCodeTheme,
          this.theme.highlightTheme,
          this.theme.linkTheme,
          this.theme.footnoteRefTheme
        ))
        .lineHeight(spanLineHeight(
          item,
          this.theme.inlineCodeTheme,
          this.theme.boldTheme,
          this.theme.italicTheme,
          this.theme.strikethroughTheme,
          this.theme.highlightTheme,
          this.theme.htmlUnderlineTheme,
          this.theme.linkTheme,
          this.theme.footnoteRefTheme,
          this.theme.headingTheme,
          this.theme.tableTheme,
          this.theme.paragraphTheme
        ))
        .onClick(() => {
          if (item.footnoteID !== undefined) {
            this.footnoteCallback?.(item.footnoteID) // 脚注点击
            return
          }
          if (item.headLinkIndex !== undefined) {
            this.tocCallback?.(item.headLinkIndex) // TOC/标题ID点击
            return
          }
          if (item.linkUrl !== undefined) {
            this.linkCallback?.(item.linkUrl) // 链接点击
            return
          }
        })
    } else if (item.nodeType === "SoftLineBreak") {
      // 软换行
      Span(spanSoftLineBreak(this.theme.globalTheme.isLineBreak))
    } else if (item.nodeType === "HardLineBreak") {
      // 硬换行
      Span("\n")
    } else if (item.nodeType === "Link" || item.nodeType === "HeadLink") {
      if ((item.isBulletList || item.isOrderedList || item.isQuote || item.isDescList) && this.isSingleLinkNode() && !this.theme.linkTheme.linkListIsIcon) {
        Span(item.nodeText)
          .fontFamily(spanFontFamily(
            item,
            this.theme.subTheme,
            this.theme.supTheme,
            this.theme.inlineCodeTheme,
            this.theme.boldTheme,
            this.theme.italicTheme,
            this.theme.strikethroughTheme,
            this.theme.highlightTheme,
            this.theme.htmlUnderlineTheme,
            this.theme.linkTheme,
            this.theme.footnoteRefTheme,
            this.theme.headingTheme,
            this.theme.tableTheme,
            this.theme.paragraphTheme
          ))
          .fontSize(spanFontSize(
            item,
            this.theme.subTheme,
            this.theme.supTheme,
            this.theme.inlineCodeTheme,
            this.theme.boldTheme,
            this.theme.italicTheme,
            this.theme.strikethroughTheme,
            this.theme.highlightTheme,
            this.theme.htmlUnderlineTheme,
            this.theme.linkTheme,
            this.theme.footnoteRefTheme,
            this.theme.headingTheme,
            this.theme.tableTheme,
            this.theme.paragraphTheme
          ))
          .fontWeight(spanFontWeight(
            item,
            false,
            this.theme.subTheme,
            this.theme.supTheme,
            this.theme.inlineCodeTheme,
            this.theme.boldTheme,
            this.theme.italicTheme,
            this.theme.strikethroughTheme,
            this.theme.highlightTheme,
            this.theme.htmlUnderlineTheme,
            this.theme.linkTheme,
            this.theme.footnoteRefTheme,
            this.theme.headingTheme,
            this.theme.tableTheme,
            this.theme.paragraphTheme,
            this.theme.definitionListTheme
          ))
          .fontStyle(spanFontStyle(
            item,
            this.theme.subTheme,
            this.theme.supTheme,
            this.theme.inlineCodeTheme,
            this.theme.boldTheme,
            this.theme.strikethroughTheme,
            this.theme.highlightTheme,
            this.theme.htmlUnderlineTheme,
            this.theme.linkTheme,
            this.theme.footnoteRefTheme,
            this.theme.headingTheme,
            this.theme.tableTheme,
            this.theme.paragraphTheme,
            this.theme.definitionListTheme
          ))
          .fontColor(spanFontColor(
            item,
            this.theme.subTheme,
            this.theme.supTheme,
            this.theme.inlineCodeTheme,
            this.theme.boldTheme,
            this.theme.italicTheme,
            this.theme.strikethroughTheme,
            this.theme.highlightTheme,
            this.theme.htmlUnderlineTheme,
            this.theme.linkTheme,
            this.theme.footnoteRefTheme,
            this.theme.headingTheme,
            this.theme.tableTheme,
            this.theme.paragraphTheme
          ))
          .letterSpacing(spanLetterSpacing(
            item,
            this.theme.subTheme,
            this.theme.supTheme,
            this.theme.inlineCodeTheme,
            this.theme.boldTheme,
            this.theme.italicTheme,
            this.theme.strikethroughTheme,
            this.theme.highlightTheme,
            this.theme.htmlUnderlineTheme,
            this.theme.linkTheme,
            this.theme.footnoteRefTheme,
            this.theme.headingTheme,
            this.theme.tableTheme,
            this.theme.paragraphTheme
          ))
          .decoration(spanDecoration(
            item,
            this.theme.strikethroughTheme,
            this.theme.htmlUnderlineTheme,
            this.theme.linkTheme,
            this.theme.footnoteRefTheme
          ))
          .textBackgroundStyle(spanBackgroundColor(
            item,
            this.theme.inlineCodeTheme,
            this.theme.highlightTheme,
            this.theme.linkTheme,
            this.theme.footnoteRefTheme
          ))
          .lineHeight(spanLineHeight(
            item,
            this.theme.inlineCodeTheme,
            this.theme.boldTheme,
            this.theme.italicTheme,
            this.theme.strikethroughTheme,
            this.theme.highlightTheme,
            this.theme.htmlUnderlineTheme,
            this.theme.linkTheme,
            this.theme.footnoteRefTheme,
            this.theme.headingTheme,
            this.theme.tableTheme,
            this.theme.paragraphTheme
          ))
          .onClick(() => {
            if (item.footnoteID !== undefined) {
              this.footnoteCallback?.(item.footnoteID)
              return
            }
            if (item.headLinkIndex !== undefined) {
              this.tocCallback?.(item.headLinkIndex)
              return
            }
            if (item.linkUrl !== undefined) {
              this.linkCallback?.(item.linkUrl)
            }
          })
      } else {
        if (item.linkIconType === LINK_ICON_TYPE_NONE) {
          // 链接类型为空时渲染空（对齐仓颉库行为）
        } else if (item.linkIconPixelMap !== undefined && item.linkIconWidth > 0 && item.linkIconHeight > 0) {
          ImageSpan(item.linkIconPixelMap)
            .width(px2vp(item.linkIconWidth))
            .height(px2vp(item.linkIconHeight))
            .objectFit(ImageFit.Contain)
            .constraintSize({ maxWidth: '100%' })
            .verticalAlign(ImageSpanAlignment.CENTER)
            .margin({
              left: this.getLinkIconMargin(item),
              right: this.getLinkIconMargin(item)
            })
            .onClick(() => {
              if (item.linkUrl !== undefined) {
                this.linkCallback?.(item.linkUrl)
              }
            })
        } else {
          Span(item.nodeText)
            .fontFamily(spanFontFamily(
              item,
              this.theme.subTheme,
              this.theme.supTheme,
              this.theme.inlineCodeTheme,
              this.theme.boldTheme,
              this.theme.italicTheme,
              this.theme.strikethroughTheme,
              this.theme.highlightTheme,
              this.theme.htmlUnderlineTheme,
              this.theme.linkTheme,
              this.theme.footnoteRefTheme,
              this.theme.headingTheme,
              this.theme.tableTheme,
              this.theme.paragraphTheme
            ))
            .fontSize(spanFontSize(
              item,
              this.theme.subTheme,
              this.theme.supTheme,
              this.theme.inlineCodeTheme,
              this.theme.boldTheme,
              this.theme.italicTheme,
              this.theme.strikethroughTheme,
              this.theme.highlightTheme,
              this.theme.htmlUnderlineTheme,
              this.theme.linkTheme,
              this.theme.footnoteRefTheme,
              this.theme.headingTheme,
              this.theme.tableTheme,
              this.theme.paragraphTheme
            ))
            .fontWeight(spanFontWeight(
              item,
              false,
              this.theme.subTheme,
              this.theme.supTheme,
              this.theme.inlineCodeTheme,
              this.theme.boldTheme,
              this.theme.italicTheme,
              this.theme.strikethroughTheme,
              this.theme.highlightTheme,
              this.theme.htmlUnderlineTheme,
              this.theme.linkTheme,
              this.theme.footnoteRefTheme,
              this.theme.headingTheme,
              this.theme.tableTheme,
              this.theme.paragraphTheme,
              this.theme.definitionListTheme
            ))
            .fontStyle(spanFontStyle(
              item,
              this.theme.subTheme,
              this.theme.supTheme,
              this.theme.inlineCodeTheme,
              this.theme.boldTheme,
              this.theme.strikethroughTheme,
              this.theme.highlightTheme,
              this.theme.htmlUnderlineTheme,
              this.theme.linkTheme,
              this.theme.footnoteRefTheme,
              this.theme.headingTheme,
              this.theme.tableTheme,
              this.theme.paragraphTheme,
              this.theme.definitionListTheme
            ))
            .fontColor(spanFontColor(
              item,
              this.theme.subTheme,
              this.theme.supTheme,
              this.theme.inlineCodeTheme,
              this.theme.boldTheme,
              this.theme.italicTheme,
              this.theme.strikethroughTheme,
              this.theme.highlightTheme,
              this.theme.htmlUnderlineTheme,
              this.theme.linkTheme,
              this.theme.footnoteRefTheme,
              this.theme.headingTheme,
              this.theme.tableTheme,
              this.theme.paragraphTheme
            ))
            .letterSpacing(spanLetterSpacing(
              item,
              this.theme.subTheme,
              this.theme.supTheme,
              this.theme.inlineCodeTheme,
              this.theme.boldTheme,
              this.theme.italicTheme,
              this.theme.strikethroughTheme,
              this.theme.highlightTheme,
              this.theme.htmlUnderlineTheme,
              this.theme.linkTheme,
              this.theme.footnoteRefTheme,
              this.theme.headingTheme,
              this.theme.tableTheme,
              this.theme.paragraphTheme
            ))
            .decoration(spanDecoration(
              item,
              this.theme.strikethroughTheme,
              this.theme.htmlUnderlineTheme,
              this.theme.linkTheme,
              this.theme.footnoteRefTheme
            ))
            .textBackgroundStyle(spanBackgroundColor(
              item,
              this.theme.inlineCodeTheme,
              this.theme.highlightTheme,
              this.theme.linkTheme,
              this.theme.footnoteRefTheme
            ))
            .lineHeight(spanLineHeight(
              item,
              this.theme.inlineCodeTheme,
              this.theme.boldTheme,
              this.theme.italicTheme,
              this.theme.strikethroughTheme,
              this.theme.highlightTheme,
              this.theme.htmlUnderlineTheme,
              this.theme.linkTheme,
              this.theme.footnoteRefTheme,
              this.theme.headingTheme,
              this.theme.tableTheme,
              this.theme.paragraphTheme
            ))
            .onClick(() => {
              if (item.footnoteID !== undefined) {
                this.footnoteCallback?.(item.footnoteID)
                return
              }
              if (item.headLinkIndex !== undefined) {
                this.tocCallback?.(item.headLinkIndex)
                return
              }
              if (item.linkUrl !== undefined) {
                this.linkCallback?.(item.linkUrl)
              }
            })
        }
      }
    } else if (item.nodeType === "Image" || item.nodeType === "StyleImage" || item.nodeType === "ImageHtmlNode") {
      // 图片/图片Style/HTML图片
      if (item.imageReplacePixelMap !== undefined || item.imageUrl !== undefined) {
      // 行内本地图片优先用字节预解码PixelMap（对齐仓颉spanImagePixelMap通道），URL/未解码走原通道
      ImageSpan(item.imageReplacePixelMap ?? item.spanImagePixelMap ?? imageUrlHandle(item.imageUrl))
        .alt(this.placeholderImage) // 行内占位图（61b85d60引入、18a27cbd移除；现占位图为预解码PixelMap，alt可显示）
        .margin({
          top: this.theme.imageTheme.imageMarginTop,
          right: this.theme.imageTheme.imageMarginRight,
          bottom: this.theme.imageTheme.imageMarginBottom,
          left: this.theme.imageTheme.imageMarginLeft
        })
        .borderRadius({
          topLeft: item.imageRadius ?? this.theme.imageTheme.imageRadiusTopLeft,
          topRight: item.imageRadius ?? this.theme.imageTheme.imageRadiusTopRight,
          bottomLeft: item.imageRadius ?? this.theme.imageTheme.imageRadiusBottomLeft,
          bottomRight: item.imageRadius ?? this.theme.imageTheme.imageRadiusBottomRight
        })
        .borderWidth(this.theme.imageTheme.imageBorderWidth)
        .borderColor(this.theme.imageTheme.imageBorderColor)
        .borderStyle(this.theme.imageTheme.imageBorderStyle)
        // 已配置占位图且图片尺寸未出（加载中/加载失败）时，按占位图自身尺寸（叠加样式/主题宽高约束）定宽高，
        // 让alt在加载过程中先占位；失败原图无自然尺寸，不能沿用imageWidth(0)
        .width((item.imageReplaceWidth ?? item.imageWidth ?? ((this.placeholderImage !== undefined) ? this.spanPlaceholderSize(item)[0] : 0)))
        .height((item.imageReplaceHeight ?? item.imageHeight ?? ((this.placeholderImage !== undefined) ? this.spanPlaceholderSize(item)[1] : 0)))
        .objectFit(this.theme.imageTheme.imageFitType)
        .verticalAlign(ImageSpanAlignment.CENTER)
        .constraintSize({ maxWidth: imageMaxWidthConstraint(this.theme.imageTheme.imageMaxWidth), maxHeight: imageMaxHeightConstraint(this.theme.imageTheme.imageMaxHeight)})
        .onClick(()=>{
          if (item.isLink && item.linkUrl !== undefined) {
            this.linkCallback?.(item.linkUrl)
          }else{
            this.imageCallback?.(item.imageUrl ?? "")
          }
        })
        .onComplete((imageLoadResult) => {
          // 占位图加载完成不算原图尺寸：不写入natural/缓存，也不触发二次重建（尺寸已由spanPlaceholderSize给出）
          if (item.isReleased) {
            return
          }
          if (imageLoadResult === undefined || imageLoadResult === null) {
            return
          }
          // 对齐仓颉：仅自然尺寸有效时写回，避免异常结果（0x0）污染natural与缓存
          if (!(imageLoadResult.width > 0 && imageLoadResult.height > 0)) {
            return
          }
          item.imageNaturalWidth = imageLoadResult.width
          item.imageNaturalHeight = imageLoadResult.height
          if (item.imageUrl !== undefined) {
            this.imageNaturalSizes.set(item.imageUrl, [imageLoadResult.width, imageLoadResult.height])
          }
          const effectiveWidth: number = this.componentWidth > 0
            ? this.componentWidth
            : px2vp(imageLoadResult.width)
          const l = imageWidthAndHeight(
            effectiveWidth,
            imageLoadResult.width,
            imageLoadResult.height,
            imageStyleWidthPx(item, vp2px(effectiveWidth)) ??
              (this.theme.imageTheme.imageWidth !== undefined ? vp2px(this.theme.imageTheme.imageWidth) : undefined),
            imageStyleHeightPx(item, vp2px(effectiveWidth)) ??
              (this.theme.imageTheme.imageHeight !== undefined ? vp2px(this.theme.imageTheme.imageHeight) : undefined),
            this.theme.imageTheme.imageMaxWidth,
            this.theme.imageTheme.imageMaxHeight,
            this.theme.imageTheme.imageFixedRatioWidth,
            this.theme.imageTheme.imageMaximumWidth
          )
          if (l[0] > 0 && l[1] > 0) {
            item.imageWidth = px2vp(l[0])
            item.imageHeight = px2vp(l[1])
            if (this.list.indexOf(item) >= 0) {
              this.list = [...this.list]
            }
          }
        })
      }
    } else if (item.nodeType === "LatexMathNode") {
      // 数学公式行内 - 和图片一样直接用ImageSpan
      if (this.isLatexMathEnabled && item.latexPixelMap !== undefined && item.latexImageWidth > 0 && item.latexImageHeight > 0) {
        ImageSpan(item.latexPixelMap)
          .height(this.latexSpanHeight(item))
          .width(this.latexSpanWidth(item))
          .objectFit(ImageFit.Contain)
          .constraintSize({ maxWidth: '100%' })
          .verticalAlign(ImageSpanAlignment.CENTER)
          .onClick(() => {
            if (this.latexImageCallback !== undefined && item.latexImageData !== undefined) {
              this.latexImageCallback(item.latexImageData, item.latexImageHeight, item.latexImageWidth)
            }
          })
      } else {
        Span(item.nodeText)
      }
    } else {
      // 其它
    }
  }

  /**
   * 一级二级标题是否显示下划线
   * 显式width('100%')钉死宽度=父Column内容区宽（背景宽-margin-padding）：
   * Divider默认宽度按测量约束解析，heading margin>0时会超出背景右边缘
   * （不随右margin缩进）；显式百分比保证下划线永远在背景内、右边缘与背景对齐
   * （padding=0时重合）。默认主题margin/padding均为0，与旧行为渲染完全一致。
   */
  @Builder
  headingUnderline() {
    if (this.node.headingLevel === 1) {
      Divider()
        .width('100%')
        .color(this.theme.headingTheme.heading1UnderlineColor)
        .strokeWidth(this.theme.headingTheme.heading1UnderlineHeight)
        .margin({ top: this.theme.headingTheme.heading1UnderlineSpacing })
    } else if (this.node.headingLevel === 2) {
      Divider()
        .width('100%')
        .color(this.theme.headingTheme.heading2UnderlineColor)
        .strokeWidth(this.theme.headingTheme.heading2UnderlineHeight)
        .margin({ top: this.theme.headingTheme.heading2UnderlineSpacing })
    }
  }

  /**
   * 自定义菜单
   */
  @Builder
  CustomMenu() {
    Row() {
      // 菜单项：复制
      Column() {
        Text('复制')
          .fontSize(14)
          .fontColor(COLOR_FF191919)
      }
      .padding({ left: 10, right: 10, top: 8, bottom: 8 })
      .onClick(() => {
        // 获取选中文本并复制到剪贴板
        let selectedText = this.buildTextContent().substring(this.selection.start, this.selection.end)
        let pasteData = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, selectedText)
        pasteboard.getSystemPasteboard().setData(pasteData)
        this.textCopyCallback?.(selectedText)
        this.textController.closeSelectionMenu()
      })
    }
    .backgroundColor(COLOR_WHITE)
    .borderWidth(1)
    .borderColor(COLOR_FFF5F2F0)
    .borderRadius(5)
    .shadow(ShadowStyle.OUTER_DEFAULT_LG) // 阴影
  }

  /**
   * 自定义空白菜单
   */
  @Builder
  NullMenu() {}

  /**
   * 拿屏幕高度（px）。display.getDefaultDisplaySync 在 aboutToAppear 之前可能拿不到，
   * 故每次评估前兜底取一次。拿到后缓存。快照坐标经 vp2px 转换后也是 px，单位一致。
   */
  private ensureScreenHeight(): void {
    if (this.screenHeightPx > 0) {
      return
    }
    try {
      const d = display.getDefaultDisplaySync()
      this.screenHeightPx = d.height
    } catch (e) {
      // ignore，下次再取
    }
  }

  /**
   * 曝光注册状态同步：曝光开关翻转时重建 modifier（@State 引用变化触发 build 重跑，
   * applyNormalAttribute 按新状态挂/卸 onSizeChange）。
   * 未启用曝光的接入方恒 false、永不翻转，Text 上零注册。
   */
  private syncExposureRegistration(): void {
    const enabledNow: boolean = this.isExposureEnabled()
    if (enabledNow === this.exposureRegistered) {
      return
    }
    this.exposureRegistered = enabledNow
    const mod: MarkdownExposureAttributeModifier = new MarkdownExposureAttributeModifier()
    mod.setEnabled(enabledNow)
    mod.setSizeCallback(() => {
      this.onExposureSizeChanged()
    })
    this.exposureModifier = mod
  }

  /**
   * modifier 分发的 onSizeChange 回调：尺寸变化会改变文本布局与自身高度，链接矩形缓存失效。
   * 窗口位置无需特殊处理：下一次评估由直读器实时读取（O(1)，无采样/平推状态）。
   */
  private onExposureSizeChanged(): void {
    if (!this.isAlive || !this.isExposureEnabled()) {
      return
    }
    this.linkBoxesDirty = true
    this.scheduleExposure()
  }

  /**
    * 防抖触发曝光评估。合并连续的 onSizeChange/holder矩形移动通知/refreshData/根组件兜底轮询 触发。
   * 评估后对「本次显示」的链接回调 visible=true，「本次消失」的回调 visible=false。
   *
   * 位置来源：FrameNode 句柄缓存直读（MarkdownNodeRectReader）——首次 getFrameNodeById 取句柄
   * 缓存，之后每轮只调 getPositionToWindow()+getMeasuredSize() O(1) 直读窗口矩形（px），
   * 彻底消灭 Inspector 全树查找（getRectangleById 单次≈423µs）与逐元素 onVisibleAreaChange
   * 全树扫描税；直读即实时几何，无低频采样/平推，也就无漂移。链接矩形走 linkBoxes 缓存，
   * 只有内容/尺寸变化才重算 getRectsForRange（缺陷4）。
   */
  private scheduleExposure(): void {
    if (!this.isAlive) {
      return
    }
    this.syncExposureRegistration()
    // 未设曝光回调时直接短路（兜底：holder通知 仍会触发本方法；modifier 回调内部也有门控）
    if (!this.isExposureEnabled()) {
      return
    }
    // 懒补算：aboutToAppear→refreshData 首跑时 config 可能尚未同步（exposureEnabled=false 跳过了 computeLinkRanges），
    // config 同步后 holder 通知/事件触发本方法，此处 httpLinks 仍为脏（dirty=true）。检测到 dirty 则补算一次（标题无脚注前缀），
    // 算完置 clean，避免无链接标题每次 scheduleExposure 都重算。
    if (this.httpLinksDirty && this.list.length > 0) {
      this.httpLinks = computeLinkRanges(this.list, this.theme.globalTheme.isLineBreak, 0)
      this.httpLinksDirty = false
      this.linkBoxesDirty = true
    }
    if (this.httpLinks.length === 0) {
      return
    }
    if (this.exposureTimerId !== -1) {
      // 已有 pending 评估：本次触发合并掉（省 clearTimeout/setTimeout；滚动期每帧多次触发只开一个 timer，
      // timer 回调读到的快照/holder 都是最新值，不丢状态）
      return
    }
    this.exposureTimerId = setTimeout(() => {
      this.exposureTimerId = -1
      this.evaluateExposure()
    }, 0)
  }

  /**
   * 执行一次曝光评估（防抖后调用）：直读标题在窗口中的位置 → 求交得可见视口 → 评估链接显示/消失翻转。
   *
   * 位置解算：rectReader.read() O(1) 直读实时几何（读不出=组件未挂载/已销毁，本次跳过下轮再试）。
   * 判定逻辑（vis 窗口求交、阈值、翻转上报、updateBounds 回填）与改造前完全一致，只有「矩形从哪来」变了。
   */
  private evaluateExposure(): void {
    if (!this.isAlive || !this.isExposureEnabled()) {
      return
    }
    this.ensureScreenHeight()
    if (this.screenHeightPx <= 0) {
      return
    }
    // 标题相对窗口的全局矩形（px）：句柄直读实时几何，无采样/平推，天然无漂移
    const rect = this.rectReader.read(this.getUIContext())
    if (rect === null) {
      return
    }
    const globalTop: number = rect.top
    const globalBottom: number = globalTop + rect.height
    const useVis: boolean = this.visibleRectHolder.visReady
    const rootTop: number = this.visibleRectHolder.rectTop
    if (!Number.isNaN(rootTop)) {
      // 回填订阅边界：holder 广播时可直接跳过视口外标题（缺陷2）
      this.visibleRectHolder.updateBounds(this.visibleRectListener, globalTop - rootTop, rect.height)
    }
    // 标题在屏可见视口（相对Text内容区原点，px）：
    // 垂直裁剪窗口 = holder 推算的可见区域 [visTop, visBottom]（页面 px，见 MarkdownVisibleRectHolder 算法），
    // holder.visReady=false（ratio 首次>0 前）退化用整屏 [0, screenH]，避免漏报。
    // 标题Text不横滚，水平方向整宽可见：clipLeftPx=0, clipRightPx=直读宽度（px）
    const vpTop: number = useVis ? this.visibleRectHolder.visTop : 0
    const vpBottom: number = useVis ? this.visibleRectHolder.visBottom : this.screenHeightPx
    const clipTopPx: number = Math.max(vpTop, Math.min(vpBottom, globalTop))
    const clipBottomPx: number = Math.min(vpBottom, Math.max(vpTop, globalBottom))
    const viewport: ParagraphViewport = {
      ready: clipBottomPx > clipTopPx && rect.width > 0,
      clipTopPx: clipTopPx - globalTop,
      clipBottomPx: clipBottomPx - globalTop,
      clipLeftPx: 0,
      clipRightPx: rect.width,
      widthPx: rect.width
    }
    // 链接矩形：缓存命中则直接求交；置脏（内容/尺寸变化）时重算一次
    if (this.linkBoxesDirty) {
      const boxes: Array<Array<text.TextBox>> | null = computeLinkBoxes(this.textController, this.httpLinks)
      if (boxes === null) {
        // 文本尚未完成布局：保持脏标记，本次不做翻转（避免用空矩形把链接误判为不可见）
        return
      }
      this.linkBoxes = boxes
      this.linkBoxesDirty = false
    }
    const result = evaluateLinkExposure(viewport, this.exposureThreshold, this.httpLinks, this.linkBoxes)
    for (const link of result.becameVisible) {
      this.elementExposureCallback?.({ eventType: 'link', visible: true, data: link.linkUrl ?? '' })
    }
    for (const link of result.becameHidden) {
      this.elementExposureCallback?.({ eventType: 'link', visible: false, data: link.linkUrl ?? '' })
    }
  }

  /**
   * 刷新数据
   */
  refreshData() {
    const children = this.node.children
    if (children.length === 0) {
      for (const old of this.list) {
        old.releaseOwnPixelMaps()
      }
      this.list = []
      this.httpLinks = []
      this.linkBoxes = []
      this.httpLinksDirty = true
      this.linkBoxesDirty = true
      return
    }
    // 图片尺寸保留仅当旧列表含图片子节点时才有意义（无图时恢复循环本就是空转）——
    // 纯文本标题（占绝大多数）跳过3个Map的分配与填充
    let hasImageChildren = false
    for (const oldChild of this.list) {
      if (oldChild.imageUrl !== undefined) {
        hasImageChildren = true
        break
      }
    }
    let needImageResize: boolean = false
    if (hasImageChildren) {
      const oldImageSizes: Map<string, number[]> = new Map()
      const oldImageNaturalSizes: Map<string, number[]> = new Map()
      const oldImageStyles: Map<string, string> = new Map()
      for (const oldChild of this.list) {
        if (oldChild.imageUrl !== undefined) {
          if (oldChild.imageWidth !== undefined && oldChild.imageWidth > 0 && oldChild.imageHeight !== undefined) {
            oldImageSizes.set(oldChild.imageUrl, [oldChild.imageWidth, oldChild.imageHeight])
          }
          if (oldChild.imageNaturalWidth !== undefined && oldChild.imageNaturalHeight !== undefined) {
            oldImageNaturalSizes.set(oldChild.imageUrl, [oldChild.imageNaturalWidth, oldChild.imageNaturalHeight])
          }
          oldImageStyles.set(oldChild.imageUrl,
            `${oldChild.imageStyleWidth ?? ''}|${oldChild.imageStyleHeight ?? ''}|${oldChild.imageStyleWidthPercent ?? ''}|${oldChild.imageStyleHeightPercent ?? ''}|${oldChild.imageRadius ?? ''}`)
        }
      }
      for (const newChild of children) {
        if (newChild.imageUrl !== undefined) {
          const oldNaturalSize = oldImageNaturalSizes.get(newChild.imageUrl)
          if (oldNaturalSize) {
            newChild.imageNaturalWidth = oldNaturalSize[0]
            newChild.imageNaturalHeight = oldNaturalSize[1]
          }
          const oldStyleKey = oldImageStyles.get(newChild.imageUrl)
          const newStyleKey = `${newChild.imageStyleWidth ?? ''}|${newChild.imageStyleHeight ?? ''}|${newChild.imageStyleWidthPercent ?? ''}|${newChild.imageStyleHeightPercent ?? ''}|${newChild.imageRadius ?? ''}`
          if (oldStyleKey === newStyleKey) {
            const oldSize = oldImageSizes.get(newChild.imageUrl)
            if (oldSize) {
              newChild.imageWidth = oldSize[0]
              newChild.imageHeight = oldSize[1]
            }
          } else {
            // 样式变化：不能沿用旧显示尺寸；同URL图片已加载不会再触发onComplete，
            // 需按缓存自然尺寸立即重算（对齐仓颉节点替换后refreshSpanImage重算行为）
            needImageResize = true
          }
        }
      }
    }
    const oldList = this.list
    this.list = [...children]
    if (needImageResize) {
      this.refreshImageSizes()
    }
    if (oldList.length > 0) {
      const newSet: Set<NodeView> = new Set<NodeView>(children)
      for (const old of oldList) {
        if (!newSet.has(old)) {
          old.releaseOwnPixelMaps()
        }
      }
    }
    this.tryEnqueueLatexLoading()
    // 标记 httpLinks 脏：list 变了偏移必变。dirty=true 后：已启用→下面立即重算；未启用（config
    // 尚未同步）→跳过，dirty 留 true，待 config 同步后 scheduleExposure 懒补算。
    this.httpLinksDirty = true
    this.linkBoxesDirty = true // 内容变了：链接字符偏移与渲染矩形都要重算
    // 仅在启用曝光时重算http链接字符偏移并触发评估；未设回调时跳过（省遍历开销）
    if (this.isExposureEnabled()) {
      // 标题无脚注前缀，footnotePrefixLen=0；computeLinkRanges 与 headingInlineItem 渲染顺序一致
      this.httpLinks = computeLinkRanges(this.list, this.theme.globalTheme.isLineBreak, 0)
      this.httpLinksDirty = false
      this.scheduleExposure()
    }
  }

  /**
   * 聚合主题变化回调（方案二：集中观察合并发布）：
   * 普通样式由声明式链路（spanXXX/headingXXX工具函数参数来自this.theme.xxxTheme深层属性）自动刷新，
   * 此处按代次差分重建需要异步生成的派生资源：链接图标像素图/公式像素图/图片显示尺寸。
   */
  onThemeChanged(): void {
    if (this.theme !== this.lastTheme) {
      // 主题实例整体替换（接入方切换亮暗主题等）：新实例各代次从0起算，与旧实例代次无对应关系，
      // 不可做差分；重建基线并把派生资源全类别重建一次
      const isFirstBinding: boolean = this.lastTheme === undefined
      this.lastTheme = this.theme
      this.lastPlainVersion = this.theme.renderPlainVersion
      this.lastLinkVersion = this.theme.renderLinkVersion
      this.lastLatexVersion = this.theme.renderLatexVersion
      this.lastImageVersion = this.theme.renderImageVersion
      if (!isFirstBinding) {
        this.refreshLinkIconResources()
        this.refreshLatexResources()
        this.refreshImageSizes()
      }
      return
    }
    const linkChanged: boolean = this.theme.renderLinkVersion !== this.lastLinkVersion
    const latexChanged: boolean = this.theme.renderLatexVersion !== this.lastLatexVersion
    const imageChanged: boolean = this.theme.renderImageVersion !== this.lastImageVersion
    if (!linkChanged && !latexChanged && !imageChanged
      && this.theme.renderPlainVersion === this.lastPlainVersion) {
      return
    }
    this.lastPlainVersion = this.theme.renderPlainVersion
    this.lastLinkVersion = this.theme.renderLinkVersion
    this.lastLatexVersion = this.theme.renderLatexVersion
    this.lastImageVersion = this.theme.renderImageVersion
    if (linkChanged) {
      this.refreshLinkIconResources()
    }
    if (latexChanged) {
      this.refreshLatexResources()
    }
    if (imageChanged) {
      this.refreshImageSizes()
    }
  }

  /**
   * 统一更新选区（方案4.1）：起止坐标一次写入，渲染（.selection）与复制（自定义菜单）
   * 读取同一对坐标，消除两个@State分两次写入引发的重复刷新与中间状态
   */
  private updateSelection(start: number, end: number): void {
    this.selection = new SelectionRange(start, end)
  }

  /**
   * 链接图标样式变化：释放旧图标像素图并重置尝试标志，重新生成
   */
  private refreshLinkIconResources(): void {
    for (const child of this.list) {
      if ((child.nodeType === "Link" || child.nodeType === "HeadLink") && child.isLinkStyle
        && child.linkIconPixelMap !== undefined) {
        try {
          child.linkIconPixelMap.release()
        } catch (e) {
          console.error('Heading linkIconPixelMap release failed: ' + (e instanceof Error ? e.stack : String(e)))
        }
        child.linkIconPixelMap = undefined
        child.linkIconTried = false
      }
    }
    this.tryGenerateLinkIcons()
    // 图标尺寸变化会改变文本布局，链接渲染矩形与曝光评估需重算
    this.linkBoxesDirty = true
    this.scheduleExposure()
  }

  /**
   * 数学公式样式变化：释放旧公式像素图并重新入队加载（按新字号/颜色/格式重新渲染）
   */
  private refreshLatexResources(): void {
    for (const child of this.list) {
      if (child.nodeType === "LatexMathNode" && child.latexPixelMap !== undefined) {
        try {
          child.latexPixelMap.release()
        } catch (e) {
          console.error('Heading latexPixelMap release failed: ' + (e instanceof Error ? e.stack : String(e)))
        }
        child.latexPixelMap = undefined
        child.latexIsLoading = false
      }
    }
    this.tryEnqueueLatexLoading()
  }

  /**
   * 图片样式变化：按新主题尺寸约束与缓存的图片自然尺寸重算显示宽高
   */
  private refreshImageSizes(): void {
    let changed: boolean = false
    for (const child of this.list) {
      if (child.imageUrl === undefined) {
        continue
      }
      // 自然尺寸以onComplete写入节点的值为准，节点重建丢失时用组件缓存兜底
      const cached: number[] | undefined = this.imageNaturalSizes.get(child.imageUrl)
      let naturalW: number = child.imageNaturalWidth ?? 0
      let naturalH: number = child.imageNaturalHeight ?? 0
      if (naturalW <= 0 && cached !== undefined) {
        naturalW = cached[0]
      }
      if (naturalH <= 0 && cached !== undefined) {
        naturalH = cached[1]
      }
      if (naturalW <= 0 || naturalH <= 0) {
        continue // 未加载完成：onComplete回调会用新主题重新计算
      }
      const effectiveWidth: number = this.componentWidth > 0 ? this.componentWidth : px2vp(naturalW)
      const l = imageWidthAndHeight(
        effectiveWidth,
        naturalW,
        naturalH,
        imageStyleWidthPx(child, vp2px(effectiveWidth)) ??
        (this.theme.imageTheme.imageWidth !== undefined ? vp2px(this.theme.imageTheme.imageWidth) : undefined),
        imageStyleHeightPx(child, vp2px(effectiveWidth)) ??
        (this.theme.imageTheme.imageHeight !== undefined ? vp2px(this.theme.imageTheme.imageHeight) : undefined),
        this.theme.imageTheme.imageMaxWidth,
        this.theme.imageTheme.imageMaxHeight,
        this.theme.imageTheme.imageFixedRatioWidth,
        this.theme.imageTheme.imageMaximumWidth
      )
      if (l[0] > 0 && l[1] > 0) {
        const newWidth: number = px2vp(l[0])
        const newHeight: number = px2vp(l[1])
        if (child.imageWidth !== newWidth || child.imageHeight !== newHeight) {
          child.imageWidth = newWidth
          child.imageHeight = newHeight
          changed = true
        }
      }
    }
    if (changed) {
      this.list = [...this.list]
    }
  }

  /**
   * 行内数学公式ImageSpan显示宽度（vp）
   * 按位图实际尺寸显示；宽度超过父布局宽度时等比缩小
   */
  private latexSpanWidth(item: NodeView): number {
    const imgWidth: number = px2vp(item.latexImageWidth)
    if (imgWidth > 0 && this.componentWidth > 0 && imgWidth > this.componentWidth) {
      return this.componentWidth
    }
    return imgWidth
  }

  /**
   * 行内数学公式ImageSpan显示高度（vp）
   * 与latexSpanWidth保持同一等比缩放比例，避免宽高比失真
   */
  private latexSpanHeight(item: NodeView): number {
    const imgWidth: number = px2vp(item.latexImageWidth)
    const imgHeight: number = px2vp(item.latexImageHeight)
    if (imgWidth > 0 && this.componentWidth > 0 && imgWidth > this.componentWidth) {
      return imgHeight * (this.componentWidth / imgWidth)
    }
    return imgHeight
  }

  /**
   * 数学公式异步加载入队（从onListChanged提取，refreshData直接调用，不依赖@Watch链）
   * task 返回 Promise<void>：LatexParseQueue 在promise上自动挂 .then/.catch，
   * 即便 task 内部 promise 链丢 rejection 也能兜底推进队列，避免永久卡死。
   */
  private tryEnqueueLatexLoading(): void {
    if (!this.isLatexMathEnabled) {
      return
    }
    for (const child of this.list) {
      if (child.nodeType === "LatexMathNode" && !child.latexIsLoading && child.latexPixelMap === undefined) {
        child.latexIsLoading = true
        LatexParseQueue.enqueue((): Promise<void> => {
          if (this.isAlive) {
            return this.loadLatexImage(child)
          } else {
            child.latexIsLoading = false
            return Promise.resolve()
          }
        })
      }
    }
  }

  /**
   * list变化时触发数学公式异步加载（从refreshData移出，避免每次流式输出都跑for循环）
   */
  onListChanged() {
    this.tryReplaceImages()
    this.decodeSpanRawFileImages()
    this.tryGenerateLinkIcons()
    this.tryEnqueueLatexLoading()
  }

  /**
   * 判断当前list是否仅含一个Link节点（用于列表上下文是否图片化判断）
   */
  private isSingleLinkNode(): boolean {
    if (this.list.length !== 1) {
      return false
    }
    const node = this.list[0]
    return node.nodeType === "Link" || node.nodeType === "HeadLink"
  }

  /**
   * 根据链接URL和文本计算图标外边距
   */
  private getLinkIconMargin(item: NodeView): number {
    const iconType = item.linkIconType
    if (iconType === LINK_ICON_TYPE_CIRCLE) {
      return this.theme.linkTheme.linkCircleIconMargin
    } else if (iconType === LINK_ICON_TYPE_RECT) {
      return this.theme.linkTheme.linkRectIconMargin
    } else {
      return this.theme.linkTheme.linkRectToolIconMargin
    }
  }

  /**
   * 异步生成链接图标PixelMap（通过C++原生绘图）
   */
  private tryGenerateLinkIcons(): void {
    for (const child of this.list) {
      if ((child.nodeType === "Link" || child.nodeType === "HeadLink") && child.isLinkStyle && !child.linkIconTried) {
        child.linkIconTried = true
        child.linkIconText = child.nodeText
        child.linkIconType = computeLinkIconInfo(child.linkUrl ?? "", child.nodeText).iconType
        generateLinkIconPixelMap(child.nodeText, child.linkUrl ?? "", this.theme.linkTheme)
          .then((result: LinkIconResult | undefined) => {
            if (!this.isAlive || result === undefined) {
              if (result !== undefined) {
                try {
                  result.pixelMap.release()
                } catch (e) {
                  console.error('Heading linkIcon pixelMap release failed: ' + (e instanceof Error ? e.stack : String(e)))
                }
              }
              return
            }
            if (this.list.indexOf(child) < 0) {
              try {
                result.pixelMap.release()
              } catch (e) {
                console.error('Heading linkIcon pixelMap release failed: ' + (e instanceof Error ? e.stack : String(e)))
              }
              return
            }
            // 流式输出中文本可能已变化，检查是否仍是生成时的文本
            if (child.linkIconText !== child.nodeText) {
              try {
                result.pixelMap.release()
              } catch (e) {
                console.error('Heading linkIcon pixelMap release failed: ' + (e instanceof Error ? e.stack : String(e)))
              }
              return
            }
            if (child.linkIconPixelMap !== undefined) {
              try {
                child.linkIconPixelMap.release()
              } catch (e) {
                console.error('linkIconPixelMap release failed: ' + (e instanceof Error ? e.stack : String(e)))
              }
            }
            child.linkIconPixelMap = result.pixelMap
            child.linkIconWidth = result.width
            child.linkIconHeight = result.height
            this.list = [...this.list]
          })
          .catch((e: Error) => {
            console.error('Heading linkIcon generation failed: ' + (e instanceof Error ? e.stack : String(e)))
          })
      }
    }
  }

  /**
   * 异步替换图片：调用imageReplaceCallback获取原始字节→转为PixelMap→更新ImageSpan渲染
   */
  private tryReplaceImages(): void {
    if (this.imageReplaceCallback === undefined) {
      return
    }
    for (const child of this.list) {
      if (child.imageUrl !== undefined && !child.imageReplaceTried) {
        child.imageReplaceTried = true
        this.imageReplaceCallback(child.imageUrl).then((buffer: ArrayBuffer | undefined) => {
          if (!this.isAlive || child.isReleased) {
            return
          }
          if (buffer === undefined) {
            // 对齐仓颉：替换数据缺失时重置解析标记，允许下次刷新重试
            child.imageReplaceTried = false
            return
          }
          if (this.list.indexOf(child) < 0) {
            return
          }
          const imageSource: image.ImageSource = image.createImageSource(new Uint8Array(buffer).slice(0, buffer.byteLength).buffer as ArrayBuffer) // 与占位图成功路径逐字节一致：Uint8Array.slice拷贝出引擎侧新ArrayBuffer
          imageSource.createPixelMap().then((pm: PixelMap) => {
            try {
              imageSource.release()
            } catch (e) {
              console.error('Heading imageSource release failed: ' + (e instanceof Error ? e.stack : String(e)))
            }
            if (!this.isAlive || child.isReleased || this.list.indexOf(child) < 0) {
              try {
                pm.release()
              } catch (e) {
                console.error('Heading PixelMap release failed: ' + (e instanceof Error ? e.stack : String(e)))
              }
              return
            }
            child.imageReplacePixelMap = pm
            // 对齐仓颉：按替换图自身尺寸重算行内替换图宽高，
            // 避免复用原URL图缓存宽高在替换图比例不符时拉伸变形
            const replaceInfo = pm.getImageInfoSync()
            const replaceW: number = replaceInfo.size.width
            const replaceH: number = replaceInfo.size.height
            if (replaceW > 0 && replaceH > 0) {
              const replaceEffectiveWidth: number = this.componentWidth > 0
                ? this.componentWidth
                : px2vp(replaceW)
              const rl = imageWidthAndHeight(
                replaceEffectiveWidth,
                replaceW,
                replaceH,
                imageStyleWidthPx(child, vp2px(replaceEffectiveWidth)) ??
                (this.theme.imageTheme.imageWidth !== undefined ? vp2px(this.theme.imageTheme.imageWidth) : undefined),
                imageStyleHeightPx(child, vp2px(replaceEffectiveWidth)) ??
                (this.theme.imageTheme.imageHeight !== undefined ? vp2px(this.theme.imageTheme.imageHeight) : undefined),
                this.theme.imageTheme.imageMaxWidth,
                this.theme.imageTheme.imageMaxHeight,
                this.theme.imageTheme.imageFixedRatioWidth,
                this.theme.imageTheme.imageMaximumWidth
              )
              if (rl[0] > 0 && rl[1] > 0) {
                child.imageReplaceWidth = px2vp(rl[0])
                child.imageReplaceHeight = px2vp(rl[1])
                // 对齐仓颉：URL替换图写回节点尺寸缓存，本地图(rawfile)替换图不写回，避免污染原始图片缓存
                const replaceUrl: string = child.imageUrl ?? ""
                if (!replaceUrl.startsWith('./') && !replaceUrl.startsWith('../')) {
                  child.imageNaturalWidth = replaceW
                  child.imageNaturalHeight = replaceH
                  this.imageNaturalSizes.set(replaceUrl, [replaceW, replaceH])
                }
              }
            }
            this.list = [...this.list]
          }).catch((e: Error) => {
            console.error('Heading imageReplace failed: ' + (e instanceof Error ? e.stack : String(e)))
            // 对齐仓颉：解码失败时重置解析标记，允许下次刷新重试
            child.imageReplaceTried = false
            try {
              imageSource.release()
            } catch (err) {
              console.error('Heading imageSource release in catch failed: ' + (err instanceof Error ? err.stack : String(err)))
            }
          })
        }).catch((e: Error) => {
          console.error('Heading imageReplace failed: ' + (e instanceof Error ? e.stack : String(e)))
        })
      }
    }
  }

  /**
   * 行内本地图片字节预解码（对齐仓颉spanImagePixelMap通道：getRawFileContent → createImageSource →
   * createPixelMap() 无desiredSize原尺寸解码，替代ImageSpan($rawfile)句柄解码，消除双端采样差异）。
   * 解码后写回节点并强制列表diff，经key的bit11（spanImagePixelMap就绪位）触发该span切换渲染。
   */
  private decodeSpanRawFileImages(): void {
    for (const child of this.list) {
      if (child.spanImageTried || child.spanImagePixelMap !== undefined) {
        continue // 已尝试/已就绪，不重复解码
      }
      const url = child.imageUrl ?? ""
      if (!(url.startsWith('./') || url.startsWith('../'))) {
        continue // URL图片走ImageSpan(url)通道
      }
      const path = resolveRawfilePath(url)
      child.spanImageTried = true // 对齐仓颉spanImageTried：无论成败只解码一次
      if (path === "") {
        continue // 非法路径：置tried后走原通道
      }
      // 显示不依赖此解码（渲染链兜底ImageSpan($rawfile)）；解码仅用于PixelMap复用与尺寸预测量，失败只记日志
      queuedGetRawFileContent(getContext(this).resourceManager, path).then((buffer: ArrayBuffer) => {
        if (!this.isAlive || child.isReleased || this.list.indexOf(child) < 0) {
          return
        }
        const imageSource: image.ImageSource = image.createImageSource(new Uint8Array(buffer).slice(0, buffer.byteLength).buffer as ArrayBuffer) // 与占位图成功路径逐字节一致：Uint8Array.slice拷贝出引擎侧新ArrayBuffer
        imageSource.createPixelMap().then((pm: PixelMap) => {
          try {
            imageSource.release()
          } catch (e) {
            console.error('Heading span imageSource release failed: ' + (e instanceof Error ? e.stack : String(e)))
          }
          if (!this.isAlive || child.isReleased || this.list.indexOf(child) < 0) {
            try {
              pm.release()
            } catch (e) {
              console.error('Heading span PixelMap release failed: ' + (e instanceof Error ? e.stack : String(e)))
            }
            return
          }
          child.spanImagePixelMap = pm
          // 对齐仓颉：按本图尺寸重算行内宽高并写回natural缓存（本地原图允许写回）
          const info = pm.getImageInfoSync()
          const nw: number = info.size.width
          const nh: number = info.size.height
          if (nw > 0 && nh > 0) {
            child.imageNaturalWidth = nw
            child.imageNaturalHeight = nh
            this.imageNaturalSizes.set(url, [nw, nh])
            const effectiveWidth: number = this.componentWidth > 0
              ? this.componentWidth
              : px2vp(nw)
            const l = imageWidthAndHeight(
              effectiveWidth,
              nw,
              nh,
              imageStyleWidthPx(child, vp2px(effectiveWidth)) ??
              (this.theme.imageTheme.imageWidth !== undefined ? vp2px(this.theme.imageTheme.imageWidth) : undefined),
              imageStyleHeightPx(child, vp2px(effectiveWidth)) ??
              (this.theme.imageTheme.imageHeight !== undefined ? vp2px(this.theme.imageTheme.imageHeight) : undefined),
              this.theme.imageTheme.imageMaxWidth,
              this.theme.imageTheme.imageMaxHeight,
              this.theme.imageTheme.imageFixedRatioWidth,
              this.theme.imageTheme.imageMaximumWidth
            )
            if (l[0] > 0 && l[1] > 0) {
              child.imageWidth = px2vp(l[0])
              child.imageHeight = px2vp(l[1])
            }
          }
          this.list = [...this.list]
        }).catch((e: Error) => {
          console.error('Heading span image decode failed: ' + (e instanceof Error ? e.stack : String(e)))
          try {
            imageSource.release()
          } catch (err) {
            console.error('Heading span imageSource release in catch failed: ' + (err instanceof Error ? err.stack : String(err)))
          }
        })
      }).catch((e: Error) => {
        console.error('Heading span rawfile read failed: ' + (e instanceof Error ? e.stack : String(e)))
      })
    }
  }

  /**
   * 异步加载数学公式图片
   * 流式输出时latex文本可能增长，需捕获调用时的文本，回调中校验是否已过期，
   * 避免旧文本的图片覆盖新状态（旧图片闪烁/内存泄漏）。
   * 返回 Promise<void>：让 LatexParseQueue 在promise上自动接管 .then/.catch，确保任何异步 rejection 都能推进队列。
   *
   * @param item 节点视图
   */
  private loadLatexImage(item: NodeView): Promise<void> {
    const capturedNodeText: string = item.nodeText
    const strLatexMath: string = this.latexStrCallback(capturedNodeText)
    // 行内latex位图textSize用fp2px：与仓颉行内口径及ArkTS块级口径统一（同MarkdownParagraph行内latex）
    const textSize: number = fp2px(this.theme.latexMathTheme.latexMathTextSize)
    const textColor: number = resourceColorToNumber(this.theme.latexMathTheme.latexMathTextColor, getContext(this).resourceManager)
    const bgColor: number = resourceColorToNumber(this.theme.latexMathTheme.latexMathBackgroundColor, getContext(this).resourceManager)
    const colorFormat: LatexMathColorFormat = this.theme.latexMathTheme.latexMathColorFormat === 0
      ? LatexMathColorFormat.COLOR_FORMAT_RGB_565
      : LatexMathColorFormat.COLOR_FORMAT_BGRA_8888
    const resPath: string | undefined = this.theme.latexMathTheme.latexMathResPath

    return latexStringToImage(strLatexMath, textSize, textColor, bgColor, colorFormat, resPath)
      .then((buffer: ArrayBuffer) => {
        if (!this.isAlive || item.isReleased) {
          item.latexIsLoading = false
          return
        }
        const imageSource: image.ImageSource = image.createImageSource(new Uint8Array(buffer).slice(0, buffer.byteLength).buffer as ArrayBuffer) // 与占位图成功路径逐字节一致：Uint8Array.slice拷贝出引擎侧新ArrayBuffer
        return imageSource.createPixelMap().then((pm: PixelMap) => {
          try {
            imageSource.release()
          } catch (e) {
            console.error('Heading ImageSource release failed: ' + (e instanceof Error ? e.stack : String(e)))
          }
          if (!this.isAlive || item.isReleased) {
            try {
              pm.release()
            } catch (e) {
              console.error('Heading PixelMap release failed: ' + (e instanceof Error ? e.stack : String(e)))
            }
            item.latexIsLoading = false
            return
          }
          return pm.getImageInfo().then((info: image.ImageInfo) => {
            if (!this.isAlive || item.isReleased) {
              try {
                pm.release()
              } catch (e) {
                console.error('Heading PixelMap release failed: ' + (e instanceof Error ? e.stack : String(e)))
              }
              item.latexIsLoading = false
              return
            }
            // 流式输出中文本可能已变化，丢弃过期结果
            // 重新触发onListChanged检查是否需要为新文本重新入队加载
            if (item.nodeText !== capturedNodeText) {
              try {
                pm.release()
              } catch (e) {
                console.error('Heading PixelMap release failed: ' + (e instanceof Error ? e.stack : String(e)))
              }
              this.list = [...this.list]
              return
            }
            // 释放旧PixelMap（防御性：理论上此处应为undefined）
            if (item.latexPixelMap !== undefined) {
              try {
                item.latexPixelMap.release()
              } catch (e) {
                console.error('Heading latexPixelMap release failed: ' + (e instanceof Error ? e.stack : String(e)))
              }
            }
            item.latexPixelMap = pm
            item.latexImageData = buffer
            item.latexImageWidth = info.size.width
            item.latexImageHeight = info.size.height
            item.latexIsLoading = false
            this.list = [...this.list]
          }).catch((e: Error) => {
            console.error('Heading loadLatexImage getImageInfo failed: '
              + (e instanceof Error ? e.stack : String(e)))
            try {
              pm.release()
            } catch (err) {
              console.error('Heading PixelMap release failed: ' + (err instanceof Error ? err.stack : String(err)))
            }
            // 仅当文本未变化时才重置loading，避免覆盖新一轮加载的loading状态
            if (item.nodeText === capturedNodeText) {
              item.latexIsLoading = false
            }
          })
        }).catch((e: Error) => {
          console.error('Heading loadLatexImage createPixelMap failed: '
            + (e instanceof Error ? e.stack : String(e)))
          try {
            imageSource.release()
          } catch (err) {
            console.error('Heading ImageSource release failed: ' + (err instanceof Error ? err.stack : String(err)))
          }
          if (item.nodeText === capturedNodeText) {
            item.latexIsLoading = false
          }
        })
      })
      .catch((e: Error) => {
        console.error('Heading loadLatexImage latexStringToImage failed: '
          + (e instanceof Error ? e.stack : String(e)))
        if (item.nodeText === capturedNodeText) {
          item.latexIsLoading = false
        }
      })
  }

  // 更新文本内容
  /**
   * 惰性计算标题纯文本内容（长按复制/自定义菜单使用）
   * 之前在ForEach keygen中用 string += 逐段累加：框架每次diff重跑keygen导致
   * 文本重复累加和O(n²)字符串拷贝。改为使用点单次计算（parts数组 + join）。
   *
   * @return 标题文本内容
   */
  private buildTextContent(): string {
    const parts: string[] = []
    for (const item of this.list) {
      this.appendTextContent(item, parts)
    }
    return parts.join("")
  }

  /**
   * 按节点类型将单个内联节点的文本追加到parts
   */
  private appendTextContent(item: NodeView, parts: string[]): void {
    if (item.nodeType === "Text" || item.nodeType === "Code" || item.nodeType === "Footnote") {
      parts.push(item.nodeText)
    } else if (item.nodeType === "SoftLineBreak") {
      // 软换行
      parts.push(spanSoftLineBreak(this.theme.globalTheme.isLineBreak))
    } else if (item.nodeType === "HardLineBreak") {
      // 硬换行
      parts.push("\n")
    } else if (item.nodeType === "Link" || item.nodeType === "HeadLink" || item.nodeType === "LatexMathNode" ||
      item.nodeType === "Image" || item.nodeType === "StyleImage" || item.nodeType === "ImageHtmlNode") {
      // 非文本节点，不处理
    } else {
      parts.push(item.nodeText)
    }
  }

  // 参数变化时的回调
  onParamChange(): void {
    if (this.needHideMenu) {
      this.startDelay() // 参数变为 true：启动延时
    } else {
      this.cancelDelay() // 参数变为 false：取消延时
    }
  }

  // 启动弹窗关闭判断延时
  private startDelay(): void {
    this.cancelDelay() // 先清除之前的定时器，防止重复
    this.timerId = setTimeout(() => {
      this.timerId = -1
      if (!this.isAlive) {
        return
      }
      // 延时到期，再次检查参数状态，参数仍为 true，关闭长按菜单
      if (this.needHideMenu) {
        this.updateSelection(-1, -1)
        this.textController.closeSelectionMenu()
      }
    }, this.delayTime)
  }

  // 取消弹窗关闭判断延时
  private cancelDelay(): void {
    if (this.timerId !== -1) {
      clearTimeout(this.timerId)
      this.timerId = -1
    }
  }
}
