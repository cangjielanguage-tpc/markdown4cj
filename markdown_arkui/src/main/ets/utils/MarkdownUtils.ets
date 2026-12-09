import {
  SECONDS_PER_HOUR,
  SECONDS_PER_MINUTE,
  NUM_FF000000,
  NUM_FFFFFFFF,
  NUM_00000000,
  NUM_FFC0C0C0,
  NUM_FF808080,
  NUM_FF800000,
  NUM_FFFF0000,
  NUM_FF800080,
  NUM_FFFF00FF,
  NUM_FF008000,
  NUM_FF00FF00,
  NUM_FF808000,
  NUM_FFFFFF00,
  NUM_FF000080,
  NUM_FF0000FF,
  NUM_FF008080,
  NUM_FF00FFFF,
  NUM_FFF0F8FF,
  NUM_FFFAEBD7,
  NUM_FF7FFFD4,
  NUM_FFF0FFFF,
  NUM_FFF5F5DC,
  NUM_FFFFE4C4,
  NUM_FF8A2BE2,
  NUM_FFA52A2A,
  NUM_FFDEB887,
  NUM_FF5F9EA0,
  NUM_FF7FFF00,
  NUM_FFD2691E,
  NUM_FFFF7F50,
  NUM_FF6495ED,
  NUM_FFFFF8DC,
  NUM_FFDC143C,
  NUM_FF00008B,
  NUM_FF008B8B,
  NUM_FFB8860B,
  NUM_FFA9A9A9,
  NUM_FF006400,
  NUM_FFBDB76B,
  NUM_FF8B008B,
  NUM_FF556B2F,
  NUM_FFFF8C00,
  NUM_FF9932CC,
  NUM_FF8B0000,
  NUM_FFE9967A,
  NUM_FF8FBC8F,
  NUM_FF483D8B,
  NUM_FF2F4F4F,
  NUM_FF00CED1,
  NUM_FF9400D3,
  NUM_FFFF1493,
  NUM_FF00BFFF,
  NUM_FF696969,
  NUM_FF1E90FF,
  NUM_FFB22222,
  NUM_FFFFFAF0,
  NUM_FF228B22,
  NUM_FFDCDCDC,
  NUM_FFF8F8FF,
  NUM_FFFFD700,
  NUM_FFDAA520,
  NUM_FFADFF2F,
  NUM_FFF0FFF0,
  NUM_FFFF69B4,
  NUM_FFCD5C5C,
  NUM_FF4B0082,
  NUM_FFFFFFF0,
  NUM_FFF0E68C,
  NUM_FFE6E6FA,
  NUM_FFFFF0F5,
  NUM_FF7CFC00,
  NUM_FFFFFACD,
  NUM_FFADD8E6,
  NUM_FFF08080,
  NUM_FFE0FFFF,
  NUM_FFFAFAD2,
  NUM_FFD3D3D3,
  NUM_FF90EE90,
  NUM_FFFFB6C1,
  NUM_FFFFA07A,
  NUM_FF20B2AA,
  NUM_FF87CEFA,
  NUM_FF778899,
  NUM_FFB0C4DE,
  NUM_FFFFFFE0,
  NUM_FF32CD32,
  NUM_FFFAF0E6,
  NUM_FF66CDAA,
  NUM_FF0000CD,
  NUM_FFBA55D3,
  NUM_FF9370DB,
  NUM_FF3CB371,
  NUM_FF7B68EE,
  NUM_FF00FA9A,
  NUM_FF48D1CC,
  NUM_FFC71585,
  NUM_FF191970,
  NUM_FFF5FFFA,
  NUM_FFFFE4E1,
  NUM_FFFFE4B5,
  NUM_FFFFDEAD,
  NUM_FFFDF5E6,
  NUM_FF6B8E23,
  NUM_FFFFA500,
  NUM_FFFF4500,
  NUM_FFDA70D6,
  NUM_FFEEE8AA,
  NUM_FF98FB98,
  NUM_FFAFEEEE,
  NUM_FFDB7093,
  NUM_FFFFEFD5,
  NUM_FFFFDAB9,
  NUM_FFCD853F,
  NUM_FFFFC0CB,
  NUM_FFDDA0DD,
  NUM_FFB0E0E6,
  NUM_FFBC8F8F,
  NUM_FF4169E1,
  NUM_FF8B4513,
  NUM_FFFA8072,
  NUM_FFF4A460,
  NUM_FF2E8B57,
  NUM_FFFFF5EE,
  NUM_FFA0522D,
  NUM_FF87CEEB,
  NUM_FF6A5ACD,
  NUM_FF708090,
  NUM_FFFFFAFA,
  NUM_FF00FF7F,
  NUM_FF4682B4,
  NUM_FFD2B48C,
  NUM_FFD8BFD8,
  NUM_FFFF6347,
  NUM_FF40E0D0,
  NUM_FFEE82EE,
  NUM_FFF5DEB3,
  NUM_FFF5F5F5,
  NUM_FF9ACD32
} from "../base/Constants"
import { BulletListTheme } from "../theme/BulletListTheme"
import resourceManager from '@ohos.resourceManager'
import { PrismBlock, PrismNode } from "@cangjie-tpc/prism_hybrid"
import { NodeView } from "../model/NodeView"

// ResourceManager的rawfile并发读不安全（真机实锤：6个并发读同一rawfile，部分抛9001005 GetRawFileContent failed）
// 全库统一串行队列：所有getRawFileContent经此排队，前一个完成（无论成败）再发起下一个
let rawFileReadQueue: Promise<boolean> = Promise.resolve(true)

export function queuedGetRawFileContent(rm: resourceManager.ResourceManager, path: string): Promise<ArrayBuffer> {
  const task: Promise<ArrayBuffer> = rawFileReadQueue.then((): Promise<ArrayBuffer> => {
    return rm.getRawFileContent(path)
  })
  rawFileReadQueue = task.then((): boolean => true, (): boolean => true)
  return task
}

/**
 * 判断软换行是否换行
 *
 * @param isLineBreak 软换行是否需要换行
 * @return 返回需要换行或者空格的内容
 */
export function spanSoftLineBreak(isLineBreak: boolean): string {
  if (isLineBreak) {
    return "\n"
  } else {
    return " "
  }
}

/**
 * 表格格子对齐方式
 *
 * @param alignment TableAlignment
 * @return 对齐方式
 */
export function renderTableCellColumnAlign(alignment ?: string): HorizontalAlign {
  switch (alignment) {
    case "LEFT":
      return HorizontalAlign.Start
    case "CENTER":
      return HorizontalAlign.Center
    case "RIGHT":
      return HorizontalAlign.End
    default:
      return HorizontalAlign.Start
  }
}

/**
 * 将秒转换成时分秒并以HH:MM:SS 格式输出
 *
 * @param totalSeconds 秒数
 * @return 返回时分秒文本
 */
