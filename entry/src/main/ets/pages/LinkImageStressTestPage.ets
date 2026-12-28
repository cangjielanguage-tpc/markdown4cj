import { router } from '@kit.ArkUI'

/*
 * OOM 泄漏本地验证-链接图片压测驱动页（临时验证用页面，验证后整组删除）
 * 自动循环推入 LinkImageStressTargetPage（目标页停留 1.5s 后自动返回），
 * 每轮进出即一个"场景"，用于本地复现 HLT 套件连续进出场景的仓颉堆增长。
 *
 * 使用方法：
 * 1. 点击"开始压测"，自动进出 N 轮（默认 100，可改）；
 * 2. 全程抓取 hilog（Info 及以上），观察：
 *    - MD-LeakProbe：entries 是否随轮次增长（注册表泄漏）、disappear-before/after 差值（兜底是否生效）；
 *    - CANGJIE-RUNTIME "allocated size / release"：GC 回收量（0 回收=对象图被钉住）。
 * 3. 想复现泄漏（不加兜底的行为）：注释目标页 cangjie 文件 aboutToDisappear 中的
 *    removeHybridPage(this.id()) 后重跑对比。
 */
@Entry
@Component
struct LinkImageStressTestPage {
  @StorageProp('safeTop') safeTop: number = 0
  // 已完成轮次（1 轮 = 进入目标页 1 次）
  @State currentRound: number = 0
  // 目标轮次
  @State targetRounds: number = 100
  // 压测进行中标记
  @State running: boolean = false
  // 最后一轮完成时间戳，用于观察整体耗时
  @State finishedTip: string = ''
  // A/B/C/D 对照模式：'md'=完整渲染（主场景），'blank'=纯 Text 空白对照，
  // 'empty'=MarkdownComponent 但 md 为空（组件壳+完整插件链），'minplugin'=空 md+仅 CorePlugin（隔离插件链对象图）
  @State abMode: string = 'md'

  // 渲染模式选择按钮（2×2 网格中等宽布局）
  @Builder
  modeButton(label: string, mode: string) {
    Button(label)
      .height(36)
      .type(ButtonType.Capsule)
      .fontSize(14)
      .fontColor(0xFFFFFFFF)
      .backgroundColor(this.abMode === mode ? 0xFF317AFF : 0xFFBBBBBB)
      .layoutWeight(1)
      .onClick(() => {
        if (!this.running) {
          this.abMode = mode
        }
      })
  }

  onPageShow(): void {
    // 从目标页返回时接力：若压测仍在进行且未到目标轮次，推入下一轮
    if (this.running && this.currentRound < this.targetRounds) {
      this.currentRound++
      router.pushUrl({ url: 'pages/LinkImageStressTargetPage' })
    } else if (this.running && this.currentRound >= this.targetRounds) {
      this.running = false
      this.finishedTip = `压测完成：${this.currentRound} 轮，请导出 hilog 分析`
    }
  }

  startStress(): void {
    if (this.running) {
      return
    }
    this.finishedTip = ''
    this.currentRound = 1
    this.running = true
    // 把当前渲染模式传给目标页壳（经 AppStorage → globalThis → 仓颉组件）
    AppStorage.setOrCreate('linkImageABMode', this.abMode)
    router.pushUrl({ url: 'pages/LinkImageStressTargetPage' })
  }

  stopStress(): void {
    this.running = false
    this.finishedTip = `已停止：完成 ${this.currentRound} 轮`
  }

  build() {
    Column() {
      Row() {
        Text("‹")
          .fontSize(24)
          .fontColor(Color.White)
          .margin({ left: 15, right: 15 })
          .onClick(() => router.back())
        Text("链接图片压测驱动页(泄漏验证)")
          .fontSize(18)
          .fontColor(Color.White)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
        Text("")
          .width(24)
          .margin({ left: 15, right: 15 })
      }
      .height(44 + this.safeTop)
      .padding({ top: this.safeTop })
      .backgroundColor(0xFF317AFF)

      Column({ space: 15 }) {
        Text('自动进出 LinkImageStressTargetPage，复现 HLT LinkImage02 套件泄漏场景')
          .fontSize(14)
          .fontColor(0xFF333333)
          .textAlign(TextAlign.Center)
          .width('90%')

        Row() {
          Text('目标轮次:')
            .fontSize(16)
          TextInput({ text: this.targetRounds.toString() })
            .width(120)
            .height(40)
            .type(InputType.Number)
            .onChange((value: string) => {
              const n = parseInt(value)
              if (!isNaN(n) && n > 0) {
                this.targetRounds = n
              }
            })
        }
        .width('80%')
        .justifyContent(FlexAlign.Center)

        // 渲染模式选择：4 个选项放不下单行（不可横滑不可换行），改为标签行 + 2×2 网格
        Text('渲染模式（点击选择）')
          .fontSize(15)
          .fontColor(0xFF333333)
          .width('90%')
          .textAlign(TextAlign.Start)
        Row({ space: 10 }) {
          this.modeButton('Markdown渲染', 'md')
          this.modeButton('空md组件', 'empty')
        }
        .width('90%')
        .justifyContent(FlexAlign.Center)
        Row({ space: 10 }) {
          this.modeButton('最小插件链', 'minplugin')
          this.modeButton('最小子组件', 'minchild')
        }
        .width('90%')
        .justifyContent(FlexAlign.Center)
        Row({ space: 10 }) {
          this.modeButton('最小interop注册', 'mininterop')
          this.modeButton('空白Text对照', 'blank')
        }
        .width('90%')
        .justifyContent(FlexAlign.Center)

        Text(`当前轮次：${this.currentRound} / ${this.targetRounds}`)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.running ? 0xFFFF6600 : 0xFF333333)

        Text(this.finishedTip)
          .fontSize(14)
          .fontColor(0xFF00AA00)
          .textAlign(TextAlign.Center)
          .width('90%')

        Button(this.running ? '压测进行中…（点此停止）' : '开始压测')
          .height(44)
          .width('60%')
          .type(ButtonType.Capsule)
          .fontColor(0xFFFFFFFF)
          .backgroundColor(this.running ? 0xFFFF6600 : 0xFFFF0000)
          .onClick(() => {
            if (this.running) {
              this.stopStress()
            } else {
              this.startStress()
            }
          })

        Text('验证后整组删除：目标页 cangjie 探针(MD-LeakProbe) + 本驱动页 + 目标壳页 + 注册项')
          .fontSize(12)
          .fontColor(0xFF999999)
          .textAlign(TextAlign.Center)
          .width('90%')
      }
      .layoutWeight(1)
      .width('100%')
      .justifyContent(FlexAlign.Center)
    }
    .height('100%')
    .width('100%')
    .justifyContent(FlexAlign.Start)
    .alignItems(HorizontalAlign.Start)
  }
}
