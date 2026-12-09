import { router } from '@kit.ArkUI'

@Builder
export function itemListComponent(text: string, backGroupColor: number, routerStr: string) {
  Button(text)
    .height(40)// 高度
    .width('80%')// 宽度
    .type(ButtonType.Capsule)// 圆角
    .fontColor(0xFFFFFFFF)// 文本颜色
    .backgroundColor(backGroupColor)// 背景颜色
    .margin({ top: 5, bottom: 5 })// 外边距
    .align(Alignment.Center)// 内容对齐方式
    .fontSize(16)// 字体大小
    .onClick(() => {
      // 点击动作触发该方法调用
      router.pushUrl({ url: routerStr })
    })
}

@Builder
export function itemListComponentParams(text: string, backGroupColor: number, routerStr: string, params: string) {
  Button(text)
    .height(40)// 高度
    .width('80%')// 宽度
    .type(ButtonType.Capsule)// 圆角
    .fontColor(0xFFFFFFFF)// 文本颜色
    .backgroundColor(backGroupColor)// 背景颜色
    .margin({ top: 5, bottom: 5 })// 外边距
    .align(Alignment.Center)// 内容对齐方式
    .fontSize(16)// 字体大小
    .onClick(() => {
      // 点击动作触发该方法调用
      router.pushUrl({ url: routerStr, params: params })
    })
}

@Builder
export function titleComponent(title: string, titleColor: number, isBack: boolean, safeTop: number) {
  // 对齐仓颉宿主页标题栏（height(44+safeTop)+padding top safeTop，字号18，返回箭头"‹" fontSize24，边距15）
  Row() {
    if (isBack) {
      Text("‹")
        .fontSize(24)// 字体大小
        .fontColor(Color.White)// 文本颜色
        .margin({ left: 15, right: 15 })// 外边距
        .onClick(() => {
          router.back()
        })
    }
    Text(title)
      .fontSize(18)// 字体大小
      .fontColor(Color.White)// 文本颜色
      .layoutWeight(1)// 宽度
      .textAlign(TextAlign.Center)// 设置文本段落在水平方向的对齐方式
    if (isBack) {
      Text("")
        .width(24)// 宽度
        .margin({ left: 15, right: 15 })// 外边距
    }
  }
  .height(44 + safeTop)// 高度：44标题行+状态栏安全高度
  .padding({ top: safeTop }) // 状态栏占位
  // 背景颜色
  .backgroundColor(titleColor)
}

