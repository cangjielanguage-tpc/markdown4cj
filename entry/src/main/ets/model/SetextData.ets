import { BaseMDData } from "./BaseMDData"

/**
 * Setext标题开关测试用例配置数据
 * _isSetextEnabled对应MarkdownPlugin.setIsSetextEnabled：
 * true=启用setext解析（下划线文本渲染为标题，默认值）；false=关闭（下划线文本变段落，---下划线变分隔线）
 */
export class SetextData extends BaseMDData {
  _isSetextEnabled: boolean = true // 是否启用setext标题解析
}
