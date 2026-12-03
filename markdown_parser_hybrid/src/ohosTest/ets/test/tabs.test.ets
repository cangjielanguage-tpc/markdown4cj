import { describe, it, expect } from '@ohos/hypium';
import {
  JsNode, JsNodeTreeBuilder, JsNodeTreeBuilderBatch, JsNodeSendableImpl, MarkdownParser, Options
} from '../../../../Index';

/*
 * 代码块列表 tabs 结构化协议用例。
 *
 * 仓颉侧 F_TABS(30) 不再发送 "tabs=[...]" 描述串, 而是每个 tab 标题发一个字段事件,
 * ArkTS 侧按出现顺序累积为 string[]。用例覆盖:
 *   1) 非批量逐事件路径(JsNodeTreeBuilder)与批量路径(JsNodeTreeBuilderBatch)结果一致;
 *   2) 同一节点重复 id=30 事件会累积, 而不是覆盖为单值;
 *   3) Sendable 节点同样通过 addTab 暴露 string[]。
 */

const CODE_LIST_MD: string = `### 代码列表4

\`\`\`java [solution1-Java 答案]
System.out.println("hello");
\`\`\`

\`\`\`python [solution1-Python 答案]
print("hello")
\`\`\`
`;

/*
 * 先序遍历查找指定类型的首个节点。
 */
function findFirst(node: JsNode, nodeType: string): JsNode | undefined {
  if (node.nodeType === nodeType) {
    return node
  }
  let child = node.firstChild
  while (child !== undefined) {
    let found = findFirst(child, nodeType)
    if (found !== undefined) {
      return found
    }
    child = child.next
  }
  return undefined
}

function codeListOptions(builder: JsNodeTreeBuilder): Options {
  return {
    jsNodeTreeBuilder: builder,
    includeSourceSpans: 0,
    CodeListPlugin: true
  }
}

/*
 * 断言代码块列表节点的 name/tabs/子代码块与 Markdown 源一致。
 */
function assertCodeList(node: JsNode): void {
  expect(node.nodeType).assertEqual('FencedCodeBlockListBlock')
  expect(node.name).assertEqual('solution1')
  // tabs 必须是结构化数组, 而不是描述串
  expect(Array.isArray(node.tabs)).assertTrue()
  expect(JSON.stringify(node.tabs)).assertEqual('["Java 答案","Python 答案"]')
  expect(node.tabs!.length).assertEqual(2)
  expect(node.tabs![0]).assertEqual('Java 答案')
  expect(node.tabs![1]).assertEqual('Python 答案')
  // tab 与代码块一一对应, info 已剥离 [列表名-tab名]
  expect(node.firstChild!.info).assertEqual('java')
  expect(node.lastChild!.info).assertEqual('python')
}

export default function tabsTest() {
  describe('tabsTest', () => {
    it('tabsInNonBatchPath', 0, async () => {
      let parser = new MarkdownParser(codeListOptions(new JsNodeTreeBuilder()))
      let doc = await parser.parse(CODE_LIST_MD)
      let codeList = findFirst(doc, 'FencedCodeBlockListBlock')
      expect(codeList !== undefined).assertTrue()
      assertCodeList(codeList!)
    })

    it('tabsInBatchPath', 0, async () => {
      let parser = new MarkdownParser(codeListOptions(new JsNodeTreeBuilderBatch()))
      let doc = await parser.parse(CODE_LIST_MD)
      let codeList = findFirst(doc, 'FencedCodeBlockListBlock')
      expect(codeList !== undefined).assertTrue()
      assertCodeList(codeList!)
    })

    it('tabsInSendablePath', 0, async () => {
      let parser = new MarkdownParser(codeListOptions(new JsNodeTreeBuilderBatch(() => new JsNodeSendableImpl())))
      let doc = await parser.parse(CODE_LIST_MD)
      let codeList = findFirst(doc, 'FencedCodeBlockListBlock')
      expect(codeList !== undefined).assertTrue()
      assertCodeList(codeList!)
    })

    it('tabsFieldEventAccumulates', 0, () => {
      // 协议层: 同一节点内 id=30 可重复出现, 每次追加一个 tab。
      let batch = new JsNodeTreeBuilderBatch()
      batch.buildNodes(
        1, 'Document',
          1, 'FencedCodeBlockListBlock',
            3, 27, 'listA',
            3, 30, '第一个',
            3, 30, '第二个',
            3, 30, '第三个',
          2,
        2
      )
      let node = batch.getRoot().firstChild!
      expect(node.name).assertEqual('listA')
      expect(JSON.stringify(node.tabs)).assertEqual('["第一个","第二个","第三个"]')
    })

    it('tabsNotStringDescript', 0, async () => {
      // 回归: 旧协议会把 tabs 发成 "tabs=[Java 答案, Python 答案]" 字符串, 这里断言不会退化。
      let parser = new MarkdownParser(codeListOptions(new JsNodeTreeBuilderBatch()))
      let doc = await parser.parse(CODE_LIST_MD)
      let codeList = findFirst(doc, 'FencedCodeBlockListBlock')!
      expect(typeof codeList.tabs).assertEqual('object')
      expect(codeList.tabs!.indexOf('Java 答案') >= 0).assertTrue()
    })
  })
}
