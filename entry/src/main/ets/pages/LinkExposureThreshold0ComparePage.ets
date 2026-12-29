import { titleComponent } from '../component/BaseComponent'
import {
  CJMarkdown,
  DelimiterFilterMode,
  MarkdownConfiguration,
  MarkdownExposureEvent,
  MarkdownPlugin
} from '@cangjie-tpc/markdown_arkui'
import { getFileContextStr } from '../utils/FileUtils'
import hilog from '@ohos.hilog'

/**
 * 屏幕曝光事件列表项（ArkTS要求named interface）
 */
interface ExposureLogItem {
  seq: number // 序号
  visible: boolean // true=显示 false=消失
  url: string // 链接url
}

/**
 * 链接曝光对比用例（写死配置）：场景 callback_true_Threshold_0.0
 * 对齐仓颉侧 link_exposure_threshold0_compare_page.cj：
 * - 数据源写死 ImageCompare/Link/Link_15.md（表格内嵌套链接）
 * - 曝光回调开启 + 阈值0.0（元素任一像素进入可视区即触发回调）
 * - 插件链写死全量插件（对齐 common_setPlugin.setAllPlugin）
 * 底部实时显示曝光事件（显示=绿/消失=红），同时同步 hilog 输出
 */
@Entry
@Component
struct LinkExposureThreshold0ComparePage {
  // ---------- 通用
  scroller: Scroller = new Scroller() // 滑动控制器
  markdownScroller: Scroller = new Scroller() // Markdown的控制器
  eventScroller: Scroller = new Scroller() // 屏幕事件列表控制器
  @StorageProp('safeTop') // 顶部导航栏高度
  safeTop: number = 0
  @State // markdown文本
  content: string = ""
  @State // markdown配置
  markdownConfiguration: MarkdownConfiguration = new MarkdownConfiguration()
  @State // markdown插件
  markdownPlugin: MarkdownPlugin = new MarkdownPlugin()
  // ---------- 屏幕事件列表（最近50条）
  @State
  exposureEvents: ExposureLogItem[] = []
  private eventSeq: number = 0

  aboutToAppear(): void {
    // 写死加载 rawfile 下的链接曝光对比用例数据源（全量加载）
    this.content = getFileContextStr("ImageCompare/Link/Link_15.md")
    this.markdownPlugin = this.setAllPluginForCompare()
    // 写死场景 callback_true_Threshold_0.0：曝光回调开启 + 阈值0.0（元素任一像素进入可视区即触发回调）
    this.markdownConfiguration.setElementExposureCallback(this.elementExposureCallBack.bind(this))
    this.markdownConfiguration.setExposureThreshold(0.0)
  }