export function formatDurationToTime(totalSeconds: number): string {
  const t = Math.floor(totalSeconds)
  const hours = Math.floor(t / SECONDS_PER_HOUR)
  const minutes = Math.floor((t % SECONDS_PER_HOUR) / SECONDS_PER_MINUTE)
  const seconds = t % SECONDS_PER_MINUTE
  const strHours = String(hours).padStart(2, '0')
  const strMinutes = String(minutes).padStart(2, '0')
  const strSeconds = String(seconds).padStart(2, '0')
  return `${strHours}:${strMinutes}:${strSeconds}`
}

/**
 * 有序/无序前缀文本内容
 *
 * @param index 序号
 * @param listDepth 列表深度
 * @param isOrderList 是否是有序列表
 * @param bulletListTheme 无序列表样式
 * @return 前缀文本内容
 */
export function listPrefixStr(index: number, listDepth: number, isOrderList: boolean,
  bulletListTheme: BulletListTheme): string {
  if (isOrderList) {
    // 有序列表
    return `${index}.`
  }
  if (bulletListTheme.bulletListBulletIsCircle) {
    return `${solidCircleToUnicode()}`
  }
  if (listDepth === 0) {
    return `${solidCircleToUnicode()}`
  }
  if (listDepth === 1) {
    return `${hollowCircleToUnicode()}`
  }
  return `${solidSquareToUnicode()}`
}

/**
 * 实心圆形
 *
 * @return 实心圆形UniCode码
 */
export function solidCircleToUnicode(): string {
  // ●
  let solidDots: string = '\u{25CF}'
  return solidDots
}

/**
 * 空心圆形
 *
 * @return 空心圆形UniCode码
 */
export function hollowCircleToUnicode(): string {
  // ○
  let hollowCircle: string = '\u{25CB}'
  return hollowCircle
}

/**
 * 实心正方形
 *
 * @return 实心正方形UniCode码
 */
export function solidSquareToUnicode(): string {
  // ■
  let solidSquare: string = '\u{25A0}'
  return solidSquare
}

/**
 * 处理图片URL，若为相对路径（./开头）则转换为rawfile资源
 *
 * @param url 图片URL，可选
 * @return ResourceStr资源或undefined
 */
export function imageUrlHandle(url?: string): ResourceStr | undefined {
  if (url?.startsWith("./") || url?.startsWith("../")) {
    // 对齐仓颉：./与../前缀均走rawfile通道；resolveRawfilePath剥空段与"."段，
    // 含".."段（含../前缀本身）直接拒绝（返回undefined走占位图分支）
    const path = resolveRawfilePath(url)
    if (path !== "") {
      return $rawfile(path)
    }
    return undefined
  } else {
    return url
  }
}

/**
 * 规范化rawfile相对路径：剥离空段与"."段；含".."段视为越界路径，直接拒绝。
 * 对齐仓颉 MarkdownParseImageUtil.resolveRawfilePath
 *
 * @param path "./"之后的相对路径
 * @return 规范化后的路径，非法路径返回空串
 */
export function resolveRawfilePath(path: string): string {
  const segments: string[] = []
  for (const p of path.split("/")) {
    if (p === "" || p === ".") {
      continue
    }
    if (p === "..") {
      return ""
    }
    segments.push(p)
  }
  return segments.join("/")
}

/**
 * 处理图片的宽高
 *
 * 优先级：图片设置宽高（宽高都设/只设宽/只设高÷原图比例）> 基于父布局百分比（设置后自身宽度缩放百分比跳过）> 基于自身宽度缩放百分比（基准先钳到最大宽再乘）> 最大宽高限制（宽度不超过控件宽100%）> 图片自身宽高
 *
 * @param componentImageWidth 控件宽度（vp，函数内部会转成px）
 * @param imageResWidth 图片真实宽度（px）
 * @param imageResHeight 图片真实高度（px）
 * @param imageWidthPx 图片设置宽度（px）
 * @param imageHeightPx 图片设置高度（px）
 * @param imageMaxWidth 图片最大宽度（vp，函数内部会转成px）
 * @param imageMaxHeight 图片最大高度（vp，函数内部会转成px）
 * @param imageFixedRatioWidth 图片基于父布局宽度缩放百分比
 * @param imageMaximumWidth 图片基于自身宽度缩放百分比
 * @return 图片的宽高单位是PX
 */
export function imageWidthAndHeight(
  componentImageWidth: number,
  imageResWidth: number,
  imageResHeight: number,
  imageWidthPx: number | undefined,
  imageHeightPx: number | undefined,
  imageMaxWidth: number | undefined,
  imageMaxHeight: number | undefined,
  imageFixedRatioWidth: number | undefined,
  imageMaximumWidth: number
): Array<number> {
  let width: number = 0
  let height: number = 0
  const componentImageWidthPx = vp2px(componentImageWidth)
  const componentImageWidthNew = (imageMaxWidth !== undefined)
    ? Math.min(vp2px(imageMaxWidth), componentImageWidthPx)
    : componentImageWidthPx
  const imageMaxHeightPx = (imageMaxHeight !== undefined) ? vp2px(imageMaxHeight) : undefined
  if (!(imageResWidth > 0) || !(imageResHeight > 0)) {
    return [0, 0]
  }
  const aspectRatio: number = imageResHeight / imageResWidth

  // 根据传入的 imageWidthPx/imageHeightPx 组合确定 baseWidth 和 aspectRatioNew
  // 4 个分支仅在这两个变量上有差异，其余计算逻辑完全相同（消除原 4x 重复）
  let baseWidth: number = 0
  let aspectRatioNew: number = 0
  let scaleByMaximumWidth: boolean = true
  if (imageWidthPx !== undefined && imageHeightPx !== undefined) {
    baseWidth = imageWidthPx
    aspectRatioNew = imageWidthPx > 0 ? imageHeightPx / imageWidthPx : aspectRatio
  } else if (imageWidthPx !== undefined) {
    baseWidth = imageWidthPx
    aspectRatioNew = aspectRatio
  } else if (imageHeightPx !== undefined) {
    baseWidth = imageHeightPx / aspectRatio
    aspectRatioNew = aspectRatio
  } else {
    // 未设置图片宽高：基于父布局百分比（控件宽×比例）次之，再没有用图片自身宽
    baseWidth = (imageFixedRatioWidth !== undefined)
      ? componentImageWidthPx * imageFixedRatioWidth
      : imageResWidth
    aspectRatioNew = aspectRatio
    // 已按父布局比例定宽时，自身宽度缩放百分比跳过
    scaleByMaximumWidth = imageFixedRatioWidth === undefined
  }

  // 基于自身宽度缩放百分比（先钳到最大宽再乘）→ 最大宽（含不超过控件宽100%）→ 最大高；已按父布局比例定宽时不再缩放
  const baseWidthClamped: number = Math.min(baseWidth, componentImageWidthNew)
  let widthNew = scaleByMaximumWidth ? baseWidthClamped * imageMaximumWidth : baseWidth
  widthNew = Math.min(widthNew, componentImageWidthNew)
  const heightNew: number = widthNew * aspectRatioNew
  if (imageMaxHeightPx !== undefined) {
    if (heightNew < imageMaxHeightPx) {
      width = widthNew
      height = heightNew
    } else if (heightNew > 0) {
      const aspectRatioHeightNew = imageMaxHeightPx / heightNew
      width = widthNew * aspectRatioHeightNew
      height = imageMaxHeightPx
    } else {
      width = 0
      height = 0
    }
  } else {
    width = widthNew
    height = heightNew
  }
  return [width, height]
}

