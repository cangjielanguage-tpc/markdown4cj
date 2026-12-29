package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.hybrid_base.*

/*
 * 链接曝光对比用例（写死配置）：场景 callback_true_Threshold_0.0
 * 对齐 ImageCompare 用例 DetailForImageCompareLinkImpressionsThreshold0Configuration：
 * - 数据源写死 ImageCompare/Link/Link_15.md（表格内嵌套链接）
 * - 曝光回调开启 + 阈值0.0（元素任一像素进入可视区即触发回调）
 * - 插件链写死全量插件（对齐 common_setPlugin.setAllPlugin）
 * 底部实时显示曝光事件（显示=绿/消失=红），同时同步 hilog 输出
 */

/*
 * 全量插件配置（对齐 ImageCompare 用例 common_setPlugin.setAllPlugin）
 */
func setAllPluginForLinkExposureThreshold0Compare(): Markdown {
    let plugin = Markdown.builder()
    plugin.usePlugin(BlockAudioPlugin.create())
    plugin.usePlugin(BlockVideoPlugin.create())
    plugin.usePlugin(CodeListPlugin.create())
    plugin.usePlugin(FootnotePlugin.create())
    plugin.usePlugin(HtmlPlugin.create())
    plugin.usePlugin(TocPlugin.create())
    plugin.usePlugin(TablePlugin.create())

    plugin.usePlugin(TaskListPlugin.create())
    plugin.usePlugin(StrikethroughPlugin.create())
    plugin.usePlugin(LinkifyPlugin.create([]))
    plugin.usePlugin(LinkViewPlugin.create())
    plugin.usePlugin(LatexMathPluginV2.create())
    plugin.usePlugin(ImageCollectPlugin.create())
    plugin.usePlugin(ImageStylePlugin.create())

    plugin.usePlugin(ImageSlidePlugin.create())
    plugin.usePlugin(ImageTextMixPlugin.create())
    plugin.usePlugin(DescListPlugin.create())
    plugin.usePlugin(IdHeadingPlugin.create())
    plugin.usePlugin(SupPlugin.create())
    plugin.usePlugin(SubPlugin.create())
    plugin.usePlugin(EmojiPlugin.create())
    plugin.usePlugin(HighlightDelimeterPlugin.create())
    plugin.usePlugin(WhitelistLooseDelimiterPlugin.create(DelimiterFilterMode.Strict))
    plugin.usePlugin(NodeIdPlugin.create()) // 唯一ID标识插件（须最后添加）
    plugin.includeSourceSpans(2) // BLOCKS_AND_INLINES（增量定位必需，须最后添加）
    plugin.build()
}

@HybridComponentEntry
@Component
class LinkExposureThreshold0ComparePage {
    @State
    var mdStr: String = ""
    var scroller: Scroller = Scroller()
    var eventScroller: Scroller = Scroller()
    @State
    var markdownConfiguration: MarkdownConfiguration = MarkdownConfiguration.createEmpty()
    var markdownPlugin: Markdown = setAllPluginForLinkExposureThreshold0Compare()
    // 屏幕事件列表（最近50条）— 用 ObservedArrayList 触发 ForEach 响应式更新
    @State
    var exposureEvents: ObservedArrayList<ExposureLogItem> = ObservedArrayList<ExposureLogItem>()
    @State
    var debugEventCount: Int64 = 0
    var eventSeq: Int64 = 0

    protected override func aboutToAppear(): Unit {
        // 写死场景 callback_true_Threshold_0.0：曝光回调开启 + 阈值0.0（元素任一像素进入可视区即触发回调）
        markdownConfiguration.setElementExposureCallback(elementExposureCallback)
        markdownConfiguration.setExposureThreshold(0.0)
        // 直接写入 Registry，绕过 @Prop 对 @Observed 类深拷贝可能丢失 Option<Function> 的问题（对齐 link_exposure_page 写法）
        MarkdownLinkExposureRegistry.setExposureCallback(elementExposureCallback)
        MarkdownLinkExposureRegistry.setExposureThreshold(0.0)
        // 写死加载 rawfile 下的链接曝光对比用例数据源（全量加载）
        mdStr = loadRawfileText("ImageCompare/Link/Link_15.md")
    }

