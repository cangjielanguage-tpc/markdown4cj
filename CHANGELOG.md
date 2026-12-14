# 2.0.0

1. deveco版本从5.1.1升级到6.1.1，互操作模块重构
2. 新增段落高亮功能（MarkdownHighlightParagraph），支持段落背景色、选中段落高亮、取消高亮等接口
3. 新增元素曝光回调（setElementExposureCallback）与曝光可见阈值（setExposureThreshold）接口，新增MarkdownExposureEvent曝光事件对象
4. 新增表格标题吸顶（setTableStickyHeader）与滚动控制接口（MarkdownScrollController）
5. 新增自定义卡片插件（BlockCustomCardPlugin），支持块级图片/块级链接条件自定义
6. 新增白名单宽松分隔符插件（WhitelistLooseDelimiterPlugin）
7. 新增块级图片/行内图片/行内链接自定义回调（setIsBlockImageCustom/setIsInLineImageCustom/setIsInLineLinkCustom）
8. 新增自定义长按回调（setCustomLongPressCallback）与表格复制回调（setTableCopyCallback）接口
9. 新增标题段落加载动画开关与时长设置接口
10. 新增MarkdownTheme全部子主题样式获取接口（getGlobalTheme/getParagraphTheme/getTableTheme等27个）
11. HeadingTheme 边距/内边距接口更名：setMarginForAllHeading→setMarginForAllHeadingEachLevel、setPaddingForAllHeading→setPaddingForAllHeadingEachLevel、setMarginForEachHeading→setMarginForEachHeadingDetail、setPaddingForEachHeading→setPaddingForEachHeadingDetail
12. AudioTheme 圆角接口更名：setAudioRadius→setAudioBorderRadius
13. MarkdownTheme 废弃接口清理：删除 setEnableParseThrottle/setParseThrottleMs，setTableScrollBarShow 参数由 BarState 改为 Bool
14. 删除stdx直接依赖，三方库默认通过动态链接方式随har包提供
15. 新增markdown_parser v1.0.1-markdown-parser git依赖；har包内核心库依赖同步升级（commonmark4cj v1.1.4-alpha.01、formula v2.0.0、codeformat v1.0.7）
16. 新增setext标题解析开关接口（MarkdownConfiguration新增setextEnabled配置与setSetextEnabled接口），false时关闭setext标题解析、仅解析ATX(#)标题，该开关在组件创建时生效
17. 底层依赖升级：@cangjie-tpc/markdown 预编译har升级至v2.0.1，markdown_parser升级至v1.0.2-markdown-parser，har包内新增mhchem化学公式库
18. 底层性能优化：MarkdownConfiguration由@Prop深拷贝改为引用共享、互操作类缓存、高度估算异步化
19. 底层问题修复：全量/流式加载切换文件闪退与内容串台、表格单元格内数学公式/图片超宽被裁剪、块级图片占位图渲染不一致、行内数学公式显示尺寸收敛不同步、imageStyle链路（增量就地分发/替换图宽高/边界越界）、链接图片化嵌套节点文本重复、图片异步链路崩溃与位图泄漏、链接曝光上报顺序与阈值处理、流式增量任务列表行内公式渲染残留、setOrderedListItemPrefixBold设置false不生效
20. 预编译har下载脚本更名为pre_har_install.mjs，下载源升级至v2.0.1并更新SHA256锁定
21. 构建配置pickFirsts新增libcangjie-runtime.so/libohos.ark_interop.so/libformula.mhchem.so，解决v2.0.1 har内置库与本地构建产物同名冲突（00306049）

# 1.4.1

1. deveco版本从5.1.1升级到6.1.1

# 1.4.0

1. 重构markdown样式接口
2. 新增MarkdownThemeAudio
3. 新增MarkdownThemeBanner
4. 新增MarkdownThemeBlockQuote
5. 新增MarkdownThemeBold
6. 新增MarkdownThemeBulletList
7. 新增MarkdownThemeCodeBlock
8. 新增MarkdownThemeDefinitionList
9. 新增MarkdownThemeDivider
10. 新增MarkdownThemeFootnoteDef
11. 新增MarkdownThemeFootnoteRef
12. 新增MarkdownThemeGlobal
13. 新增MarkdownThemeHeading
14. 新增MarkdownThemeHtmlUnderline
15. 新增MarkdownThemeImage
16. 新增MarkdownThemeInlineCode
17. 新增MarkdownThemeItalic
18. 新增MarkdownThemeLatexMath
19. 新增MarkdownThemeLink
20. 新增MarkdownThemeOrderedList
21. 新增MarkdownThemeParagraph
22. 新增MarkdownThemeStrikethrough
23. 新增MarkdownThemeSub
24. 新增MarkdownThemeSup
25. 新增MarkdownThemeTable
26. 新增MarkdownThemeVideo
27. MarkdownTheme 中的接口 setLinkBackGroupColor(linkBackGroupColor: number): void 替换成 setLinkBackgroundColor(linkBackgroundColor: number): void
28. MarkdownTheme 中的接口 setLinkCircleImageBackGroupColor(linkCircleImageBackGroupColor: number): void 替换成 setLinkCircleImageBackgroundColor(linkCircleImageBackgroundColor: number): void
29. MarkdownTheme 中的接口 setLinkCircleImageButtonBackGroupColor(linkCircleImageButtonBackGroupColor: number): void 替换成 setLinkCircleImageButtonBackgroundColor(linkCircleImageButtonBackgroundColor: number): void
30. MarkdownTheme 中的接口 setLinkRectImageBackGroupColor(linkRectImageBackGroupColor: number): void 替换成 setLinkRectImageBackgroundColor(linkRectImageBackgroundColor: number): void
31. MarkdownTheme 中的接口 setLinkRectImageButtonBackGroupColor(linkRectImageButtonBackGroupColor: number): void 替换成 setLinkRectImageButtonBackgroundColor(linkRectImageButtonBackgroundColor: number): void
32. MarkdownTheme 中的接口 setLinkRectToolImageBackGroupColor(linkRectToolImageBackGroupColor: number): void 替换成 setLinkRectToolImageBackgroundColor(linkRectToolImageBackgroundColor: number): void
33. MarkdownTheme 中的接口 setLinkRectToolImageButtonBackGroupColor(linkRectToolImageButtonBackGroupColor: number): void 替换成 setLinkRectToolImageButtonBackgroundColor(linkRectToolImageButtonBackgroundColor: number): void
34. MarkdownTheme 中的接口 setBlockQuoteBackGroupColor(blockQuoteBackGroupColor: number): void 替换成 setBlockQuoteBackgroundColor(blockQuoteBackgroundColor: number): void
35. MarkdownTheme 中的接口 setCodeListTitleSelectBackGroupColor(codeListTitleSelectBackGroupColor: number): void 替换成 setCodeListTitleSelectBackgroundColor(codeListTitleSelectBackgroundColor: number): void
36. MarkdownTheme 中的接口 setCodeListTitleUnSelectBackGroupColor(codeListTitleUnSelectBackGroupColor: number): void 替换成 setCodeListTitleUnSelectBackgroundColor(codeListTitleUnSelectBackgroundColor: number): void
37. MarkdownTheme 中的接口 setLatexMathBackGroupColor(latexMathBackGroupColor: number): void 替换成 setLatexMathBackgroundColor(latexMathBackgroundColor: number): void
38. MarkdownTheme 中的接口 setVideoReleaseTexColor(videoReleaseTexColor: number): void 替换成 setVideoReleaseTextColor(videoReleaseTextColor: number): void
39. MarkdownTheme 中的接口 setVideoDownloadTexColor(videoDownloadTexColor: number): void 替换成 setVideoDownloadTextColor(videoDownloadTextColor: number): void
40. MarkdownTheme 中的接口 setImageDownloadTexColor(imageDownloadTexColor: number): void 替换成 setImageDownloadTextColor(imageDownloadTextColor: number): void
41. MarkdownTheme 中的接口 setVideoReleaseTexSize(videoReleaseTexSize: number): void 替换成 setVideoReleaseTextSize(videoReleaseTextSize: number): void
42. MarkdownTheme 中的接口 setVideoDownloadTexSize(videoDownloadTexSize: number): void 替换成 setVideoDownloadTextSize(videoDownloadTextSize: number): void
43. MarkdownTheme 中的接口 setImageDownloadTexSize(imageDownloadTexSize: number): void 替换成 setImageDownloadTextSize(imageDownloadTextSize: number): void

# 1.3.7

1. 新增代码块格式化配置选项，包括是否启用制表符和设置默认缩进空格数量接口
2. 新增markdown是否允许整体滚动接口
3. 修复全量切换markdown文本显示异常
4. 修复表格图片显示异常
5. 修复图片替换接口替换之后的图片宽高显示异常
6. 修复互操作接口封装异常

# 1.3.6

1. 优化数据结构
2. 新增增量解析
3. 懒加载优化
4. 新增markdown列表控制器
5. 修复HTML不支持标签过滤
6. 支持传递ArkUI卡片布局
7. 支持自定义正则实现自定义自动链接
8. 新增图片下载按钮功能
9. 新增视频下载按钮和发布按钮功能
10. 新增图片最大高度设置接口
11. 新增图片最大宽度设置接口
12. 新增图片边框宽度和边框颜色设置接口
13. 新增表格标题文本颜色设置接口
14. 新增表格标题文本大小设置接口
15. 新增表格内容文本颜色设置接口
16. 新增表格内容文本大小设置接口
17. 新增表格滚动条显示隐藏和滚动条颜色设置
18. 新增表格标题文本行高设置
19. 新增表格内容文本行高设置接口
20. 新增标题H1-H6文本大小设置接口
21. 新增标题H1-H6文本颜色设置接口
22. 新增标题H1-H2下划线颜色设置接口
23. 新增链接行高设置接口
24. 新增下划线和删除线样式设置接口
25. 删除设置内联代码是否是图片显示接口
26. 删除设置图片格式内联代码文本左右边距接口
27. 删除设置图片格式内联代码文本高度接口

# 1.3.5

1. 支持不使用cangjie组件，使用ArkTS的Text组件显示内容
2. 支持用户自定义ArkTS组件显示

# 1.3.4

1. 修复偶现数组越界
2. 修复标题中包含音频视频闪退
3. aboutToReuse和aboutToRecycle适配
4. 新增HTML语法Span标签
5. 新增HTML语法注释/DOCTYPE标签
6. 新增表格语法嵌套图片语法
7. 新增链接语法嵌套图片语法
8. 新增内联代码/链接背景色设置
9. 新增设置单独代码块是否居底显示接口
10. 新增设置数学公式字体路径接口
11. 新增图片预处理接口
12. 新增音视频语法自定义渲染
13. 新增广告语法自定义解析渲染
14. 接口命名优化
15. 删除isFull入参
16. 修复数学公式图片/链接图片设置透明背景色失效
17. 修复分割线高度为0显示异常
18. 修复标题中音视频显示异常
19. 修复单独代码块错误场景显示异常
20. 修复单独代码块流式输入闪屏
21. 修复数学公式解析异常不显示，修改为红色文本提示
22. 新增删除线颜色设置接口
23. 新增无序列表是否全部设置为实心圆形接口
24. 新增长按复制功能和长按复制是否打开接口
25. 新增图片圆角设置接口
26. 新增不图文混排插件
27. 新增全量markdown普通文本接口
28. 新增图片占位图功能
29. 新增支持定义列表语法
30. 新增支持标题ID语法
31. 适配升级5.1.1.851
32. 新增标题模块上间距和下间距接口
33. 新增段落模块上间距和下间距接口
34. 新增图片缩放类型接口
35. 新增定义列表定义行间距接口
36. 新增数学公式未加载状态是否显示文字接口
37. 新增代码块右边距接口
38. 新增代码块格式化接口
39. 列表和块引用支持嵌套脚注语法
40. 列表和块引用支持嵌套分割线语法
41. 新增markdown整体模块上下边距接口
42. 新增支持emoji语法
43. 新增支持上标语法
44. 新增支持下标语法
45. 新增支持html语法中的上标标签、下标标签、下划线标签
46. 新增支持markdown解析同步异步接口
47. 新增支持代码块高亮解析同步异步接口

# 1.3.3

1. 修改readme文档中错误链接
2. 删除设置数学公式文本行距接口
3. 删除设置空心圆角矩形图片格式链接文字颜色接口
4. 删除设置空心圆角矩形图片格式链接控件分割线颜色接口
5. 删除设置空心圆角矩形图片格式链接控件边框颜色接口

# 1.3.2

1. 添加 homepage 和 keywords

# 1.3.1

1. 兼容性修复

# 1.3.0

1. markdown接口ArkTS互操作封装
2. 新增有序列表前缀是否加粗接口
3. 新增块引用前缀左右边距设置接口，有序无序任务列表前缀左右边距设置接口
4. 新增分割线额外上下边距设置接口
5. 新增表格第一列文本是否加粗接口
6. 新增代码块中代码复制和代码全屏文本是否显示接口
7. 新增代码块中代码类型文本颜色设置接口
8. 新增代码块中行号是否显示接口
9. 新增代码块中代码类型默认文本设置接口
10. 新增代码块中代码类型和代码内容间距设置接口
11. 新增内联代码背景色设置接口（内联代码文本用图片显示）
12. 新增块级别的数学公式是否居中显示接口
13. 新增数学公式字体路径设置接口
14. 新增是否按照链接文本字体大小显示文本接口
15. 接口命名优化
16. 新增单独代码块语法
17. 新增音频语法
18. 新增视频语法

# 1.1.2

1. 新增Toc语法、图片幻灯片语法、组合代码语法、图片Style语法
2. 修复增量加载页面数据显示错误问题
3. 修复表格宽度错误和表格消失问题
4. 图片化插件分解
5. 修复块引用文本显示不全问题
6. 新增列表子模块间距设置接口
7. 新增适配真机和模拟器
8. 删除library模块，合并到markdown模块
9. 新增段落文本字体样式设置

# 1.1.1

1. 修复数学公式和段落文字不对齐

# 1.1.0

1. 去除Toc语法、视频播放语法、图片幻灯片语法、组合代码语法、图片Style语法
2. 新增增量加载功能
3. 新增脚注语法
4. 新增代码块行号功能
5. 新增深浅色设置功能
6. 新增链接图片化和样式设置

# 1.0.0

1. 新增部分HTML语法
2. 新增自动网址链接语法
3. 适配 5.0.9.300 版本

# 0.0.1

1. 支持标题语法展示
2. 支持段落语法展示
3. 支持分割线语法展示
4. 支持内联代码语法显示
5. 支持缩进代码块显示
6. 支持围栏代码块显示
7. 支持图片语法显示
8. 支持加粗语法
9. 支持斜体语法
10. 支持删除线语法
11. 支持链接语法
12. 支持围栏代码语法高亮显示
13. 支持内联html\<br>语法显示
14. 支持软换行和硬换行语法显示
15. 支持表格语法显示
16. 支持有序列表语法显示
17. 支持无序列表显示
18. 支持任务列表显示
19. 支持块引用语法显示
20. 支持列表中嵌套其他元素显示
21. 支持Toc目录显示扩展功能
22. 支持视频播放扩展功能
23. 支持图片幻灯片扩展功能
24. 支持组合代码模式扩展功能
25. 支持数学公式展示的功能扩展
26. 支持markdown文本样式设置功能
27. 支持表格样式设置功能
28. 支持代码语法高亮样式设置功能