/**
 * 图片constraintSize的maxHeight取值
 * 对齐仓颉imageMaxHeightLength（markdown_utils.cj:1675）：未设置或≤0时等效不约束（undefined），
 * 避免0作为有效约束把图片钳制为不可见
 *
 * @param maxHeight 图片最大高度（vp）
 * @return Length 有效的最大高度，否则undefined（不约束）
 */
export function imageMaxHeightConstraint(maxHeight: number | undefined): Length | undefined {
  if (maxHeight !== undefined && maxHeight > 0) {
    return maxHeight
  }
  return undefined
}

/**
 * 图片constraintSize的maxWidth取值
 * 对齐仓颉imageSpanConstraintMaxWidth（markdown_utils.cj:1639-1651）：仅>0时有效，
 * 未设置或≤0时回退'100%'，避免0作为有效约束把图片钳制为不可见
 *
 * @param maxWidth 图片最大宽度（vp）
 * @return Length 有效的最大宽度，否则'100%'
 */
export function imageMaxWidthConstraint(maxWidth: number | undefined): Length {
  if (maxWidth !== undefined && maxWidth > 0) {
    return maxWidth
  }
  return '100%'
}

/**
 * 将字符串解析为数值（vp）（用于HTML图片width/height属性）
 *
 * @param str 字符串形式的数值（如 "100"、"100px"）；"100"按vp，"100px"按px并换算成vp
 * @return 数值（vp），解析失败返回undefined
 */
export function strToLengthNumber(str: string | undefined): number | undefined {
  if (str === undefined) {
    return undefined
  }
  if (str.length === 0) {
    return undefined
  }
  const trimmed = str.trim()
  if (trimmed.length === 0) {
    return undefined
  }
  if (trimmed.toLowerCase().endsWith('px')) {
    // 对齐仓颉 strToLength：前缀整串严格解析（"10apx"丢弃）
    const num = strictParseFloat(trimmed.substring(0, trimmed.length - 2))
    if (num !== undefined) {
      return px2vp(num)
    }
    return undefined
  }
  if (trimmed.toLowerCase().endsWith('vp')) {
    // 对齐仓颉 strToLength 的 vp 分支："100vp"按vp
    return strictParseFloat(trimmed.substring(0, trimmed.length - 2))
  }
  if (trimmed.endsWith('%')) {
    // 对齐仓颉 strToLength：% 百分比不支持，返回undefined（此前parseFloat把"50%"错当50vp生效）
    return undefined
  }
  return strictParseFloat(trimmed)
}

/**
 * 将Length类型转换为数值（vp）
 * number直接返回，string通过strToLengthNumber解析，Resource无法同步转换返回undefined
 *
 * @param length Length值
 * @return 数值（vp），无法转换返回undefined
 */
export function lengthToVpNumber(length: Length): number | undefined {
  if (typeof length === 'number') {
    return length
  }
  if (typeof length === 'string') {
    return strToLengthNumber(length)
  }
  return undefined
}

/**
 * HTML标签font-size属性字符串转换数值
 *
 * @param sizeString font-size属性值（如 "26px"、"x-small"、"10"）
 * @return 对应的数值（无法识别返回undefined）
 */
export function sizeStringToSize(sizeString: string): number | undefined {
  const sizeStr = sizeString.toLowerCase().trim()
  let size: number | undefined
  switch (sizeStr) {
    case 'xx-small':
      size = 9
      break
    case 'x-small':
      size = 10
      break
    case 'small':
      size = 13
      break
    case 'medium':
      size = 16
      break
    case 'large':
      size = 18
      break
    case 'x-large':
      size = 24
      break
    case 'xx-large':
      size = 32
      break
    case 'xxx-large':
      size = 36
      break
    default:
      // 对齐仓颉 sizeStringToSize：Float64.parse 整串严格解析（"26apx"/"26abc"丢弃，parseFloat会宽容截断）
      if (sizeStr.length > 2 && sizeStr.substring(sizeStr.length - 2) === 'px') {
        const num = strictParseFloat(sizeStr.substring(0, sizeStr.length - 2))
        if (num !== undefined) {
          size = num
        }
      } else {
        const num = strictParseFloat(sizeStr)
        if (num !== undefined) {
          size = num
        }
      }
      break
  }
  return size
}

/**
 * HTML标签font-weight属性转换FontWeight枚举
 *
 * @param weightString font-weight属性值（如 "bold"、"normal"、"400"）
 * @return 对应的FontWeight（未匹配返回undefined）
 */
export function fontWeightToValue(weightString: string): FontWeight | undefined {
  const weightStr = weightString.toLowerCase().trim()
  switch (weightStr) {
    case 'normal':
      return FontWeight.Normal
    case 'bold':
      return FontWeight.Bold
    case 'lighter':
      return FontWeight.Lighter
    case 'bolder':
      return FontWeight.Bolder
    case '100':
      return 100
    case '200':
      return 200
    case '300':
      return 300
    case '400':
      return 400
    case '500':
      return 500
    case '600':
      return 600
    case '700':
      return 700
    case '800':
      return 800
    case '900':
      return 900
    default:
      return undefined
  }
}

/**
 * 通过颜色名查找ARGB数值
 *
 * @param colorStr 小写颜色名（如 "red"、"blue"）
 * @return ARGB数值，未匹配返回undefined
 */
