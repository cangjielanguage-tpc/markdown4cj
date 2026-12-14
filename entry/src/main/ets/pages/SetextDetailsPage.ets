import { CJMarkdown,
  MarkdownConfiguration, MarkdownPlugin,
  MarkdownTheme } from '@cangjie-tpc/markdown_arkui'
import { titleComponent } from '../component/BaseComponent'
import { router } from '@kit.ArkUI'
import { getFileContextStr } from '../utils/FileUtils'
import { SetextData } from '../model/SetextData'
import { ConfigurationConstant } from '@kit.AbilityKit'

/**
 * Setext标题开关测试详情页
 *
 * 1. setext启用（true，默认）：`标题文本\n===` 渲染为一级标题、`标题文本\n---` 渲染为二级标题
 * 2. setext关闭（false）：下划线文本渲染为段落，`---` 下划线行渲染为分隔线
 * 3. ATX标题（#开头）不受开关影响
 */
@Entry
@Component
struct SetextDetailsPage {
  // ---------- 通用
  scroller: Scroller = new Scroller() // 滑动控制器
  markdownScroller: Scroller = new Scroller() // Markdown的控制器
  @StorageProp('safeTop') // 顶部导航栏高度
  safeTop: number = 0
  @StorageProp('currentColorMode') // 深浅色模式
  @Watch('onColorModeChanged') // 系统深浅色切换：重建markdown主题并重新下发
  currentColorMode: ConfigurationConstant.ColorMode = ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT
  @State // markdown文本
  content: string = ""
  @State // markdown配置
  markdownConfiguration: MarkdownConfiguration = new MarkdownConfiguration()
  @State // markdown主题
  markdownTheme: MarkdownTheme = new MarkdownTheme()
  @State // markdown插件
  markdownPlugin: MarkdownPlugin = new MarkdownPlugin()
  @State // setext开关（router入参快照，提示条与插件共用同一来源）
  isSetextEnabled: boolean = true

  aboutToAppear(): void {
    let setextData: SetextData = router.getParams() as SetextData
    this.isSetextEnabled = setextData._isSetextEnabled
    this.content = getFileContextStr(setextData._pagePath)

    this.markdownPlugin = this.setPlugin()
    this.markdownTheme = this.setMarkdownTheme()
    this.markdownConfiguration = new MarkdownConfiguration()
    this.markdownConfiguration.setMarkdownTheme(this.markdownTheme)
  }

  build() {
    Column() {
      titleComponent(
        "Setext标题开关测试",
        0xFF317AFF,
        true,
        this.safeTop
      )
      // setext当前模式提示条：与插件配置同源，进页即可对照渲染结果
      Text(this.isSetextEnabled
        ? '当前模式：setext已启用（下划线文本 → 标题）'
        : '当前模式：setext已关闭（下划线文本 → 段落，---下划线行 → 分隔线）')
        .fontSize(13)
        .fontColor(this.isSetextEnabled ? '#FF166534' : '#FFB45309')
        .backgroundColor(this.isSetextEnabled ? '#FFDCFCE7' : '#FFFEF3C7')
        .padding({ left: 12, right: 12, top: 6, bottom: 6 })
        .borderRadius(6)
        .margin({ top: 8, bottom: 4 })
      Scroll(this.scroller) {
        Column() {
          CJMarkdown({
            content: this.content,
            scroller: this.markdownScroller,
            config: this.markdownConfiguration,
            plugin: this.markdownPlugin
          })
        }
      }
      .align(Alignment.TopStart)
      .layoutWeight(1)
    }
    .alignItems(HorizontalAlign.Center)
  }

  // 系统深浅色切换：重建markdown主题并重新下发（CJMarkdown onConfigChanged 同步 renderTheme，按代次分类刷新）
  onColorModeChanged(): void {
    this.markdownTheme = this.setMarkdownTheme()
    this.markdownConfiguration.setMarkdownTheme(this.markdownTheme)
  }

  setMarkdownTheme(): MarkdownTheme {
    let theme = new MarkdownTheme()
    if (this.currentColorMode === ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT) {
      theme.setDefaultTheme()
    } else {
      theme.setDarculaTheme()
    }
    return theme
  }

  setPlugin(): MarkdownPlugin {
    let plugin: MarkdownPlugin = new MarkdownPlugin()
    // setext标题解析开关（v2.0.4解析库新增）：true=下划线文本渲染为标题（默认行为）；false=下划线文本变段落
    plugin.setIsSetextEnabled(this.isSetextEnabled)
    return plugin
  }
}
