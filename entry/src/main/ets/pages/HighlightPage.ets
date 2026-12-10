import { titleComponent } from '../component/BaseComponent'
import { getFileListStr } from '../utils/FileUtils'
import { router } from '@kit.ArkUI'
import { BaseMDData } from '../model/BaseMDData'
import { BaseTabComponent } from '../component/BaseTabComponent'
import { TypeEnum } from '../model/TypeEnum'
import {
  booleanListGeneralData,
  colorListGeneralData,
  fontStyleListGeneraData,
  fontWeightListGeneraData,
  marginListGeneralData,
  textLineHeightListGeneralData,
  textNumberListGeneralData,
  textSizeListGeneralData,
  textTypefaceListGeneralData,
  textWordSpaceListGeneralData,
  timeListGeneralData
} from '../model/GeneralData'
import { HighlightData } from '../model/HighlightData'

@Entry
@Component
struct HighlightPage {
  private scroller: Scroller = new Scroller() // 页面滚动控制器
  // ---------------- 通用
  @StorageProp('safeTop') // 顶部导航栏高度
  safeTop: number = 0
  // rawfile路径
  rawFilePath: string = "032_Highlight"
  @State // rawfile文件夹列表
  folderList: Array<string> = new Array<string>()
  // 是否全量加载Markdown文本列表
  isFullList: Array<boolean> = booleanListGeneralData
  @State // 是否全量加载Markdown文本
  isFull: boolean = true
  // 是否增量解析Markdown文本列表
  incrementalAnalysisList: Array<boolean> = booleanListGeneralData
  @State // 是否增量解析Markdown文本
  incrementalAnalysis: boolean = false
  // 增量加载每次间隔时间列表
  timeList: Array<number> = timeListGeneralData
  @State // 增量加载每次间隔时间
  time: number = 50
  // 增量每次增量文本数量列表
  textNumberList: Array<number> = textNumberListGeneralData
  @State // 增量每次增量文本数量
  textNumber: number = 10
  // 是否同步解析Markdown文本列表
  isMarkdownParserSyncList: Array<boolean> = booleanListGeneralData
  @State // 是否同步解析Markdown文本
  isMarkdownParserSync: boolean = false
  // 是否打开长按复制粘贴效果列表
  isOnCopyList: Array<boolean> = booleanListGeneralData
  @State // 是否打开长按复制粘贴效果
  isOnCopy: boolean = false
  // markdown全局上外边距列表
  blockMarginTopList: Array<number> = marginListGeneralData
  @State // markdown全局上外边距
  blockMarginTop: number = 0
  // markdown全局右外边距列表
  blockMarginRightList: Array<number> = marginListGeneralData
  @State // markdown全局右外边距
  blockMarginRight: number = 0
  // markdown全局下外边距列表
  blockMarginBottomList: Array<number> = marginListGeneralData
  @State // markdown全局下外边距
  blockMarginBottom: number = 0
  // markdown全局左外边距列表
  blockMarginLeftList: Array<number> = marginListGeneralData
  @State // markdown全局左外边距
  blockMarginLeft: number = 0
  // 模块间上下间距列表
  markdownBlockSpacingList: Array<number> = marginListGeneralData
  @State // 模块间上下间距
  markdownBlockSpacing: number = 8
  // 软换行是否换行列表
  isLineBreakList: Array<boolean> = booleanListGeneralData
  @State // 软换行是否换行
  isLineBreak: boolean = false
  // 背景颜色列表
  globalBackgroundColorList: Array<ResourceColor | undefined> = colorListGeneralData
  @State // 背景颜色
  globalBackgroundColor: ResourceColor | undefined = undefined
  // 是否允许markdown控件自身响应滑动列表
  openGestureSwipeList: Array<boolean> = booleanListGeneralData
  @State // 是否允许markdown控件自身响应滑动
  openGestureSwipe: boolean = false
  // 是否开启响应滑动测试列表
  openGestureSwipeTestList: Array<boolean> = booleanListGeneralData
  @State // 是否开启响应滑动测试
  openGestureSwipeTest: boolean = false
  // 是否启用解析节流列表
  enableParseThrottleList: Array<boolean> = booleanListGeneralData
  @State // 是否启用解析节流
  enableParseThrottle: boolean = false
  // 解析节流间隔列表
  parseThrottleMsList: Array<number> = timeListGeneralData
  @State // 解析节流间隔（ms）
  parseThrottleMs: number = 200
  @State // 配置数据内容
  highlightData: HighlightData = new HighlightData()
  // ---------------- 专有
  // 高亮文本颜色列表
  highlightTextFontColorList: Array<ResourceColor | undefined> = colorListGeneralData
  @State // 高亮文本颜色
  highlightTextFontColor: ResourceColor | undefined = undefined
  // 高亮文本尺寸列表
  highlightTextFontSizeList: Array<number | string | Resource | undefined> = textSizeListGeneralData
  @State // 高亮文本尺寸
  highlightTextFontSize: number | string | Resource | undefined = undefined
  // 高亮文本字体样式列表
  highlightTextFontStyleList: Array<FontStyle> = fontStyleListGeneraData
  @State // 高亮文本字体样式
  highlightTextFontStyle: FontStyle | undefined = undefined
  // 高亮文本字体粗细列表
  highlightTextFontWeightList: Array<FontWeight | undefined> = fontWeightListGeneraData
  @State // 高亮文本字体粗细
  highlightTextFontWeight: FontWeight | undefined = undefined
  // 高亮文本字体列表
  highlightTextFontFamilyList: Array<string> = textTypefaceListGeneralData
  @State // 高亮文本字体
  highlightTextFontFamily: string | undefined = undefined
  // 高亮文本行高列表
  highlightTextLineHeightList: Array<number | string | Resource | undefined> = textLineHeightListGeneralData
  @State // 高亮文本行高
  highlightTextLineHeight: number | string | Resource | undefined = undefined
  // 高亮文本字符间距列表
  highlightTextLetterSpacingList: Array<number> = textWordSpaceListGeneralData
  @State // 高亮文本字符间距
  highlightTextLetterSpacing: number | undefined = undefined
  // 高亮文本背景颜色列表
  highlightTextBackgroundColorList: Array<ResourceColor | undefined> = colorListGeneralData
  @State // 高亮文本背景颜色
  highlightTextBackgroundColor: ResourceColor | undefined = undefined
  // 高亮文本背景左上圆角列表
  highlightTextBackgroundRadiusTopLeftList: Array<Length> = textSizeListGeneralData
  @State // 高亮文本背景左上圆角
  highlightTextBackgroundRadiusTopLeft: Length = 0.0
  // 高亮文本背景右上圆角列表
  highlightTextBackgroundRadiusTopRightList: Array<Length> = textSizeListGeneralData
  @State // 高亮文本背景右上圆角
  highlightTextBackgroundRadiusTopRight: Length = 0.0
  // 高亮文本背景左下圆角列表
  highlightTextBackgroundRadiusBottomLeftList: Array<Length> = textSizeListGeneralData
  @State // 高亮文本背景左下圆角
  highlightTextBackgroundRadiusBottomLeft: Length = 0.0
  // 高亮文本背景右下圆角列表
  highlightTextBackgroundRadiusBottomRightList: Array<Length> = textSizeListGeneralData
  @State // 高亮文本背景右下圆角
  highlightTextBackgroundRadiusBottomRight: Length = 0.0
  @State isExpanded1: boolean = false // 控制展开/折叠状态
  @State isExpanded2: boolean = false // 控制展开/折叠状态