function colorNameToArgb(colorStr: string): number | undefined {
  switch (colorStr) {
    // CSS基础色
    case 'black':
      return NUM_FF000000
    case 'silver':
      return NUM_FFC0C0C0
    case 'gray':
      return NUM_FF808080
    case 'grey':
      return NUM_FF808080
    case 'white':
      return NUM_FFFFFFFF
    case 'maroon':
      return NUM_FF800000
    case 'red':
      return NUM_FFFF0000
    case 'purple':
      return NUM_FF800080
    case 'fuchsia':
      return NUM_FFFF00FF
    case 'green':
      return NUM_FF008000
    case 'lime':
      return NUM_FF00FF00
    case 'olive':
      return NUM_FF808000
    case 'yellow':
      return NUM_FFFFFF00
    case 'navy':
      return NUM_FF000080
    case 'blue':
      return NUM_FF0000FF
    case 'teal':
      return NUM_FF008080
    case 'aqua':
      return NUM_FF00FFFF
    case 'cyan':
      return NUM_FF00FFFF
    // 扩展色
    case 'aliceblue':
      return NUM_FFF0F8FF
    case 'antiquewhite':
      return NUM_FFFAEBD7
    case 'aquamarine':
      return NUM_FF7FFFD4
    case 'azure':
      return NUM_FFF0FFFF
    case 'beige':
      return NUM_FFF5F5DC
    case 'bisque':
      return NUM_FFFFE4C4
    case 'blueviolet':
      return NUM_FF8A2BE2
    case 'brown':
      return NUM_FFA52A2A
    case 'burlywood':
      return NUM_FFDEB887
    case 'cadetblue':
      return NUM_FF5F9EA0
    case 'chartreuse':
      return NUM_FF7FFF00
    case 'chocolate':
      return NUM_FFD2691E
    case 'coral':
      return NUM_FFFF7F50
    case 'cornflowerblue':
      return NUM_FF6495ED
    case 'cornsilk':
      return NUM_FFFFF8DC
    case 'crimson':
      return NUM_FFDC143C
    case 'darkblue':
      return NUM_FF00008B
    case 'darkcyan':
      return NUM_FF008B8B
    case 'darkgoldenrod':
      return NUM_FFB8860B
    case 'darkgray':
      return NUM_FFA9A9A9
    case 'darkgreen':
      return NUM_FF006400
    case 'darkkhaki':
      return NUM_FFBDB76B
    case 'darkmagenta':
      return NUM_FF8B008B
    case 'darkolivegreen':
      return NUM_FF556B2F
    case 'darkorange':
      return NUM_FFFF8C00
    case 'darkorchid':
      return NUM_FF9932CC
    case 'darkred':
      return NUM_FF8B0000
    case 'darksalmon':
      return NUM_FFE9967A
    case 'darkseagreen':
      return NUM_FF8FBC8F
    case 'darkslateblue':
      return NUM_FF483D8B
    case 'darkslategray':
      return NUM_FF2F4F4F
    case 'darkturquoise':
      return NUM_FF00CED1
    case 'darkviolet':
      return NUM_FF9400D3
    case 'deeppink':
      return NUM_FFFF1493
    case 'deepskyblue':
      return NUM_FF00BFFF
    case 'dimgray':
      return NUM_FF696969
    case 'dodgerblue':
      return NUM_FF1E90FF
    case 'firebrick':
      return NUM_FFB22222
    case 'floralwhite':
      return NUM_FFFFFAF0
    case 'forestgreen':
      return NUM_FF228B22
    case 'gainsboro':
      return NUM_FFDCDCDC
    case 'ghostwhite':
      return NUM_FFF8F8FF
    case 'gold':
      return NUM_FFFFD700
    case 'goldenrod':
      return NUM_FFDAA520
    case 'greenyellow':
      return NUM_FFADFF2F
    case 'honeydew':
      return NUM_FFF0FFF0
    case 'hotpink':
      return NUM_FFFF69B4
    case 'indianred':
      return NUM_FFCD5C5C
    case 'indigo':
      return NUM_FF4B0082
    case 'ivory':
      return NUM_FFFFFFF0
    case 'khaki':
      return NUM_FFF0E68C
    case 'lavender':
      return NUM_FFE6E6FA
    case 'lavenderblush':
      return NUM_FFFFF0F5
    case 'lawngreen':
      return NUM_FF7CFC00
    case 'lemonchiffon':
      return NUM_FFFFFACD
    case 'lightblue':
      return NUM_FFADD8E6
    case 'lightcoral':
      return NUM_FFF08080
    case 'lightcyan':
      return NUM_FFE0FFFF
    case 'lightgoldenrodyellow':
      return NUM_FFFAFAD2
    case 'lightgray':
      return NUM_FFD3D3D3
    case 'lightgreen':
      return NUM_FF90EE90
    case 'lightpink':
      return NUM_FFFFB6C1
    case 'lightsalmon':
      return NUM_FFFFA07A
    case 'lightseagreen':
      return NUM_FF20B2AA
    case 'lightskyblue':
      return NUM_FF87CEFA
    case 'lightslategray':
      return NUM_FF778899
    case 'lightsteelblue':
      return NUM_FFB0C4DE
    case 'lightyellow':
      return NUM_FFFFFFE0
    case 'limegreen':
      return NUM_FF32CD32
    case 'linen':
      return NUM_FFFAF0E6
    case 'magenta':
      return NUM_FFFF00FF
    case 'mediumaquamarine':
      return NUM_FF66CDAA
    case 'mediumblue':
      return NUM_FF0000CD
    case 'mediumorchid':
      return NUM_FFBA55D3
    case 'mediumpurple':
      return NUM_FF9370DB
    case 'mediumseagreen':
      return NUM_FF3CB371
    case 'mediumslateblue':
      return NUM_FF7B68EE
    case 'mediumspringgreen':
      return NUM_FF00FA9A
    case 'mediumturquoise':
      return NUM_FF48D1CC
    case 'mediumvioletred':
      return NUM_FFC71585
    case 'midnightblue':
      return NUM_FF191970
    case 'mintcream':
      return NUM_FFF5FFFA
    case 'mistyrose':
      return NUM_FFFFE4E1
    case 'moccasin':
      return NUM_FFFFE4B5
    case 'navajowhite':
      return NUM_FFFFDEAD
    case 'oldlace':
      return NUM_FFFDF5E6
    case 'olivedrab':
      return NUM_FF6B8E23
    case 'orange':
      return NUM_FFFFA500
    case 'orangered':
      return NUM_FFFF4500
    case 'orchid':
      return NUM_FFDA70D6
    case 'palegoldenrod':
      return NUM_FFEEE8AA
    case 'palegreen':
      return NUM_FF98FB98
    case 'paleturquoise':
      return NUM_FFAFEEEE
    case 'palevioletred':
      return NUM_FFDB7093
    case 'papayawhip':
      return NUM_FFFFEFD5
    case 'peachpuff':
      return NUM_FFFFDAB9
    case 'peru':
      return NUM_FFCD853F
    case 'pink':
      return NUM_FFFFC0CB
    case 'plum':
      return NUM_FFDDA0DD
    case 'powderblue':
      return NUM_FFB0E0E6
    case 'rosybrown':
      return NUM_FFBC8F8F
    case 'royalblue':
      return NUM_FF4169E1
    case 'saddlebrown':
      return NUM_FF8B4513
    case 'salmon':
      return NUM_FFFA8072
    case 'sandybrown':
      return NUM_FFF4A460
    case 'seagreen':
      return NUM_FF2E8B57
    case 'seashell':
      return NUM_FFFFF5EE
    case 'sienna':
      return NUM_FFA0522D
    case 'skyblue':
      return NUM_FF87CEEB
    case 'slateblue':
      return NUM_FF6A5ACD
    case 'slategray':
      return NUM_FF708090
    case 'snow':
      return NUM_FFFFFAFA
    case 'springgreen':
      return NUM_FF00FF7F
    case 'steelblue':
      return NUM_FF4682B4
    case 'tan':
      return NUM_FFD2B48C
    case 'thistle':
      return NUM_FFD8BFD8
    case 'tomato':
      return NUM_FFFF6347
    case 'turquoise':
      return NUM_FF40E0D0
    case 'violet':
      return NUM_FFEE82EE
    case 'wheat':
      return NUM_FFF5DEB3
    case 'whitesmoke':
      return NUM_FFF5F5F5
    case 'yellowgreen':
      return NUM_FF9ACD32
    // HarmonyOS Color枚举
    case 'transparent':
      return NUM_00000000
    default:
      return undefined
  }
}

