package markdown.components

import ohos.state_macro_manage.*

/**
 * 定义列表解释控件
 */
@Component
public class MarkdownDescDefComponent {
    @Prop
    var descDefMarkdownConfiguration: MarkdownConfiguration // markdown配置
    // 定义列表解释控件自身节点（数据更新走ForEach key重建/注册表就地刷新直接赋值，不依赖@Prop重同步；
    // 去掉@Prop避免整棵子树深拷贝，拖慢大文档加载）
    var descDefNodeView: NodeView
    @Prop
    var descDefComponentWidth: Float64 // 控件宽度 - 单位vp
    @BuilderParam
    var descDefCustomParagraphLineBuilder: (NodeView, Int64) -> Unit // 自定义行内段落控件
    var descDefTocListOnClick: (Int64) -> Unit // TOC列表点击事件
    var descDefImageCallback: (String) -> Unit // 图片点击事件
    var descDefFootnoteCallback: (String) -> Unit // 脚注点击事件
    var descDefNodeViewDataSource: NodeViewDataSource = NodeViewDataSource(ArrayList<NodeView>()) // 定义列表解释控件子节点的懒加载数据源

    protected override func aboutToAppear(): Unit {
        MarkdownRefreshRegistry.register(descDefNodeView.nodeHash, refreshDescDefData)
        refreshDescDefData(descDefNodeView)
    }

    protected override func aboutToDisappear(): Unit {
        MarkdownRefreshRegistry.unregister(descDefNodeView.nodeHash)
    }

    func build() {
        List() {
            LazyForEach(
                descDefNodeViewDataSource,
                itemGeneratorFunc: {
                    nodeView: NodeView, idx: Int64 => if (nodeView.nodeType == "Paragraph") {
                        ListItem() {
                            MarkdownParagraphComponent(
                                paragraphMarkdownConfiguration: descDefMarkdownConfiguration,
                                paragraphNodeView: nodeView,
                                paragraphComponentWidth: descDefComponentWidth,
                                paragraphCustomParagraphLineBuilder: descDefCustomParagraphLineBuilder,
                                paragraphTocListOnClick: descDefTocListOnClick,
                                paragraphImageCallback: descDefImageCallback,
                                paragraphFootnoteCallback: descDefFootnoteCallback,
                            )
                        }
                    } else {
                        ListItem() {
                            Text("")
                        }
                    }
                },
                keyGeneratorFunc: {
                    nodeView: NodeView, idx: Int64 => return "${idx}-${nodeView.nodeHash}"
                }
            )
        }
        .alignListItem(ListItemAlign.Start)
        .listDirection(Axis.Vertical)
        .margin(left: descDefMarkdownConfiguration.markdownTheme.definitionListTheme.definitionListDescriptionIndent)
    }

    /**
     * 定义列表解释控件数据刷新
     * 通过smartUpdateDataArray驱动UI更新，无需页面缓存。
     * keyGenerator含contentHash，hash变化时框架自动重建对应组件。
     *
     * @param descDefNodeView 刷新的新数据
     */
    public func refreshDescDefData(newNodeView: NodeView): Unit {
        this.descDefNodeView = newNodeView
        let refreshNodeViewChildren = descDefNodeView.children // 子节点数据
        if (refreshNodeViewChildren.size == 0) {
            descDefNodeViewDataSource.clear()
            return
        }
        descDefNodeViewDataSource.smartUpdateDataArray(refreshNodeViewChildren)
    }
}
