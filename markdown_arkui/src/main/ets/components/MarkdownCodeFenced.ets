import { codeStringToColorString, PrismBlock, PrismNode, PrismRes } from "@cangjie-tpc/prism_hybrid"
import { CodeFormatTS } from "@cangjie-tpc/codeformat_hybrid"
import { NodeView } from "../model/NodeView"
import { CodeBlockTheme } from "../theme/CodeBlockTheme"
import { CodeLineComponent } from "./MarkdownCodeLine"
import { CodeTitleComponent } from "./MarkdownCodeTitle"
import { getPrismNodes } from "../utils/MarkdownUtils"

/**
 * 围栏代码块控件
 */
@Component
export struct MarkdownCodeFenced {
  @ObjectLink @Watch('refreshData') node: NodeView // 围栏代码块自身节点数据
  @ObjectLink codeBlockTheme: CodeBlockTheme // 代码块样式
  codeCopyCallback?: (code: string) => void // 代码复制点击事件
  codeFullScreenCallback?: (code: string, language: string | undefined) => void // 代码全屏点击事件
  @State codeText: string = "" // 代码内容
  @State info: string | undefined = undefined // 代码类型
  @State lineArray: Array<number> = new Array<number>() // 代码行数显示数据列表
  @State prismBlocks: Array<PrismBlock> = new Array<PrismBlock>() // 高亮代码块列表
  @State defaultFontColor: number = 0 // 默认文本颜色
  private isAlive: boolean = false // 组件是否存活
  private parseVersion: number = 0 // 解析版本号，每次解析递增
  private appliedVersion: number = 0 // 已应用的版本号，用于丢弃过期的异步解析结果
  private timerId: number = -1 // setTimeout定时器ID
  private codeFormatTS: CodeFormatTS | null = null // 代码格式化工具实例
  // 内容签名缓存：增量/流式场景 @Watch 常因节点其他 observed 属性变化而触发，
  // 但代码原文/语言/格式化配置未变时，split+行号重建+高亮重解析结果恒相同，可整体跳过
  private signedCodeText: string | undefined = undefined // 上次处理的代码原文（undefined=尚未初始化，首次必执行）
  private signedCodeInfo: string | undefined = undefined // 上次代码语言
  private signedFormat: boolean = false // 上次 codeBlockIsCodeFormat
  private signedUseTab: boolean = false // 上次 codeBlockUseTab
  private signedIndentWidth: Length = '' // 上次 codeBlockIndentWidth（参与格式化输出）

  aboutToAppear(): void {
    this.isAlive = true
    this.refreshData()
  }

  aboutToDisappear(): void {
    this.isAlive = false
    if (this.timerId !== -1) {
      clearTimeout(this.timerId)
      this.timerId = -1
    }
  }

  build() {
    Column() {
      CodeTitleComponent({
        codeText: this.codeText,
        info: this.info ?? '',
        codeBlockTheme: this.codeBlockTheme,
        codeCopyCallback: this.codeCopyCallback,
        codeFullScreenCallback: this.codeFullScreenCallback
      })
      Row() {
        CodeLineComponent({ lineArray: this.lineArray, codeBlockTheme: this.codeBlockTheme })
        this.codeBlockComponent()
      }
      .alignItems(VerticalAlign.Top)
    }
    .borderRadius({
      topLeft: this.codeBlockTheme.codeBlockRadiusTopLeft,
      topRight: this.codeBlockTheme.codeBlockRadiusTopRight,
      bottomLeft: this.codeBlockTheme.codeBlockRadiusBottomLeft,
      bottomRight: this.codeBlockTheme.codeBlockRadiusBottomRight
    })
    .borderColor(this.codeBlockTheme.codeBlockBorderColor)
    .borderWidth(this.codeBlockTheme.codeBlockBorderWidth)
    .borderStyle(this.codeBlockTheme.codeBlockBorderStyle)
    .backgroundColor(this.codeBlockTheme.codeBlockBackgroundColor)
    .padding({
      top: this.codeBlockTheme.codeBlockPaddingTop,
      right: this.codeBlockTheme.codeBlockPaddingRight,
      bottom: this.codeBlockTheme.codeBlockPaddingBottom,
      left: this.codeBlockTheme.codeBlockPaddingLeft
    })
    .margin({
      top: this.codeBlockTheme.codeBlockMarginTop,
      right: this.codeBlockTheme.codeBlockMarginRight,
      bottom: this.codeBlockTheme.codeBlockMarginBottom,
      left: this.codeBlockTheme.codeBlockMarginLeft
    })
  }