    protected override func aboutToDisappear(): Unit {
        // 兜底：桥接层卸载链 unloadFunc() 不传 id，宏生成的 removeHybridPage(id) 失效，
        // 页面实例永久留在 CJPageEntry.entries_ 进程级注册表。销毁时主动移除自己防整页对象图被钉住。
        CJPageEntry.getInstance().removeHybridPage(this.id())
        MarkdownLinkExposureRegistry.clear()
    }

    /**
     * 元素曝光回调：链接显示/消失时触发
     * 同时打hilog + push到屏幕事件列表（限最近50条）（对齐 link_exposure_page 写法）
     */
    func elementExposureCallback(event: MarkdownExposureEvent): Unit {
        let eventType = event.eventType
        let eventVisible = event.visible
        let eventData = event.data
        Hilog.error(1, "EXPOSURE-DEBUG", "elementExposureCallback type=${eventType} visible=${eventVisible} data=${eventData}")
        try {
            eventSeq = eventSeq + 1
            let item = ExposureLogItem(seq: eventSeq, visible: eventVisible, url: eventData)
            // 重新赋值确保 @State 触发更新（对齐 ArkTS reference: this.exposureEvents = next）
            let next = ObservedArrayList<ExposureLogItem>()
            let currentSize = exposureEvents.size
            for (i in 0..currentSize) {
                next.append(exposureEvents[i])
            }
            next.append(item)
            // 保留最近50条（删头部多余的）
            while (next.size > 50) {
                next.remove(0)
            }
            exposureEvents = next
            debugEventCount = debugEventCount + 1
            // 刷新后下一帧滚到底（spawn + sleep + launch 模式：sleep 在后台线程，launch 调度到 UI 线程）
            spawn {
                sleep(Duration.millisecond * 16)
                launch {
                    try {
                        eventScroller.scrollEdge(Edge.Bottom)
                    } catch (e: Exception) {
                    }
                }
            }
        } catch (e: Exception) {
            Hilog.error(1, "EXPOSURE-DEBUG", "elementExposureCallback EXCEPTION ${e.message}")
        }
    }

    public func build() {
        Column {
            Scroll(this.scroller) {
                Column {
                    MarkdownComponent(
                        output: mdStr,
                        isInputEnded: true, // 写死全量加载
                        incrementalAnalysis: false, // 写死全量解析
                        scroller: scroller,
                        markdownConfiguration: markdownConfiguration,
                        markdownPlugin: markdownPlugin
                    )
                }
                .width(100.percent)
                .padding(5.0)
                .backgroundColor(0xFFFFFFFF)
            }
            .scrollable(ScrollDirection.Vertical)
            .align(Alignment.Top)
            .layoutWeight(1)

            // 底部：屏幕实时曝光事件列表（对齐 link_exposure_page）
            Column {
                Text("曝光事件（count=" + debugEventCount.toString() + " 阈值0.0）")
                    .fontSize(12.0)
                    .fontColor(0xFF333333)
                    .width(100.percent)
                    .padding(top: 4.0, bottom: 4.0, left: 8.0)
                    .backgroundColor(0xFFEEEEEE)
                Scroll(eventScroller) {
                    Column {
                        ForEach(
                            exposureEvents,
                            itemGeneratorFunc: {
                                item: ExposureLogItem, _: Int64 =>
                                    Text("[" + item.seq.toString() + "] " + (if (item.visible) { "显示" } else { "消失" }) + " " + item.url)
                                        .fontSize(11.0)
                                        .fontColor(if (item.visible) { 0xFF2E7D32 } else { 0xFFC62828 })
                                        .width(100.percent)
                                        .padding(top: 2.0, bottom: 2.0, left: 8.0)
                                        .maxLines(1)
                                        .textOverflow(TextOverflow.Ellipsis)
                            },
                            keyGeneratorFunc: {
                                item: ExposureLogItem, _: Int64 => "${item.seq}-${item.visible}-${item.url}"
                            }
                        )
                    }
                }
                .width(100.percent)
                .layoutWeight(1)
                .scrollable(ScrollDirection.Vertical)
            }
            .width(100.percent)
            .height(180.0)
            .backgroundColor(0xFFFAFAFA)
        }
        .width(100.percent)
        .layoutWeight(1)
        .backgroundColor(0xFFEAEAEA)
        .justifyContent(FlexAlign.Start)
    }
}