  aboutToAppear(): void {
    this.folderList = getFileListStr(`${this.rawFilePath}/`)
  }

  build() {
    Column() {
      titleComponent(
        "高亮配置页面",
        0xFF317AFF,
        true,
        this.safeTop
      )

      // md文档展示部分
      Column() {
        Scroll(this.scroller) {
          Grid() {
            ForEach(this.folderList, (item: string, index: number) => {
            GridItem() {
              Text(`${item}`)
                .fontSize(12)
                .fontColor('#FFFFFFFF')
                .backgroundColor('#FF2196F3')
                .height(25)
                .padding(5)
                .borderRadius(5)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Clip })
                .onClick(() => {
                  // ---------- 通用
                    this.highlightData._isFull = this.isFull
                    this.highlightData._incrementalAnalysis = this.incrementalAnalysis
                    this.highlightData._enableParseThrottle = this.enableParseThrottle
                    this.highlightData._parseThrottleMs = this.parseThrottleMs
                    this.highlightData._time = this.time
                    this.highlightData._textNumber = this.textNumber
                    this.highlightData._isMarkdownParserSync = this.isMarkdownParserSync
                    this.highlightData._isOnCopy = this.isOnCopy
                    this.highlightData._blockMarginTop = this.blockMarginTop
                    this.highlightData._blockMarginRight = this.blockMarginRight
                    this.highlightData._blockMarginBottom = this.blockMarginBottom
                    this.highlightData._blockMarginLeft = this.blockMarginLeft
                    this.highlightData._markdownBlockSpacing = this.markdownBlockSpacing
                    this.highlightData._isLineBreak = this.isLineBreak
                    this.highlightData._backgroundColor = this.globalBackgroundColor
                    this.highlightData._openGestureSwipe = this.openGestureSwipe
                    this.highlightData._openGestureSwipeTest = this.openGestureSwipeTest
                    this.highlightData._pagePath = `${this.rawFilePath}/${item}`

                    // ---------- 专有
                    this.highlightData._highlightTextFontColor = this.highlightTextFontColor
                    this.highlightData._highlightTextFontSize = this.highlightTextFontSize
                    this.highlightData._highlightTextFontStyle = this.highlightTextFontStyle
                    this.highlightData._highlightTextFontWeight = this.highlightTextFontWeight
                    this.highlightData._highlightTextFontFamily = this.highlightTextFontFamily
                    this.highlightData._highlightTextLineHeight = this.highlightTextLineHeight
                    this.highlightData._highlightTextLetterSpacing = this.highlightTextLetterSpacing
                    this.highlightData._highlightTextBackgroundColor = this.highlightTextBackgroundColor
                    this.highlightData._highlightTextBackgroundRadiusTopLeft = this.highlightTextBackgroundRadiusTopLeft
                    this.highlightData._highlightTextBackgroundRadiusTopRight = this.highlightTextBackgroundRadiusTopRight
                    this.highlightData._highlightTextBackgroundRadiusBottomLeft =
                      this.highlightTextBackgroundRadiusBottomLeft
                    this.highlightData._highlightTextBackgroundRadiusBottomRight =
                      this.highlightTextBackgroundRadiusBottomRight
                    // ---------- 跳转到详情
                    router.pushUrl({ url: "pages/HighlightDetailsPage", params: this.highlightData })
                })
            }
            })
          }
          .columnsGap(5)
          .rowsGap(5)
          .maxCount(5)
          .minCount(1)
          .cellLength(30)
          .layoutDirection(GridDirection.Row)
          .padding(5)
        }
        .constraintSize({ maxHeight: 200 })
        .width('100%')
        .backgroundColor(0xFFEAEAEA)
      }

