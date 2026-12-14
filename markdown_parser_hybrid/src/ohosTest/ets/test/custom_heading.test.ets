import { describe, it, expect } from '@ohos/hypium';
import { JsNode, JsNodeTreeBuilder, JsNodeTreeBuilderBatch, MarkdownParser, Options } from '../../../../Index';

/*
 * CustomHeadingParserPlugin 桥接用例。
 *
 * setextEnabled 控制是否加载 CustomHeadingParserPlugin:
 *   不传或 true -> 不加载插件, 保持内置 Heading 解析;
 *   false -> 加载插件并关闭 setext:
 *     "# Title"    -> Heading level 1 (ATX 不受影响)
 *     "Title\n===" -> Paragraph
 *     "Title\n---" -> Paragraph + ThematicBreak
 */

function createOptions(builder: JsNodeTreeBuilder, setextEnabled?: boolean): Options {
  let options: Options = {
    jsNodeTreeBuilder: builder,
    includeSourceSpans: 0
  }
  if (setextEnabled !== undefined) {
    options.setextEnabled = setextEnabled
  }
  return options
}

async function parseMd(md: string, setextEnabled?: boolean, batch: boolean = true): Promise<JsNode> {
  let builder: JsNodeTreeBuilder = batch ? new JsNodeTreeBuilderBatch() : new JsNodeTreeBuilder()
  let parser = new MarkdownParser(createOptions(builder, setextEnabled))
  return await parser.parse(md)
}

/*
 * setextEnabled 未传、true、false 三种取值下 setext 与 ATX 的行为矩阵。
 */
export default function customHeadingTest() {
  describe('CustomHeadingTest', () => {
    it('setextOmittedKeepsSetext', 0, async () => {
      let doc1 = await parseMd('Title\n===\n')
      expect(doc1.firstChild?.nodeType).assertEqual('Heading')
      expect(doc1.firstChild?.level).assertEqual(1)
      expect(doc1.firstChild?.firstChild?.literal).assertEqual('Title')

      let doc2 = await parseMd('Title\n---\n')
      expect(doc2.firstChild?.nodeType).assertEqual('Heading')
      expect(doc2.firstChild?.level).assertEqual(2)

      let doc3 = await parseMd('# Title\n')
      expect(doc3.firstChild?.nodeType).assertEqual('Heading')
      expect(doc3.firstChild?.level).assertEqual(1)
    })

    it('setextTrueKeepsSetext', 0, async () => {
      let doc1 = await parseMd('Title\n===\n', true)
      expect(doc1.firstChild?.nodeType).assertEqual('Heading')
      expect(doc1.firstChild?.level).assertEqual(1)
      expect(doc1.firstChild?.firstChild?.literal).assertEqual('Title')

      let doc2 = await parseMd('Title\n---\n', true)
      expect(doc2.firstChild?.nodeType).assertEqual('Heading')
      expect(doc2.firstChild?.level).assertEqual(2)

      let doc3 = await parseMd('# Title\n', true)
      expect(doc3.firstChild?.nodeType).assertEqual('Heading')
      expect(doc3.firstChild?.level).assertEqual(1)
    })

    it('setextFalseDisablesSetext', 0, async () => {
      let doc1 = await parseMd('Title\n===\n', false)
      expect(doc1.firstChild?.nodeType).assertEqual('Paragraph')

      let doc2 = await parseMd('Title\n---\n', false)
      expect(doc2.firstChild?.nodeType).assertEqual('Paragraph')
      expect(doc2.firstChild?.next?.nodeType).assertEqual('ThematicBreak')
      expect(doc2.lastChild?.nodeType).assertEqual('ThematicBreak')

      let doc3 = await parseMd('# Title\n', false)
      expect(doc3.firstChild?.nodeType).assertEqual('Heading')
      expect(doc3.firstChild?.level).assertEqual(1)
    })

    it('atxClosingHashStripped', 0, async () => {
      let doc = await parseMd('## Title ##\n', false)
      expect(doc.firstChild?.nodeType).assertEqual('Heading')
      expect(doc.firstChild?.level).assertEqual(2)
      expect(doc.firstChild?.firstChild?.literal).assertEqual('Title')
    })

    it('nonBatchPathEquivalence', 0, async () => {
      let batchDoc = await parseMd('Title\n---\n', false, true)
      let nonBatchDoc = await parseMd('Title\n---\n', false, false)
      expect(nonBatchDoc.firstChild?.nodeType).assertEqual(batchDoc.firstChild?.nodeType)
      expect(nonBatchDoc.firstChild?.next?.nodeType).assertEqual(batchDoc.firstChild?.next?.nodeType)
      expect(nonBatchDoc.lastChild?.nodeType).assertEqual('ThematicBreak')
    })
  })
}
