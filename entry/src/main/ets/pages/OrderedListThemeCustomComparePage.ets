import { titleComponent } from '../component/BaseComponent'
import { CJMarkdown,
  MarkdownConfiguration,
  MarkdownPlugin,
  MarkdownTheme} from '@cangjie-tpc/markdown_arkui'
import { getFileContextStr } from '../utils/FileUtils'

/*
 * MarkdownTheme_custom对应的配置: 走MarkdownTheme旧API属性设置有序列表参数
 * 对齐仓颉用例 setCustomOrderedListByMarkdownTheme + setTaskListPluginInOrderedList(true) + OList_10.md
 */
@Entry
@Component
struct OrderedListThemeCustomComparePage {
  // ---------- 通用
  scroller: Scroller = new Scroller() // 滑动控制器
  markdownScroller: Scroller = new Scroller() // Markdown的控制器
  @StorageProp('safeTop') // 顶部导航栏高度
  safeTop: number = 0
  @State // markdown文本
  content: string = ""
  @State // markdown配置
  markdownConfiguration: MarkdownConfiguration = new MarkdownConfiguration()
  @State // markdown插件
  markdownPlugin: MarkdownPlugin = new MarkdownPlugin()

  aboutToAppear(): void {
    // 写死加载 rawfile 下的有序列表主题自定义对比用例（全量加载）
    this.content = getFileContextStr("ImageCompare/OrderedList/OList_10.md")
    this.markdownPlugin = this.setTaskListPluginInOrderedList(true)
    this.markdownConfiguration = this.setCustomOrderedListByMarkdownTheme()
  }

  build() {
    Column() {
      titleComponent(
        "有序列表主题自定义对比页面(写死配置)",
        0xFF317AFF,
        true,
        this.safeTop
      )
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
    }
    .alignItems(HorizontalAlign.Center)
    .backgroundColor(0xFFEAEAEA) // 对齐仓颉对比页外层灰色背景
  }

  /*
   * MarkdownTheme_custom对应的配置: 走MarkdownTheme旧API属性设置有序列表参数
   */
  setCustomOrderedListByMarkdownTheme(): MarkdownConfiguration {
    let theme = new MarkdownTheme()
    theme.setBlockLeftMargin(30) // 块级左间距
    theme.setBlockRightMargin(30) // 块级右间距
    theme.setBlockOrderedAndBulletTopAndBottomMargins(30) // 有序/无序列表项上下间距
    theme.setOrderedListItemPrefixBold(true) // 有序列表前缀加粗
    theme.setOrderedListItemColor(Color.Green) // 有序列表前缀颜色: Green
    theme.setOrderedListItemSize(32) // 有序列表前缀文本大小
    theme.setOrderedListItemLineHeight(48) // 有序列表前缀文本行高
    let config = new MarkdownConfiguration()
    config.setMarkdownTheme(theme)
    return config
  }

  /*
   * TaskList plugin default configuration
   * 对齐仓颉 setTaskListPluginInOrderedList(true) 插件清单
   */
  setTaskListPluginInOrderedList(isTaskListPlugin: boolean): MarkdownPlugin {
    let plugin: MarkdownPlugin = new MarkdownPlugin()
    plugin.setIsHtmlPlugin(true) // Html插件
    if (isTaskListPlugin) {
      plugin.setIsTaskListPlugin(true) // 任务列表插件
    }
    plugin.setIsTocPlugin(true) // TOC插件
    plugin.setIsStrikethroughPlugin(true) // 删除线插件
    plugin.setIsTablePlugin(true) // 表格插件
    plugin.setIsLatexMathPlugin(true) // 数学公式插件
    plugin.setIsBlockAudioPlugin(true) // 音频插件
    plugin.setIsBlockVideoPlugin(true) // 视频插件
    plugin.setIsCodeListPlugin(true) // 代码块列表
    plugin.setIsLinkViewPlugin(true) // 链接单独块解析插件
    plugin.setIsLinkifyPlugin(true) // 自动链接插件
    plugin.setIsFootnotePlugin(true) // 脚注插件
    plugin.setIsImageCollectPlugin(true) // 图片视频url集合列表插件
    plugin.setIsImageStylePlugin(true) // 图片样式插件
    plugin.setIsImageSlidePlugin(true) // 图片banner插件
    plugin.setIsImageTextMixPlugin(true) // 图文不混排插件
    plugin.setIsDescListPlugin(true) // 描述列表插件
    plugin.setIsHeadIDPlugin(true) // 标题ID插件
    plugin.setIsSupPlugin(true) // 上标插件
    plugin.setIsSubPlugin(true) // 下标插件
    plugin.setIsEmojiPlugin(true, true) // emoji插件
    // NodeId插件与includeSourceSpans=2为ArkTS侧默认开启，无开关
    return plugin
  }
}