      Scroll(this.scroller) {
        Column() {
          Column() {
            Row() {
              Text("通用样式配置")
                .fontSize(16)
                .fontColor('#FFF5F5F5')
                .fontWeight(FontWeight.Bold)
                .layoutWeight(1)
              Text(this.isExpanded1 ? "▲" : "▼")
                .fontSize(16)
                .fontColor('#FFF5F5F5')
                .padding({ right: 20 })
                .onClick(() => {
                  this.isExpanded1 = !this.isExpanded1
                })
            }
            .width('100%')
            .padding(5)
            .margin(5)
            .onClick(() => {
              this.isExpanded1 = !this.isExpanded1
            })

            if (this.isExpanded1) {
              Column() {
                BaseTabComponent({
                  titleStr: "是否全量加载Markdown文本 - ",
                  typeEnum: TypeEnum.IS_BOOLEAN,
                  allListData: this.isFullList,
                  allData: this.isFull
                })
                BaseTabComponent({
                  titleStr: "是否增量解析Markdown文本 - ",
                  typeEnum: TypeEnum.IS_BOOLEAN,
                  allListData: this.incrementalAnalysisList,
                  allData: this.incrementalAnalysis
                })
                BaseTabComponent({
                  titleStr: "是否启用解析节流 - ",
                  typeEnum: TypeEnum.IS_BOOLEAN,
                  allListData: this.enableParseThrottleList,
                  allData: this.enableParseThrottle
                })
                BaseTabComponent({
                  titleStr: "解析节流间隔(ms) - ",
                  typeEnum: TypeEnum.IS_NUMBER,
                  allListData: this.parseThrottleMsList,
                  allData: this.parseThrottleMs
                })
                BaseTabComponent({
                  titleStr: "增量加载每次间隔时间 - ",
                  typeEnum: TypeEnum.IS_NUMBER,
                  allListData: this.timeList,
                  allData: this.time
                })
                BaseTabComponent({
                  titleStr: "增量每次增量文本数量 - ",
                  typeEnum: TypeEnum.IS_NUMBER,
                  allListData: this.textNumberList,
                  allData: this.textNumber
                })
                BaseTabComponent({
                  titleStr: "是否同步解析Markdown文本 - ",
                  typeEnum: TypeEnum.IS_BOOLEAN,
                  allListData: this.isMarkdownParserSyncList,
                  allData: this.isMarkdownParserSync
                })
                BaseTabComponent({
                  titleStr: "是否打开长按复制粘贴效果 - ",
                  typeEnum: TypeEnum.IS_BOOLEAN,
                  allListData: this.isOnCopyList,
                  allData: this.isOnCopy
                })
                BaseTabComponent({
                  titleStr: "markdown全局上外边距 - ",
                  typeEnum: TypeEnum.IS_NUMBER,
                  allListData: this.blockMarginTopList,
                  allData: this.blockMarginTop
                })
                BaseTabComponent({
                  titleStr: "markdown全局右外边距 - ",
                  typeEnum: TypeEnum.IS_NUMBER,
                  allListData: this.blockMarginRightList,
                  allData: this.blockMarginRight
                })
                BaseTabComponent({
                  titleStr: "markdown全局下外边距 - ",
                  typeEnum: TypeEnum.IS_NUMBER,
                  allListData: this.blockMarginBottomList,
                  allData: this.blockMarginBottom
                })
                BaseTabComponent({
                  titleStr: "markdown全局左外边距 - ",
                  typeEnum: TypeEnum.IS_NUMBER,
                  allListData: this.blockMarginLeftList,
                  allData: this.blockMarginLeft
                })
                BaseTabComponent({
                  titleStr: "模块间上下间距 - ",
                  typeEnum: TypeEnum.IS_NUMBER,
                  allListData: this.markdownBlockSpacingList,
                  allData: this.markdownBlockSpacing
                })
                BaseTabComponent({
                  titleStr: "软换行是否换行 - ",
                  typeEnum: TypeEnum.IS_BOOLEAN,
                  allListData: this.isLineBreakList,
                  allData: this.isLineBreak
                })
                BaseTabComponent({
                  titleStr: "背景颜色 - ",
                  typeEnum: TypeEnum.IS_COLOR,
                  allListData: this.globalBackgroundColorList,
                  allData: this.globalBackgroundColor
                })
                BaseTabComponent({
                  titleStr: "是否开启响应滑动测试 - ",
                  typeEnum: TypeEnum.IS_BOOLEAN,
                  allListData: this.openGestureSwipeTestList,
                  allData: this.openGestureSwipeTest
                })
                BaseTabComponent({
                  titleStr: "是否允许markdown控件自身响应滑动 - ",
                  typeEnum: TypeEnum.IS_BOOLEAN,
                  allListData: this.openGestureSwipeList,
                  allData: this.openGestureSwipe
                })
              }
              .width('100%')
              .padding({ bottom: 5, left: 5, right: 5 })
              .margin({ bottom: 5, left: 5, right: 5 })
            }
          }
          .width('100%')
          .margin(5)
          .borderRadius(5)
          .backgroundColor(0xFF317AFF)

          Column() {
            Row() {
              Text("专有样式配置")
                .fontSize(16)
                .fontColor('#FFF5F5F5')
                .fontWeight(FontWeight.Bold)
                .layoutWeight(1)
              Text(this.isExpanded2 ? "▲" : "▼")
                .fontSize(16)
                .fontColor('#FFF5F5F5')
                .padding({ right: 20 })
                .onClick(() => {
                  this.isExpanded2 = !this.isExpanded2
                })
            }
            .width('100%')
            .padding(5)
            .margin(5)
            .onClick(() => {
              this.isExpanded2 = !this.isExpanded2
            })

            if (this.isExpanded2) {
              Column() {
                BaseTabComponent({
                  titleStr: "高亮文本颜色 - ",
                  typeEnum: TypeEnum.IS_COLOR,
                  allListData: this.highlightTextFontColorList,
                  allData: this.highlightTextFontColor
                })
                BaseTabComponent({
                  titleStr: "高亮文本尺寸 - ",
                  typeEnum: TypeEnum.IS_NUMBER,
                  allListData: this.highlightTextFontSizeList,
                  allData: this.highlightTextFontSize
                })
                BaseTabComponent({
                  titleStr: "高亮文本字体样式 - ",
                  typeEnum: TypeEnum.IS_FONT_STYLE,
                  allListData: this.highlightTextFontStyleList,
                  allData: this.highlightTextFontStyle
                })
                BaseTabComponent({
                  titleStr: "高亮文本字体粗细 - ",
                  typeEnum: TypeEnum.IS_FONT_WEIGHT,
                  allListData: this.highlightTextFontWeightList,
                  allData: this.highlightTextFontWeight
                })
                BaseTabComponent({
                  titleStr: "高亮文本字体 - ",
                  typeEnum: TypeEnum.IS_STRING,
                  allListData: this.highlightTextFontFamilyList,
                  allData: this.highlightTextFontFamily
                })
                BaseTabComponent({
                  titleStr: "高亮文本行高 - ",
                  typeEnum: TypeEnum.IS_NUMBER,
                  allListData: this.highlightTextLineHeightList,
                  allData: this.highlightTextLineHeight
                })
                BaseTabComponent({
                  titleStr: "高亮文本字符间距 - ",
                  typeEnum: TypeEnum.IS_NUMBER,
                  allListData: this.highlightTextLetterSpacingList,
                  allData: this.highlightTextLetterSpacing
                })
                BaseTabComponent({
                  titleStr: "高亮文本背景左上圆角 - ",
                  typeEnum: TypeEnum.IS_NUMBER,
                  allListData: this.highlightTextBackgroundRadiusTopLeftList,
                  allData: this.highlightTextBackgroundRadiusTopLeft
                })
                BaseTabComponent({
                  titleStr: "高亮文本背景右上圆角 - ",
                  typeEnum: TypeEnum.IS_NUMBER,
                  allListData: this.highlightTextBackgroundRadiusTopRightList,
                  allData: this.highlightTextBackgroundRadiusTopRight
                })
                BaseTabComponent({
                  titleStr: "高亮文本背景左下圆角 - ",
                  typeEnum: TypeEnum.IS_NUMBER,
                  allListData: this.highlightTextBackgroundRadiusBottomLeftList,
                  allData: this.highlightTextBackgroundRadiusBottomLeft
                })
                BaseTabComponent({
                  titleStr: "高亮文本背景右下圆角 - ",
                  typeEnum: TypeEnum.IS_NUMBER,
                  allListData: this.highlightTextBackgroundRadiusBottomRightList,
                  allData: this.highlightTextBackgroundRadiusBottomRight
                })
              }
              .width('100%')
              .padding({ bottom: 5, left: 5, right: 5 })
              .margin({ bottom: 5, left: 5, right: 5 })
            }
          }
          .width('100%')
          .margin(5)
          .borderRadius(5)
          .backgroundColor(0xFF317AFF)
        }
        .padding({ top: 10, bottom: 10 })
      }
      .layoutWeight(1)
      .align(Alignment.TopStart)
    }
    .backgroundColor('#FFEAEAEA')
    .height("100%")
  }
}