  /**
   * 代码块文本内容部分
   * 不使用if/else切换高亮/原始文本，避免分支不刷新
   */
  @Builder
  codeBlockComponent() {
    Scroll() {
      Column() {
        ForEach(
          this.prismBlocks,
          (block: PrismBlock, index: number) => {
            Text() {
              ForEach(
                getPrismNodes(block),
                (node: PrismNode) => {
                  Span(node.text)
                    .fontColor(node.color ?? this.codeBlockTheme.codeBlockTextFontColor ?? this.defaultFontColor)
                    .letterSpacing(this.codeBlockTheme.codeBlockTextLetterSpacing)
                },
                (node: PrismNode, nodeIdx: number) => `${nodeIdx}-${node.text}-${node.color}`
              )
            }
            .fontFamily(this.codeBlockTheme.codeBlockTextFontFamily)
            .fontSize(this.codeBlockTheme.codeBlockTextFontSize)
            .fontWeight(this.codeBlockTheme.codeBlockTextFontWeight)
            .fontStyle(this.codeBlockTheme.codeBlockTextFontStyle)
            .lineHeight(this.codeBlockTheme.codeBlockTextLineHeight)
            .textAlign(TextAlign.Start)
          },
          (block: PrismBlock, index: number) => {
            return `${index}-${block.getText()}`
          }
        )

        Text(this.codeText)
          .fontFamily(this.codeBlockTheme.codeBlockTextFontFamily)
          .fontSize(this.codeBlockTheme.codeBlockTextFontSize)
          .fontWeight(this.codeBlockTheme.codeBlockTextFontWeight)
          .fontStyle(this.codeBlockTheme.codeBlockTextFontStyle)
          // issue #730：rawText 兜底样式与高亮路径保持一致，补挂 letterSpacing
          .letterSpacing(this.codeBlockTheme.codeBlockTextLetterSpacing)
          .fontColor(this.codeBlockTheme.codeBlockTextFontColor)
          .lineHeight(this.codeBlockTheme.codeBlockTextLineHeight)
          .textAlign(TextAlign.Start)
          .visibility(this.prismBlocks.length === 0 ? Visibility.Visible : Visibility.None)
      }
      .alignItems(HorizontalAlign.Start)
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .align(Alignment.Start)
    .layoutWeight(1)
    .margin({
      left: this.codeBlockTheme.codeBlockTextMarginLeft,
      right: this.codeBlockTheme.codeBlockTextMarginRight
    })
  }

  /**
   * 刷新数据
   * 增量/流式优化：代码原文、语言与格式化相关配置均未变时直接返回，
   * 避免每次 @Watch 触发都重跑 split + 行号数组重建 + 高亮重解析（结果恒相同）
   */
  refreshData(): void {
    const newText = this.node.nodeText
    const newInfo = this.node.codeInfo
    const newFormat = this.codeBlockTheme.codeBlockIsCodeFormat
    const newUseTab = this.codeBlockTheme.codeBlockUseTab
    const newIndentWidth = this.codeBlockTheme.codeBlockIndentWidth
    if (this.signedCodeText !== undefined &&
      newText === this.signedCodeText && newInfo === this.signedCodeInfo &&
      newFormat === this.signedFormat && newUseTab === this.signedUseTab &&
      newIndentWidth === this.signedIndentWidth) {
      return
    }
    this.signedCodeText = newText
    this.signedCodeInfo = newInfo
    this.signedFormat = newFormat
    this.signedUseTab = newUseTab
    this.signedIndentWidth = newIndentWidth
    this.codeText = newText
    this.info = newInfo
    if (newFormat) {
      this.codeText = this.formatCode(this.info, this.codeText)
    }
    let arr = this.codeText.split("\n") // 代码块数据分割，nodeText已去除末尾换行，无需再pop
    let lineArr: number[] = []
    for (let i = 1; i <= arr.length; i++) {
      lineArr.push(i)
    }
    this.lineArray = lineArr
    if (this.codeBlockTheme.codeBlockParserSync) {
      this.parseCodeSync()
    } else {
      this.parseCodeAsync()
    }
  }

  /**
   * 代码格式化
   * 根据codeBlockUseTab选择Tab或空格缩进，失败时返回原始代码
   */
  private formatCode(info: string | undefined, code: string): string {
    try {
      if (this.codeFormatTS === null) {
        this.codeFormatTS = new CodeFormatTS(true)
      }
      if (this.codeBlockTheme.codeBlockUseTab) {
        return this.codeFormatTS.codeFormatWithTab(info, code)
      }
      return this.codeFormatTS.codeFormatWithWhiteSpace(info, code, Number(this.codeBlockTheme.codeBlockIndentWidth))
    } catch (e) {
      return code
    }
  }

  /**
   * 按行切分高亮块（逐字对齐仓颉侧 MarkdownParseCodeUtil.splitTokensByLines）：
   * 无语言代码高亮走 highlightNoLanguageInfo 返回单个整段token（含全部\n），
   * 桥接层仅对恰为"\n"的token分块，导致整段代码渲染为单个多行Text；
   * 仓颉侧则按\n逐行切分为每行一个独立Text。两端排版粒度不同会使部分行的
   * 子像素步进取整出现1px级漂移。本方法将含"\n"的节点按行切分、空行补空格
   * 占位、颜色继承，使双端渲染结构一致。
   */
  private splitBlocksByLines(blocks: Array<PrismBlock>): Array<PrismBlock> {
    if (blocks.length === 0) {
      // 与仓颉侧 res.size==0 补兜底 token 前的空列表行为对齐：保持空数组，
      // 让 rawText 兜底 Text(this.codeText) 正常显示，避免渲染出空白行块
      return blocks
    }
    const result: Array<PrismBlock> = new Array<PrismBlock>()
    let current: PrismBlock = new PrismBlock()
    let hasNode = false // 当前行是否已有节点（对齐仓颉 current.size == 0 判断）
    for (const block of blocks) {
      const nodes = getPrismNodes(block)
      for (const node of nodes) {
        if (!node.text.includes('\n')) {
          current.list.push(node)
          current.text += node.text
          hasNode = true
          continue
        }
        const segments = node.text.split('\n')
        for (let i = 0; i < segments.length; i++) {
          if (i > 0) {
            if (!hasNode) {
              // 空行补空格占位，保证该行Text有行高
              current.list.push(new PrismNode('', ' ', undefined, undefined))
              current.text += ' '
            }
            result.push(current)
            current = new PrismBlock()
            hasNode = false
          }
          const seg = segments[i]
          if (seg.length > 0) {
            const segNode = new PrismNode(node.types, seg, node.alias, node.color)
            current.list.push(segNode)
            current.text += seg
            hasNode = true
          }
        }
      }
    }
    if (!hasNode) {
      // 尾部残余空行（如token以\n结尾）补空格占位
      current.list.push(new PrismNode('', ' ', undefined, undefined))
      current.text += ' '
    }
    result.push(current)
    return result
  }

  /**
   * 异步解析代码高亮（codeBlockParserSync=false时使用）
   * 使用.then()回调，不阻塞UI线程
   */
  parseCodeAsync(): void {
    if (this.codeText.length === 0) {
      this.prismBlocks = []
      return
    }
    this.parseVersion++ // 版本号递增
    const currentVersion = this.parseVersion
    let info: string | undefined = undefined
    if (this.info !== undefined) {
      if (this.info.length > 0) {
        info = this.info
      }
    }
    if (this.timerId !== -1) {
      clearTimeout(this.timerId)
      this.timerId = -1
    }
    this.timerId = setTimeout(() => {
      this.timerId = -1
      if (!this.isAlive || currentVersion <= this.appliedVersion) {
        return
      }
      codeStringToColorString(this.codeText, info, this.codeBlockTheme.codeBlockIsDark).then((prismRes: PrismRes) => {
        if (!this.isAlive || currentVersion <= this.appliedVersion) {
          return
        }
        this.defaultFontColor = prismRes.getDefaultFontColor()
        this.prismBlocks = this.splitBlocksByLines(Array.from(prismRes.getListColor()))
        this.appliedVersion = currentVersion
      }).catch((e: Error) => {
        console.error('CodeFenced codeStringToColorString failed: ' + (e instanceof Error ? e.stack : String(e)))
        if (!this.isAlive || currentVersion <= this.appliedVersion) {
          return
        }
        this.prismBlocks = []
        this.appliedVersion = currentVersion
      })
    }, 0)
  }

  /**
   * 同步解析代码高亮（codeBlockParserSync=true时使用）
   * 使用await，在UI线程执行
   */
  async parseCodeSync(): Promise<void> {
    if (this.codeText.length === 0) {
      this.prismBlocks = []
      return
    }
    this.parseVersion++ // 版本号递增
    const currentVersion = this.parseVersion
    let info: string | undefined = undefined
    if (this.info !== undefined) {
      if (this.info.length > 0) {
        info = this.info
      }
    }
    try {
      let prismRes: PrismRes = await codeStringToColorString(this.codeText, info, this.codeBlockTheme.codeBlockIsDark)
      if (!this.isAlive || currentVersion <= this.appliedVersion) {
        return
      }
      this.defaultFontColor = prismRes.getDefaultFontColor()
      this.prismBlocks = this.splitBlocksByLines(Array.from(prismRes.getListColor()))
      this.appliedVersion = currentVersion
    } catch (e) {
      console.error('CodeFenced codeStringToColorString sync failed: ' + (e instanceof Error ? e.stack : String(e)))
      if (!this.isAlive || currentVersion <= this.appliedVersion) {
        return
      }
      this.prismBlocks = []
      this.appliedVersion = currentVersion
    }
  }
}