  build() {
    Column() {
      titleComponent(
        "链接曝光Threshold0对比页面(写死配置)",
        0xFF317AFF,
        true,
        this.safeTop
      )
      // 主体：Markdown渲染区
      Scroll(this.scroller) {
        Column() {
          CJMarkdown({
            content: this.content,
            scroller: this.markdownScroller,
            config: this.markdownConfiguration,
            plugin: this.markdownPlugin
          })
        }
        .width('100%') // 对齐仓颉对比页内层Column width(100.percent)
        .padding(5) // 对齐仓颉对比页内层Column padding(5.0)：内容区两侧各收窄5，换行位置一致
        .backgroundColor(0xFFFFFFFF) // 对齐仓颉对比页内层白色背景
      }
      .align(Alignment.TopStart)
      .layoutWeight(1)

      // 底部：屏幕实时曝光事件列表（对齐仓颉对比页）
      Column() {
        Text(`曝光事件（count=${this.exposureEvents.length} 阈值0.0）`)
          .fontSize(12)
          .fontColor(0xFF333333)
          .width('100%')
          .padding({ left: 8, top: 4, bottom: 4 })
          .backgroundColor(0xFFEEEEEE)
        List({ scroller: this.eventScroller }) {
          ForEach(this.exposureEvents, (item: ExposureLogItem) => {
            ListItem() {
              Text(`[${item.seq}] ${item.visible ? '显示' : '消失'} ${item.url}`)
                .fontSize(11)
                .fontColor(item.visible ? 0xFF2E7D32 : 0xFFC62828)
                .width('100%')
                .padding({ left: 8, top: 2, bottom: 2 })
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
          }, (item: ExposureLogItem) => `${item.seq}-${item.visible}-${item.url}`)
        }
        .width('100%')
        .layoutWeight(1)
      }
      .width('100%')
      .height(180)
      .backgroundColor(0xFFFAFAFA)
    }
    .alignItems(HorizontalAlign.Center)
    .backgroundColor(0xFFEAEAEA) // 对齐仓颉对比页外层灰色背景
  }

  /*
   * 全量插件配置（对齐 ImageCompare 用例 common_setPlugin.setAllPlugin）
   */
  setAllPluginForCompare(): MarkdownPlugin {
    let plugin: MarkdownPlugin = new MarkdownPlugin()
    plugin.setIsBlockAudioPlugin(true) // 音频插件
    plugin.setIsBlockVideoPlugin(true) // 视频插件
    plugin.setIsCodeListPlugin(true) // 代码块列表插件
    plugin.setIsFootnotePlugin(true) // 脚注插件
    plugin.setIsHtmlPlugin(true) // HTML插件
    plugin.setIsTocPlugin(true) // TOC插件
    plugin.setIsTablePlugin(true) // 表格插件
    plugin.setIsTaskListPlugin(true) // 任务列表插件
    plugin.setIsStrikethroughPlugin(true) // 删除线插件
    plugin.setIsLinkifyPlugin(true) // 自动链接插件（自定义正则默认空，对齐LinkifyPlugin.create([])）
    plugin.setIsLinkViewPlugin(true) // 链接单独块解析插件
    plugin.setIsLatexMathPlugin(true) // 数学公式插件
    plugin.setIsImageCollectPlugin(true) // 图片视频url集合列表插件
    plugin.setIsImageStylePlugin(true) // 图片样式插件
    plugin.setIsImageSlidePlugin(true) // 图片banner插件
    plugin.setIsImageTextMixPlugin(true) // 图文不混排插件
    plugin.setIsDescListPlugin(true) // 描述列表插件
    plugin.setIsHeadIDPlugin(true) // 标题ID插件
    plugin.setIsSupPlugin(true) // 上标插件
    plugin.setIsSubPlugin(true) // 下标插件
    plugin.setIsEmojiPlugin(true, false) // emoji插件（对齐仓颉EmojiPlugin.create()默认非精简数据）
    plugin.setIsHighlightPlugin(true) // 高亮解析插件
    plugin.setIsWhitelistPlugin(DelimiterFilterMode.Strict) // 白名单宽松分隔符插件（对齐DelimiterFilterMode.Strict）
    // NodeId插件与includeSourceSpans=2为ArkTS侧默认开启，无开关
    return plugin
  }

  /**
   * 元素曝光回调：链接显示/消失时触发
   * 同时打hilog + push到屏幕事件列表（限最近50条）
   */
  elementExposureCallBack(event: MarkdownExposureEvent): void {
    hilog.error(1, "EXPOSURE-DEBUG", `elementExposureCallback type:${event.eventType} visible:${event.visible} data:${event.data}`)
    const item: ExposureLogItem = {
      seq: ++this.eventSeq,
      visible: event.visible,
      url: event.data
    }
    // 拼接 + 限最近50条（重新赋值确保@State触发更新）
    let next: ExposureLogItem[] = this.exposureEvents.concat([item])
    if (next.length > 50) {
      // 保留最近50条（删头部多余的）
      next = next.slice(next.length - 50)
    }
    this.exposureEvents = next
    // 刷新后下一帧滚到底
    setTimeout(() => {
      try {
        this.eventScroller.scrollEdge(Edge.Bottom)
      } catch (e) {
      }
    }, 0)
  }
}
