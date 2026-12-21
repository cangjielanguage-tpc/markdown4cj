/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2026-2026. All rights reserved.
 */
import {
  CJMarkdown,
  MarkdownConfiguration,
  MarkdownScroller,
  MarkdownScrollController,
  MarkdownTheme,
  ImageFitType
} from '@cangjie-tpc/markdown_hybrid'
import hilog from '@ohos.hilog'
import { promptAction } from '@kit.ArkUI'

/**
 * AI聊天表格吸顶 - Markdown包装组件
 *
 * 外层List将滚动Y通过 MarkdownScrollController 分发给每条消息内的MarkdownComponent，
 * 配合 tableStickyHeader 实现表格首行吸顶（非固定高度模式）。
 */
@Component
export struct CJMarkdownWrapSticky {
  @Prop
  input: string
  @State
  incrementalAnalysis: boolean = false
  /**
   * 外层滚动控制器（表格吸顶）
   */
  scrollController?: MarkdownScrollController = undefined
  /**
   * 是否启用表格首行吸顶
   */
  tableStickyHeader: boolean = false
  /**
   * Markdown的控制器
   */
  markdownScroller: MarkdownScroller = new MarkdownScroller()

  build() {
    CJMarkdown({
      content: this.input,
      config: this.setConfiguration(),
      listScroller: this.markdownScroller,
      incrementalAnalysis: this.incrementalAnalysis
    })
  }

  setConfiguration(): MarkdownConfiguration {
    let config: MarkdownConfiguration = new MarkdownConfiguration()
    config.setLinkCallback(this.linkCallback.bind(this))
    config.setImageCallback(this.imageCallback.bind(this))
    config.setCodeCopyCallback(this.codeCopyCallback.bind(this))
    config.setCodeFullScreenCallback(this.codeFullScreenCallback.bind(this))
    // 主题样式：先应用浅色默认预设，再覆盖 AI 聊天场景配置，与纯仓颉 AIChatBlockSticky 默认一致
    let theme: MarkdownTheme = new MarkdownTheme()
    theme.setDefaultTheme()
    theme.setImageMaximumWidth(1) // 与纯库默认值 imageMaximumWidth = 1.0 对齐
    theme.setIsOnCopy(false) // AI 聊天场景关闭长按复制
    theme.setIsMarkdownParserSync(true) // AI 聊天场景开启同步解析
    theme.setImageFitType(ImageFitType.Contain) // 与纯库默认值 imageFitType = Contain 对齐（完整显示图片，不裁剪）
    // 表格吸顶
    if (this.tableStickyHeader) {
      theme.getTableTheme().setTableStickyHeader(true)
    }
    config.setMarkdownTheme(theme)
    // 外层滚动控制器（表格吸顶-非固定高度模式）
    if (this.scrollController !== undefined) {
      config.setScrollController(this.scrollController)
    }
    return config
  }

  linkCallback(url: string): void {
    hilog.error(1, "1", `---url:${url}`)
    promptAction.showToast({ message: url, duration: 2000 })
  }

  imageCallback(url: string, urlList: Array<string>): void {
    hilog.error(1, "1", `---url:${url},urlList:${urlList}`)
    promptAction.showToast({ message: url, duration: 2000 })
  }

  codeCopyCallback(code: string): void {
    hilog.error(1, "1", `---code:${code}`)
    promptAction.showToast({ message: code, duration: 2000 })
  }

  codeFullScreenCallback(code: string, info: string | undefined): void {
    hilog.error(1, "1", `---code:${code},info:${info}`)
    promptAction.showToast({ message: code, duration: 2000 })
  }
}
