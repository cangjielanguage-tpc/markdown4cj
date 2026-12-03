import { JsNode, SourceSpan } from './JsNode';
import collections from '@arkts.collections';

/*
 * Sendable JsNode
 */
@Sendable
export class JsNodeSendableImpl implements JsNode {
  constructor() {
  }

  /* node info */
  nodeType: string = ""
  toStr: string = ""
  /* node tree */
  parent: JsNodeSendableImpl | undefined = undefined
  firstChild: JsNodeSendableImpl | undefined = undefined
  lastChild: JsNodeSendableImpl | undefined = undefined
  previous: JsNodeSendableImpl | undefined = undefined
  next: JsNodeSendableImpl | undefined = undefined
  /* node attr */
  literal: string | undefined = undefined
  destination: string | undefined = undefined
  title: string | undefined = undefined
  label: string | undefined = undefined
  delimiter: string | undefined = undefined
  openingDelimiter: string | undefined = undefined
  closingDelimiter: string | undefined = undefined
  fenceChar: string | undefined = undefined
  fenceLength: number | undefined = undefined
  fenceIndent: number | undefined = undefined
  level: number | undefined = undefined
  bulletMarker: string | undefined = undefined
  startNumber: number | undefined = undefined
  info: string | undefined = undefined
  isTight: boolean | undefined = undefined
  isHeader: boolean | undefined = undefined
  alignment: string | undefined = undefined
  width: number | string | undefined = undefined
  height: string | undefined = undefined
  isdone: boolean | undefined = undefined
  latex: string | undefined = undefined
  isClosed: boolean | undefined = undefined
  noteid: string | undefined = undefined
  blockIndex: number | undefined = undefined
  headIndex: number | undefined = undefined
  text: string | undefined = undefined
  color: string | undefined = undefined
  size: string | undefined = undefined
  name: string | undefined = undefined
  data: string | undefined = undefined
  // Sendable 字段只能是 collections.Array, 对外通过 getter 暴露为普通 Array<string>
  private tabsData: collections.Array<string> | undefined = undefined

  get tabs(): Array<string> | undefined {
    return this.tabsData === undefined ? undefined : Array.from(this.tabsData)
  }
  props: collections.Map<string, string> | undefined = undefined // 用于存放Js行内自定义解析插件所产生的数据
  sourceSpans: collections.Array<SourceSpanSendableImpl> = new collections.Array()
  tagName: string | undefined = undefined

  appendChild(child: JsNodeSendableImpl) {
    child.unlink()
    child.parent = this
    if (this.lastChild) {
      this.lastChild.next = child
      child.previous = this.lastChild
      this.lastChild = child
    } else {
      this.firstChild = child
      this.lastChild = child
    }
  }

  unlink() {
    if (this.previous) {
      this.previous.next = this.next
    } else if (this.parent) {
      this.parent.firstChild = this.next
    }
    if (this.next) {
      this.next.previous = this.previous
    } else if (this.parent) {
      this.parent.lastChild = this.previous
    }
    this.parent = undefined
    this.next = undefined
    this.previous = undefined
  }

  ImageStyles?: collections.Array<string> = undefined

  putImageStyles(...styles: Array<string>): void {
    if (!this.ImageStyles) {
      this.ImageStyles = new collections.Array()
    }
    this.ImageStyles.push(...styles)
  }

  SpanNodeAttr?: collections.Map<string, string> = undefined

  putSpanNodeAttr(styleKey: string, styleValue: string): void {
    if (!this.SpanNodeAttr) {
      this.SpanNodeAttr = new collections.Map()
    }
    this.SpanNodeAttr.set(styleKey, styleValue)
  }

  SpanNodeStyle?: collections.Map<string, string> = undefined

  putSpanNodeStyle(styleKey: string, styleValue: string): void {
    if (!this.SpanNodeStyle) {
      this.SpanNodeStyle = new collections.Map()
    }
    this.SpanNodeStyle.set(styleKey, styleValue)
  }

  getProps(): Map<string, string> | undefined {
    return new Map(this.props)
  }

  putProp(k: string, v: string): void {
    let m = this.props ?? new collections.Map()
    m.set(k, v)
    this.props = m
  }

  getSourceSpans(): Array<SourceSpanSendableImpl> {
    return Array.from(this.sourceSpans)
  }

  addSourceSpans(...numbers: Array<number>): void {
    for (let i = 3; i < numbers.length; i += 4) {
      let line: number = numbers[i-3]
      let column: number = numbers[i-2]
      let index: number = numbers[i-1]
      let length: number = numbers[i]
      this.sourceSpans.push(new SourceSpanSendableImpl(line, column, index, length))
    }
  }

  addTab(tab: string): void {
    let tabs = this.tabsData
    if (!tabs) {
      tabs = new collections.Array<string>()
      this.tabsData = tabs
    }
    tabs.push(tab)
  }

  reset(): void {
    this.unlink()

    this.nodeType = ""
    this.toStr = ""

    this.parent = undefined
    this.firstChild = undefined
    this.lastChild = undefined
    this.previous = undefined
    this.next = undefined

    this.literal = undefined
    this.destination = undefined
    this.title = undefined
    this.label = undefined
    this.delimiter = undefined
    this.openingDelimiter = undefined
    this.closingDelimiter = undefined
    this.fenceChar = undefined
    this.fenceLength = undefined
    this.fenceIndent = undefined
    this.level = undefined
    this.bulletMarker = undefined
    this.startNumber = undefined
    this.info = undefined
    this.isTight = undefined
    this.isHeader = undefined
    this.alignment = undefined
    this.width = undefined
    this.height = undefined
    this.isdone = undefined
    this.latex = undefined
    this.isClosed = undefined
    this.noteid = undefined
    this.blockIndex = undefined
    this.headIndex = undefined
    this.text = undefined
    this.color = undefined
    this.size = undefined
    this.name = undefined
    this.data = undefined
    this.tabsData = undefined

    this.props = undefined
    this.sourceSpans = new collections.Array()
    this.tagName = undefined
    this.ImageStyles = undefined
    this.SpanNodeAttr = undefined
    this.SpanNodeStyle = undefined
  }
}

/*
 * Sendable SourceSpan
 */
@Sendable
export class SourceSpanSendableImpl implements SourceSpan {
  line: number
  column: number
  index: number
  length: number

  constructor(line: number, column: number, index: number, length: number) {
    this.line = line
    this.column = column
    this.index = index
    this.length = length
  }

  getLineIndex(): number {
    return this.line
  }

  getColumnIndex(): number {
    return this.column
  }

  getInputIndex(): number {
    return this.index
  }

  getLength(): number {
    return this.length
  }
}
