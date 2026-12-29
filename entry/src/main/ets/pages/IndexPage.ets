import { itemListComponent, titleComponent } from '../component/BaseComponent'
import { font } from '@kit.ArkUI'

@Entry
@Component
struct IndexPage {
  /**
   * 滑动控制器
   */
  scroller: Scroller = new Scroller()
  /**
   * 顶部导航栏高度
   */
  @StorageProp('safeTop') safeTop: number = 0

  aboutToAppear(): void {
    font.registerFont({
      "familyName": "Hei",
      "familySrc": "font/myfont.ttf"
    })
  }

  build() {
    Column() {
      titleComponent(
        "Markdown测试用例",
        0xFFFF0000,
        false,
        this.safeTop
      )
      Scroll(this.scroller) {
        List() {
          ListItem() {
            itemListComponent(
              "示例",
              0xFFFF0000,
              "pages/Index"
            )
          }

          ListItem() {
            itemListComponent(
              "0、演示样例",
              0xFFFF0000,
              "pages/DemoPage"
            )
          }

          ListItem() {
            itemListComponent(
              "1、标题",
              0xFFFF0000,
              "pages/TitlePage"
            )
          }

          ListItem() {
            itemListComponent(
              "2、段落",
              0xFFFF0000,
              "pages/ParagraphPage"
            )
          }

          ListItem() {
            itemListComponent(
              "3、分割线",
              0xFFFF0000,
              "pages/ThematicPage"
            )
          }

          ListItem() {
            itemListComponent(
              "4、软换行",
              0xFFFF0000,
              "pages/LineBreakPage"
            )
          }

          ListItem() {
            itemListComponent(
              "5、数学公式",
              0xFFFF0000,
              "pages/LatexMathPage"
            )
          }

          ListItem() {
            itemListComponent(
              "6、表格",
              0xFFFF0000,
              "pages/TablePage"
            )
          }

          ListItem() {
            itemListComponent(
              "7、链接",
              0xFFFF0000,
              "pages/LinkPage"
            )
          }

          ListItem() {
            itemListComponent(
              "8、块引用",
              0xFFFF0000,
              "pages/QuotePage"
            )
          }

          ListItem() {
            itemListComponent(
              "9、有序列表",
              0xFFFF0000,
              "pages/OrderedListPage"
            )
          }
          ListItem() {
            itemListComponent(
              "10、无序列表",
              0xFFFF0000,
              "pages/UnorderedListPage"
            )
          }
          ListItem() {
            itemListComponent(
              "11、任务列表",
              0xFFFF0000,
              "pages/TaskListPage"
            )
          }

          ListItem() {
            itemListComponent(
              "12、内联代码",
              0xFFFF0000,
              "pages/CodeLinePage"
            )
          }

          ListItem() {
            itemListComponent(
              "13、代码块",
              0xFFFF0000,
              "pages/CodeBlockPage"
            )
          }

          ListItem() {
            itemListComponent(
              "14、组合代码块",
              0xFFFF0000,
              "pages/CodeListPage"
            )
          }

          ListItem() {
            itemListComponent(
              "15、单独代码块",
              0xFFFF0000,
              "pages/CodeSeparatePage"
            )
          }

          ListItem() {
            itemListComponent(
              "16、音频",
              0xFFFF0000,
              "pages/AudioPage"
            )
          }

          ListItem() {
            itemListComponent(
              "17、视频",
              0xFFFF0000,
              "pages/VideoPage"
            )
          }

          ListItem() {
            itemListComponent(
              "18、图片",
              0xFFFF0000,
              "pages/ImagePage"
            )
          }

          ListItem() {
            itemListComponent(
              "19、加粗",
              0xFFFF0000,
              "pages/BoldPage"
            )
          }

          ListItem() {
            itemListComponent(
              "20、斜体",
              0xFFFF0000,
              "pages/ItalicPage"
            )
          }

          ListItem() {
            itemListComponent(
              "21、删除线",
              0xFFFF0000,
              "pages/StrikethroughPage"
            )
          }

          ListItem() {
            itemListComponent(
              "22、图片style",
              0xFFFF0000,
              "pages/ImageStylePage"
            )
          }

          ListItem() {
            itemListComponent(
              "23、Toc目录",
              0xFFFF0000,
              "pages/TocPage"
            )
          }

          ListItem() {
            itemListComponent(
              "24、脚注",
              0xFFFF0000,
              "pages/FootnotePage"
            )
          }

          ListItem() {
            itemListComponent(
              "25、定义列表",
              0xFFFF0000,
              "pages/DescListPage"
            )
          }

          ListItem() {
            itemListComponent(
              "26、标题ID",
              0xFFFF0000,
              "pages/HeadIDPage"
            )
          }

          ListItem() {
            itemListComponent(
              "27、HTML",
              0xFFFF0000,
              "pages/HTMLPage"
            )
          }

          ListItem() {
            itemListComponent(
              "28、下标",
              0xFFFF0000,
              "pages/SubPage"
            )
          }

          ListItem() {
            itemListComponent(
              "29、上标",
              0xFFFF0000,
              "pages/SupPage"
            )
          }

          ListItem() {
            itemListComponent(
              "30、Emoji",
              0xFFFF0000,
              "pages/EmojiPage"
            )
          }

          ListItem() {
            itemListComponent(
              "31、Banner",
              0xFFFF0000,
              "pages/BannerPage"
            )
          }
          ListItem() {
            itemListComponent(
              "32、高亮文本",
              0xFFFF0000,
              "pages/HighlightPage"
            )
          }

          ListItem() {
            itemListComponent(
              "33、综合",
              0xFFFF0000,
              "pages/AllPage"
            )
          }
          ListItem() {
            itemListComponent(
              "34、超大数据",
              0xFFFF0000,
              "pages/BigDataPage"
            )
          }
          ListItem() {
            itemListComponent(
              "35、自定义card",
              0xFFFF0000,
              "pages/CustomCardPage"
            )
          }

          ListItem() {
            itemListComponent(
              "36、全文复制能力",
              0xFFFF0000,
              "pages/AllPageCopyPage"
            )
          }

          ListItem() {
            itemListComponent(
              "37、链接曝光功能",
              0xFFFF0000,
              "pages/LinkExposurePage"
            )
          }

          ListItem() {
            itemListComponent(
              "38、AI聊天懒加载",
              0xFFFF0000,
              "pages/AIChatPage"
            )
          }

          ListItem() {
            itemListComponent(
              "39、文本全量切换",
              0xFFFF0000,
              "pages/SwitchDataPage"
            )
          }

          ListItem() {
            itemListComponent(
              "40、SDUI卡片接入",
              0xFFFF0000,
              "pages/SduiCardPage"
            )
          }

          ListItem() {
            itemListComponent(
              "41、Setext标题开关",
              0xFFFF0000,
              "pages/SetextPage"
            )
          }

          ListItem() {
            itemListComponent(
              "1、视频对比(写死配置)",
              0xFFFF9800,
              "pages/VideoComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "2、有序列表对比(写死配置)",
              0xFFFF9800,
              "pages/OrderedListComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "3、链接图片化对比(写死配置)",
              0xFFFF9800,
              "pages/LinkComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "4、行内图片对比(写死配置)",
              0xFFFF9800,
              "pages/ImageInLineComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "5、Banner对比(写死配置)",
              0xFFFF9800,
              "pages/BannerComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "6、HTML对比(不加载HtmlPlugin)",
              0xFFFF9800,
              "pages/HTMLComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "7、围栏代码无高亮对比(写死配置)",
              0xFFFF9800,
              "pages/CodeBlockFencedNotSyntaxHighlightComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "8、ImageTheme自定义对比(写死配置)",
              0xFFFF9800,
              "pages/ImageThemeCustomSelfComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "9、ImageTheme自定义对比-本地相对路径(写死配置)",
              0xFFFF9800,
              "pages/ImageThemeCustomSelfImage06ComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "10、链接图片主题自定义对比(写死配置)",
              0xFFFF9800,
              "pages/LinkThemeCustomComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "11、链接默认主题对比(写死配置)",
              0xFFFF9800,
              "pages/LinkThemeDefaultComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "12、有序列表TaskList对比(写死配置)",
              0xFFFF9800,
              "pages/OrderedListTaskListComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "13、数学公式主题自定义对比(写死配置)",
              0xFFFF9800,
              "pages/LatexMathComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "14、图片网络图默认主题对比(写死配置)",
              0xFFFF9800,
              "pages/ImageStyleNetComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "15、ImageTheme自定义对比-全属性生效(写死配置)",
              0xFFFF9800,
              "pages/ImageThemeCustomAllComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "16、脚注主题自定义对比(写死配置)",
              0xFFFF9800,
              "pages/FootnoteThemeCustomAllComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "17、BlockQuote主题自定义对比(写死配置)",
              0xFFFF9800,
              "pages/BlockQuoteThemeCustomSelfComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "18、表格默认主题对比(MarkdownTheme_default)",
              0xFFFF9800,
              "pages/TableDefaultComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "19、段落主题自定义对比(写死配置)",
              0xFFFF9800,
              "pages/ParagraphThemeCustomAllComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "20、视频默认主题对比(MarkdownTheme_default)",
              0xFFFF9800,
              "pages/VideoDefaultComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "21、表格主题自定义对比(写死配置)",
              0xFFFF9800,
              "pages/TableThemeCustomComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "22、图片对比-不加载ImageCollectPlugin(写死配置)",
              0xFFFF9800,
              "pages/NotLoadImageCollectComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "23、有序列表主题自定义对比(写死配置)",
              0xFFFF9800,
              "pages/OrderedListThemeCustomComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "24、ImageTheme自定义对比-全属性生效-本地相对路径(写死配置)",
              0xFFFF9800,
              "pages/ImageThemeCustomAllImage06ComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "25、视频VideoTheme默认对比(VideoTheme_default)",
              0xFFFF9800,
              "pages/VideoThemeDefaultComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "26、表格主题自定义对比-混合表格(写死配置)",
              0xFFFF9800,
              "pages/TableThemeCustom08ComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "27、表格主题自定义对比-TableTheme对象-混合表格(写死配置)",
              0xFFFF9800,
              "pages/TableThemeCustomSelfComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "28、ImageTheme自定义对比-全属性生效-网络图片多style(写死配置)",
              0xFFFF9800,
              "pages/ImageThemeCustomAllNet12ComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "29、围栏代码有高亮对比(写死配置)",
              0xFFFF9800,
              "pages/CodeBlockFencedSyntaxHighlightComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "30、链接图片主题非法参数对比(写死配置)",
              0xFFFF9800,
              "pages/LinkThemeIllegalComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "31、HTML行内标签对比(加载HtmlPlugin)",
              0xFFFF9800,
              "pages/HTMLInlineComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "32、组合代码块对比(写死配置)",
              0xFFFF9800,
              "pages/CodeListComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "33、链接曝光Threshold0对比(写死配置)",
              0xFFFF9800,
              "pages/LinkExposureThreshold0ComparePage"
            )
          }

          ListItem() {
            itemListComponent(
              "【已废弃接口】",
              0xFFFF0000,
              "pages/deprecated/DeprecatedIndexPage"
            )
          }
        }
        // 设置ListItem在List交叉轴方向的布局方式
        .alignListItem(ListItemAlign.Center)
      }
      // 内边距
      .padding({ bottom: 100 })
      // 设置滚动方法
      .scrollable(ScrollDirection.Vertical)
    }
  }
}