/**
 * 判断字符串是否仅由十六进制字符组成
 *
 * @param s 输入字符串
 * @return true表示全是0-9a-f
 */
function isHexString(s: string): boolean {
  for (let i = 0; i < s.length; i++) {
    const c = s.charCodeAt(i)
    const isDigit = c >= 48 && c <= 57 // 0-9
    const isLowerHex = c >= 97 && c <= 102 // a-f
    if (!isDigit && !isLowerHex) {
      return false
    }
  }
  return true
}

/**
 * 将#RGB扩展为#RRGGBB
 *
 * @param hex 3位十六进制颜色（如 "F00"）
 * @return 6位十六进制颜色（如 "FF0000"）
 */
function expandHex3(hex: string): string {
  let result = ''
  for (let i = 0; i < hex.length; i++) {
    const ch = hex.charAt(i)
    result += ch + ch
  }
  return result
}

/**
 * HTML标签color属性字符串转换ResourceColor
 *
 * @param colorString color属性值（如 "red"、"0xFFFF0000"、"#FF0000FF"）
 * @return ResourceColor（无法识别返回undefined）
 */
export function colorStringToColor(colorString: string): ResourceColor | undefined {
  const colorStr = colorString.toLowerCase().trim()
  if (colorStr.length === 0) {
    return undefined
  }
  // 1. 颜色名（如 "red"、"blue"）
  const named = colorNameToArgb(colorStr)
  if (named !== undefined) {
    return named
  }
  // 2. 0xARGB格式（如 "0xFFFF0000"）
  if (colorStr.startsWith('0x') || colorStr.startsWith('-0x')) {
    const num = Number.parseInt(colorStr, 16)
    if (!Number.isNaN(num)) {
      return num >>> 0
    }
    return undefined
  }
  // 3. #RRGGBB 或 #AARRGGBB 格式（如 "#FF0000"、"#FF0000FF"）
  if (colorStr.startsWith('#')) {
    const hex = colorStr.substring(1)
    if (isHexString(hex)) {
      if (hex.length === 6) {
        // #RRGGBB → 补 FF alpha
        return (NUM_FF000000 | Number.parseInt(hex, 16)) >>> 0
      } else if (hex.length === 8) {
        // #AARRGGBB
        return Number.parseInt(hex, 16) >>> 0
      } else if (hex.length === 3) {
        // #RGB → #RRGGBB
        const expanded = expandHex3(hex)
        return (NUM_FF000000 | Number.parseInt(expanded, 16)) >>> 0
      }
    }
    return undefined
  }
  // 4. 纯数字（如 "123"）按十进制处理
  const num = Number.parseInt(colorStr, 10)
  if (!Number.isNaN(num)) {
    return num >>> 0
  }
  return undefined
}

/**
 * StyleImage样式解析结果
 */
export interface PicStyleObj {
  width: number | undefined
  height: number | undefined
  widthPercent: number | undefined // 宽度百分比（≤100整数，渲染期按控件宽度换算，对齐仓颉 Length.percent）
  heightPercent: number | undefined // 高度百分比（≤100整数，渲染期按控件宽度换算，对齐仓颉 Length.percent）
  borderRadius: Length | undefined
  align: HorizontalAlign | undefined
}

/**
 * 对StyleImage的style数组进行解析
 * 样式格式如 ":width=100px"、":height=200px"、":align=center"、":border-radius=10px"
 *
 * @param picStyle 样式字符串数组
 * @return PicStyleObj对象
 */
export function parsePicStyle(picStyle: Array<string> | undefined): PicStyleObj {
  const picStyleObj: PicStyleObj = {
    width: undefined,
    height: undefined,
    widthPercent: undefined,
    heightPercent: undefined,
    borderRadius: undefined,
    // 对齐仓颉 PicStyleObj（markdown_utils.cj:26）：align默认Center，
    // StyleImage未写align时块级图居中；普通Image节点不经此解析保持Start
    align: HorizontalAlign.Center
  }
  // 分步判空，避免||短路求值在ArkTS运行时不可靠导致undefined.length异常
  if (picStyle === undefined) {
    return picStyleObj
  }
  if (picStyle === null) {
    return picStyleObj
  }
  if (picStyle.length === 0) {
    return picStyleObj
  }
  for (let i = 0; i < picStyle.length; i++) {
    const str: string | undefined = picStyle[i]
    if (str === undefined || str === null) {
      continue
    }
    if (str.length === 0) {
      continue
    }
    try {
      // 对齐仓颉预处理：仅去空格与双引号，转小写
      // （不去单引号/花括号；带这些字符或无前导冒号的格式前缀匹配失败整条跳过，与仓颉一致）
      const style = str.replace(/ /g, '').replace(/"/g, '').toLowerCase()
      // 对齐仓颉分发：仅匹配固定前缀（":width="等），不支持任意"key=value"格式
      if (style.startsWith(':width=')) {
        applyStyleSize(style.substring(7), picStyleObj, true)
      } else if (style.startsWith(':height=')) {
        applyStyleSize(style.substring(8), picStyleObj, false)
      } else if (style.startsWith(':align=')) {
        applyStyleAlign(style.substring(7), picStyleObj)
      } else if (style.startsWith(':border-radius=')) {
        applyStyleRadius(style.substring(15), picStyleObj)
      } else if (style.startsWith(':style=')) {
        // 对齐仓颉：复合CSS属性按';'拆分，段内':'替换为'='并补':'前缀后追加到列表尾部继续处理
        const cssProps = style.substring(7).split(';')
        for (let j = 0; j < cssProps.length; j++) {
          picStyle.push(':' + cssProps[j].replace(/:/g, '='))
        }
      }
    } catch (e) {
      console.error('parsePicStyle parse error: ' + (e instanceof Error ? e.stack : String(e)))
    }
  }
  return picStyleObj
}

/**
 * 解析样式百分比宽度/高度（对齐仓颉 parsePicStyle 的 % 分支）
 * 仅接受整数百分比且 ≤100 才生效（>100或非整数丢弃，对齐仓颉 Int64.parse + opt<=100）
 *
 * @param value 属性值（如 "50%"）
 * @param picStyleObj 待填充的样式对象
 * @param isWidth true为宽度，false为高度
 * @return 是否命中百分比分支（命中后不再走普通长度解析）
 */
function applyStylePercent(value: string, picStyleObj: PicStyleObj, isWidth: boolean): boolean {
  if (!value.endsWith('%')) {
    return false
  }
  const numStr = value.substring(0, value.length - 1)
  // 对齐仓颉 Int64.parse：仅接受整数（"50.5%"解析失败直接丢弃）
  if (!/^-?\d+$/.test(numStr)) {
    return true
  }
  const pct = Number.parseInt(numStr)
  if (Number.isNaN(pct)) {
    return true
  }
  if (pct <= 100) {
    if (isWidth) {
      picStyleObj.widthPercent = pct
    } else {
      picStyleObj.heightPercent = pct
    }
  }
  return true
}

/**
 * 应用宽度/高度样式（对齐仓颉 parsePicStyle 的 width/height 分支：percent优先，其次vp/px）
 *
 * @param value 属性值
 * @param picStyleObj 待填充的样式对象
 * @param isWidth true为宽度，false为高度
 */
function applyStyleSize(value: string, picStyleObj: PicStyleObj, isWidth: boolean): void {
  if (applyStylePercent(value, picStyleObj, isWidth)) {
    return
  }
  const len = parseStyleLength(value)
  if (len === undefined) {
    return
  }
  if (isWidth) {
    picStyleObj.width = len
  } else {
    picStyleObj.height = len
  }
}

/**
 * 应用对齐样式（对齐仓颉 parsePicStyle 的 align 分支）
 *
 * @param value 属性值（left/center/right）
 * @param picStyleObj 待填充的样式对象
 */
function applyStyleAlign(value: string, picStyleObj: PicStyleObj): void {
  if (value === 'left') {
    picStyleObj.align = HorizontalAlign.Start
  } else if (value === 'center') {
    picStyleObj.align = HorizontalAlign.Center
  } else if (value === 'right') {
    picStyleObj.align = HorizontalAlign.End
  }
}

/**
 * 应用圆角样式（对齐仓颉 parsePicStyle 的 border-radius 分支：%丢弃，px/vp/plain严格解析）
 *
 * @param value 属性值
 * @param picStyleObj 待填充的样式对象
 */
function applyStyleRadius(value: string, picStyleObj: PicStyleObj): void {
  if (value.endsWith('%')) {
    // 对齐仓颉：% 百分比圆角不支持，直接丢弃（此前parseFloat把"50%"错当50vp生效）
    return
  }
  if (value.endsWith('px')) {
    const num = strictParseFloat(value.substring(0, value.length - 2))
    if (num !== undefined) {
      // px按物理像素换算成vp，对齐仓颉侧 .px 口径（此前漏换算导致50px被当50vp用，圆角被截成半圆）
      picStyleObj.borderRadius = px2vp(num)
    }
    return
  }
  if (value.endsWith('vp')) {
    // 对齐仓颉 border-radius 分支的 vp 后缀："10vp"按vp
    const num = strictParseFloat(value.substring(0, value.length - 2))
    if (num !== undefined) {
      picStyleObj.borderRadius = num
    }
    return
  }
  const num = strictParseFloat(value)
  if (num !== undefined) {
    picStyleObj.borderRadius = num
  }
}

/**
 * 解析样式中的长度值（支持px和纯数字）
 *
 * @param value 长度字符串（如 "100px"、"100"）；"100"按vp，"100px"按px并换算成vp
 * @return 数值（vp），解析失败返回undefined
 */
function parseStyleLength(value: string): number | undefined {
  if (value.length === 0) {
    return undefined
  }
  if (value.endsWith('px')) {
    const num = strictParseFloat(value.substring(0, value.length - 2))
    if (num !== undefined) {
      return px2vp(num)
    }
    return undefined
  }
  if (value.endsWith('vp')) {
    // 对齐仓颉 parsePicStyle 的 vp 分支："100vp"按vp
    return strictParseFloat(value.substring(0, value.length - 2))
  }
  if (value.endsWith('%')) {
    // 百分比已在applyStylePercent分支拦截，此处兜底丢弃
    return undefined
  }
  return strictParseFloat(value)
}

/**
 * 整串严格浮点解析（对齐仓颉 Float64.parse）
 * 仓颉 Float64.parse 要求整个字符串为合法十进制浮点字面量（支持小数点/正负号/科学计数法），
 * 解析失败抛异常由上层丢弃；parseFloat 会宽容截断（"100abc"取100、"50%p"取50），
 * 导致与仓颉不一致，故用正则限定整串格式后再取值
 *
 * @param str 待解析字符串
 * @return 数值，格式非法返回undefined（对应仓颉解析异常被丢弃）
 */
function strictParseFloat(str: string): number | undefined {
  if (!/^[+-]?(\d+(\.\d*)?|\.\d+)([eE][+-]?\d+)?$/.test(str)) {
    return undefined
  }
  const num = Number.parseFloat(str)
  return Number.isNaN(num) ? undefined : num
}

/**
 * 图片样式宽度换算为px（对齐仓颉 widthHeightLength2FloatPx）
 * 百分比优先换算：仓颉 Length.percent 载荷为分数（50%→0.5），
 * 公式 componentWidthPx * (pct/100)，真实百分比宽度生效；
 * 其次vp值转px
 *
 * @param item 节点数据
 * @param componentWidthPx 控件宽度（px）
 * @return 图片设置宽度（px），未设置返回undefined
 */
export function imageStyleWidthPx(item: NodeView, componentWidthPx: number): number | undefined {
  if (item.imageStyleWidthPercent !== undefined) {
    // 对齐仓颉 Length.percent 载荷为分数（50%→0.5）：宽度 = 控件宽 × pct/100，真实百分比生效
    // （此前误按原始数值相乘（50即50倍），>1%即溢出被imageWidthAndHeight钳成满宽，
    // 导致行内图片50%与100%无法区分、且与仓颉渲染不一致）
    return componentWidthPx * (item.imageStyleWidthPercent / 100)
  }
  if (item.imageStyleWidth !== undefined) {
    return vp2px(item.imageStyleWidth)
  }
  return undefined
}

/**
 * 图片样式高度换算为px（对齐仓颉 widthHeightLength2FloatPx）
 * 注意：高度百分比也按控件宽度换算（非父容器高度），
 * 且同为真实百分比乘法（pct/100，见imageStyleWidthPx说明）
 *
 * @param item 节点数据
 * @param componentWidthPx 控件宽度（px）
 * @return 图片设置高度（px），未设置返回undefined
 */
export function imageStyleHeightPx(item: NodeView, componentWidthPx: number): number | undefined {
  if (item.imageStyleHeightPercent !== undefined) {
    // 对齐仓颉 Length.percent 载荷为分数（50%→0.5）：高度 = 控件宽 × pct/100，真实百分比生效
    return componentWidthPx * (item.imageStyleHeightPercent / 100)
  }
  if (item.imageStyleHeight !== undefined) {
    return vp2px(item.imageStyleHeight)
  }
  return undefined
}

/**
 * 占位图显示尺寸[宽,高]（vp）：行内与单行图片在加载中/加载失败（图片尺寸未出）时使用。
 * 与原图加载成功后的尺寸计算同源（图片style宽高含百分比/主题宽高/最大宽高/占父布局比例/最大宽度比例全部生效），
 * 仅自然尺寸换成占位图尺寸。
 */
export function placeholderSpanSize(
  item: NodeView,
  placeholderWidthVp: number,
  placeholderHeightVp: number,
  componentWidthVp: number,
  themeWidth: number | undefined,
  themeHeight: number | undefined,
  themeMaxWidth: number | undefined,
  themeMaxHeight: number | undefined,
  themeFixedRatioWidth: number | undefined,
  themeMaximumWidth: number
): number[] {
  const naturalW: number = vp2px(placeholderWidthVp)
  const naturalH: number = vp2px(placeholderHeightVp)
  const effectiveWidth: number = componentWidthVp > 0 ? componentWidthVp : placeholderWidthVp
  const effectiveWidthPx: number = vp2px(effectiveWidth)
  const l: number[] = imageWidthAndHeight(
    effectiveWidth,
    naturalW,
    naturalH,
    imageStyleWidthPx(item, effectiveWidthPx) ??
      (themeWidth !== undefined ? vp2px(themeWidth) : undefined),
    imageStyleHeightPx(item, effectiveWidthPx) ??
      (themeHeight !== undefined ? vp2px(themeHeight) : undefined),
    themeMaxWidth,
    themeMaxHeight,
    themeFixedRatioWidth,
    themeMaximumWidth
  )
  if (l[0] > 0 && l[1] > 0) {
    return [px2vp(l[0]), px2vp(l[1])]
  }
  return [placeholderWidthVp, placeholderHeightVp]
}

/**
 * 链接URL默认过滤器（纵深防御）
 *
 * 拦截 javascript:/vbscript:/data:/file: 等可执行/本地访问协议的链接，
 * 命中拦截返回undefined（链接点击回调不触发、曝光不上报）；
 * 其余URL（http/https/mailto、页内锚点、业务侧base64伪协议等）原样放行，
 * 保证既有链接图标（TOOL类型）与锚点跳转场景不受影响。
 *
 * 宿主契约：组件将过滤后的linkUrl下发渲染与linkCallback；如需更严格的
 * 白名单策略（仅放行http/https/mailto），可通过
 * MarkdownConfiguration#setLinkUrlFilter 覆盖默认实现。
 *
 * @param url 原始链接URL（undefined原样透传）
 * @return 放行的URL；被拦截返回undefined
 */
export function defaultLinkUrlFilter(url: string | undefined): string | undefined {
  if (url === undefined || url.length === 0) {
    return url
  }
  const lowerUrl = url.toLowerCase()
  if (lowerUrl.startsWith('javascript:') || lowerUrl.startsWith('vbscript:') ||
    lowerUrl.startsWith('data:') || lowerUrl.startsWith('file:')) {
    return undefined
  }
  return url
}

/**
 * URL-safe Base64解码
 *
 * 将URL-safe Base64（使用_和-）转换为标准Base64后解码为UTF-8字符串。
 * 用于解析非HTTP链接URL中编码的文件类型信息。
 *
 * @param v URL-safe Base64字符串
 * @return 解码后提取的文件扩展名（大写），无法提取时返回空字符串
 */
export function urlSafeBase64Decode(v: string): string {
  try {
    let vNew = v.replaceAll('_', '/').replaceAll('-', '+')
    // 补齐Base64填充
    const pad = vNew.length % 4
    if (pad === 1) {
      return ''
    }
    if (pad === 2) {
      vNew += '=='
    } else if (pad === 3) {
      vNew += '='
    }
    // Base64解码
    const decoded = base64Decode(vNew)
    // 查找file-name=xxx.yyy模式
    const match = decoded.match(/file-name=([^&]+)/)
    if (match === null) {
      return ''
    }
    if (match.length > 1) {
      if (match[1] !== undefined) {
        const parts = match[1].split('.')
        if (parts.length > 1) {
          return parts[parts.length - 1].toUpperCase()
        }
      }
    }
    return ''
  } catch (e) {
    console.error('getFileExtensionFromUrl failed: ' + (e instanceof Error ? e.stack : String(e)))
    return ''
  }
}

/**
 * 纯TypeScript Base64解码（UTF-8/ASCII）
 *
 * @param input 标准Base64字符串
 * @return 解码后的字符串
 */
function base64Decode(input: string): string {
  const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
  let str = input.replace(/[^A-Za-z0-9+/=]/g, '')
  const bytes: number[] = []

  for (let i = 0; i < str.length; i += 4) {
    const a = chars.indexOf(str.charAt(i))
    const b = chars.indexOf(str.charAt(i + 1))
    const cChar = str.charAt(i + 2)
    const dChar = str.charAt(i + 3)
    const c = cChar === '=' ? -1 : chars.indexOf(cChar)
    const d = dChar === '=' ? -1 : chars.indexOf(dChar)

    if (a === -1 || b === -1) {
      console.error('base64Decode: invalid Base64 character at position ' + i + ', truncating')
      break
    }

    const n = (a << 18) | (b << 12) | ((c !== -1 ? c : 0) << 6) | (d !== -1 ? d : 0)

    bytes.push((n >> 16) & 0xFF)
    if (c !== -1) {
      bytes.push((n >> 8) & 0xFF)
    }
    if (d !== -1) {
      bytes.push(n & 0xFF)
    }
  }

  // 将字节数组转为字符串（兼容UTF-8多字节字符）
  const parts: string[] = []
  let i = 0
  while (i < bytes.length) {
    const b = bytes[i]
    if (b < 0x80) {
      parts.push(String.fromCharCode(b))
      i++
    } else if (b < 0xC0) {
      // 无效的UTF-8起始字节，跳过
      i++
    } else if (b < 0xE0) {
      if (i + 1 < bytes.length) {
        const c2 = bytes[i + 1]
        parts.push(String.fromCharCode(((b & 0x1F) << 6) | (c2 & 0x3F)))
        i += 2
      } else {
        i++
      }
    } else if (b < 0xF0) {
      if (i + 2 < bytes.length) {
        const c2 = bytes[i + 1]
        const c3 = bytes[i + 2]
        parts.push(String.fromCharCode(((b & 0x0F) << 12) | ((c2 & 0x3F) << 6) | (c3 & 0x3F)))
        i += 3
      } else {
        i++
      }
    } else {
      if (i + 3 < bytes.length) {
        const c2 = bytes[i + 1]
        const c3 = bytes[i + 2]
        const c4 = bytes[i + 3]
        const cp = ((b & 0x07) << 18) | ((c2 & 0x3F) << 12) | ((c3 & 0x3F) << 6) | (c4 & 0x3F)
        // 转为UTF-16代理对
        const offset = cp - 0x10000
        parts.push(String.fromCharCode(0xD800 + (offset >> 10)))
        parts.push(String.fromCharCode(0xDC00 + (offset & 0x3FF)))
        i += 4
      } else {
        i++
      }
    }
  }

  return parts.join("")
}

export function safeString(str: string | null | undefined): string {
  if (str === null || str === undefined) {
    return "";
  }
  return str;
}

/**
 * 块级容器撑满父宽并扣除水平margin后的width值。
 * 背景：层级压缩后段落/标题Column直接挂ListItem，撑宽由layoutWeight(1)改为百分比宽度。
 * 实测width('100%')百分比基数不扣除组件自身margin：margin.left同时使节点右移，
 * 宽度仍为父全宽，右边缘溢出父容器（标题/段落文本偏移出屏幕右边界）。
 * 改用calc显式扣除水平margin（margin偏移语义保留，最终几何=左右各缩进对应margin，
 * 与压缩前layoutWeight「约束扣除margin后分配」的几何一致）。
 * 仅处理数值类margin（number、纯数字串、'Nvp'串，单位vp）；Resource/'Npx'/'N%'等
 * 非数值场景回退'100%'（不引入新问题，待后续按需扩展）。
 *
 * @param marginLeft 左外边距
 * @param marginRight 右外边距
 * @return width值：'calc(100% - Nvp)'或'100%'
 */
export function blockFillWidth(marginLeft: Length, marginRight: Length): string {
  const left = marginVpValue(marginLeft)
  const right = marginVpValue(marginRight)
  if (left === undefined || right === undefined) {
    return '100%'
  }
  const total: number = left + right
  if (total <= 0) {
    return '100%'
  }
  return `calc(100% - ${total}vp)`
}

/**
 * 提取margin的vp数值：number默认单位vp；字符串仅接受纯数字与'Nvp'。
 * 其余（Resource/'Npx'/'N%'等）返回undefined，由调用方回退'100%'。
 *
 * @param value margin值
 * @return vp数值，无法解析时返回undefined
 */
function marginVpValue(value: Length): number | undefined {
  if (typeof value === 'number') {
    return value
  }
  if (typeof value === 'string') {
    const trimmed: string = value.trim()
    const vpStr: string = trimmed.endsWith('vp') ? trimmed.substring(0, trimmed.length - 2) : trimmed
    if (vpStr.length > 0) {
      const parsed: number = Number(vpStr)
      if (!isNaN(parsed)) {
        return parsed
      }
    }
  }
  return undefined
}

/**
 * PrismBlock的高亮token数组缓存（WeakMap按块实例记忆）。
 * 背景：代码块组件在build的ForEach item builder内调用Array.from(block.getList())
 * 拷贝token数组，item随key变化（流式增长/内容变化）重建时反复分配大数组，
 * 长代码数千token时制造GC垃圾。
 * PrismBlock实例不可变（流式增长产生新实例而非修改旧实例），按实例缓存安全；
 * WeakMap弱引用不阻止块实例被回收，无内存泄漏。
 *
 * @param block 高亮块
 * @return 该块的token数组（缓存复用）
 */
const prismNodeCache: WeakMap<PrismBlock, Array<PrismNode>> = new WeakMap()

export function getPrismNodes(block: PrismBlock): Array<PrismNode> {
  let nodes: Array<PrismNode> | undefined = prismNodeCache.get(block)
  if (nodes === undefined) {
    nodes = Array.from(block.getList())
    prismNodeCache.set(block, nodes)
  }
  return nodes
}

/**
 * 按行切分高亮块（逐字对齐仓颉侧 MarkdownParseCodeUtil.splitTokensByLines），
 * fenced/BlockList/Separate三个代码组件共用：
 * 桥接层（prism_hybrid index.cj）每遇到恰为"\n"的token就addBlock分块并丢弃该token，
 * 因此传入块的边界恰好各对应一个被消费的换行，必须在块边界处断行；
 * 无语言代码高亮走 highlightNoLanguageInfo 返回单个整段token（含全部\n），
 * 含"\n"的节点则按\n逐行切分。两类边界都不处理时相邻行会被拼进同一个Text
 * （如有语言JS代码首行注释与function行合并）。空行补空格占位、颜色继承，
 * 使双端渲染结构一致（每行物理代码一个独立Text）。
 *
 * @param blocks 桥接层输出的高亮块列表
 * @return 每行物理代码一个PrismBlock的列表
 */
export function splitBlocksByLines(blocks: Array<PrismBlock>): Array<PrismBlock> {
  if (blocks.length === 0) {
    // 与仓颉侧 res.size==0 补兜底 token 前的空列表行为对齐：保持空数组，
    // 让各组件的 rawText 兜底 Text 正常显示，避免渲染出空白行块
    return blocks
  }
  const result: Array<PrismBlock> = new Array<PrismBlock>()
  let current: PrismBlock = new PrismBlock()
  let hasNode = false // 当前行是否已有节点（对齐仓颉 current.size == 0 判断）
  for (let bi = 0; bi < blocks.length; bi++) {
    const nodes = getPrismNodes(blocks[bi])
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
    if (bi < blocks.length - 1) {
      // 块边界 = 桥接层消费掉的恰为"\n"的token，视作行边界
      if (!hasNode) {
        current.list.push(new PrismNode('', ' ', undefined, undefined))
        current.text += ' '
      }
      result.push(current)
      current = new PrismBlock()
      hasNode = false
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
 * 构造内联节点的ForEach key（段落/标题/单元格共用，统一编码）。
 *
 * 与原20+字段模板拼接信息完全等价：所有影响Span重建的字段仍然逐个读取并编码——
 * 位段打包只是更紧凑的编码形式，不存在漏字段导致的"异步图片/公式/图标加载后不刷新"风险。
 * 字符串长度从~200字符降到~100字符，keygen的字符串构建开销约减半。
 * b/i/l/k/m段前缀让各字段段自定界，比原纯'-'拼接的跨段歧义更小。
 *
 * 位段布局：
 *   bit0-7   样式flag（withStyleFlags=true时编码，false时恒0——嵌套格keygen本就不含这些字段）
 *   bit8     latexPixelMap存在
 *   bit9     imageReplacePixelMap存在
 *   bit10    linkIconPixelMap存在
 * 尺寸/类型/主题边距无法放进位段（数值/Length），保持模板段编码。
 *
 * @param index ForEach索引
 * @param item 内联节点
 * @param withStyleFlags 是否编码8个样式flag（段落/标题/主格true；嵌套格false）
 * @param circleMargin linkCircleIconMargin
 * @param rectMargin linkRectIconMargin
 * @param toolMargin linkRectToolIconMargin
 * @return ForEach key字符串
 */
export function buildInlineItemKey(index: number, item: NodeView, withStyleFlags: boolean,
  circleMargin: Length, rectMargin: Length, toolMargin: Length): string {
  let bits = 0
  if (withStyleFlags) {
    if (item.isEmphasis) {
      bits |= 1
    }
    if (item.isStrongEmphasis) {
      bits |= 2
    }
    if (item.isInLineCode) {
      bits |= 4
    }
    if (item.isStrikethrough) {
      bits |= 8
    }
    if (item.isHighlight) {
      bits |= 16
    }
    if (item.isUnderlineNode) {
      bits |= 32
    }
    if (item.isSubNode) {
      bits |= 64
    }
    if (item.isSupNode) {
      bits |= 128
    }
  }
  if (item.latexPixelMap !== undefined) {
    bits |= 256
  }
  if (item.imageReplacePixelMap !== undefined) {
    bits |= 512
  }
  if (item.linkIconPixelMap !== undefined) {
    bits |= 1024
  }
  // bit11：行内本地图片字节预解码PixelMap已就绪（对齐仓颉spanRenderVersion++通道：
  // 解码写回节点后key变化触发该span重建，切到字节解码位图渲染）
  if (item.spanImagePixelMap !== undefined) {
    bits |= 2048
  }
  return `${index}-${item.nodeHash}-${item.contentHash}-b${bits}` +
    `-i${item.imageWidth}x${item.imageHeight}` +
    `-l${item.latexImageWidth}x${item.latexImageHeight}` +
    `-k${item.linkIconType}.${item.linkIconWidth}.${item.linkIconHeight}` +
    `-m${circleMargin}.${rectMargin}.${toolMargin}`
}

