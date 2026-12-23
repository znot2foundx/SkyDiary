import { Theme } from '../constants/Theme';

@ComponentV2
export struct Welcome {
  @Param hasEntries: boolean = false;
  @Event choose: (destination: string) => void = () => {};

  @Builder
  tip(icon: Resource, title: string, body: string) {
    Row({ space: 13 }) {
      Image(icon).width(32).height(32).colorFilter(Theme.tint(Theme.accent))
      Column({ space: 3 }) {
        Text(title).fontSize(17).fontWeight(FontWeight.Medium).fontColor(Theme.ink)
        Text(body).fontSize(14).lineHeight(21).fontColor(Theme.soft)
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
    }.width('100%')
  }

  build() {
    Scroll() {
      Column() {
        Stack({ alignContent: Alignment.TopEnd }) {
          Image($r('app.media.sky_sunset')).width('100%').height(220).objectFit(ImageFit.Cover)
            .borderRadius({ bottomLeft: 32, bottomRight: 32 })
          Button('跳过').fontSize(14).height(36).fontColor(Theme.ink).backgroundColor('#EFFFFFFF')
            .margin(16).onClick(() => this.choose(''))
        }.width('100%')
        Column({ space: 20 }) {
          Text('欢迎来到晴空日记').fontSize(26).fontWeight(FontWeight.Bold).fontColor(Theme.ink)
          this.tip($r('app.media.ic_book'), '写下今天', '日记和照片加密保存在本机。没写完的内容可以在草稿箱继续。')
          this.tip($r('app.media.ic_calendar'), '回看每一天', '点首页的日历补写过去，在足迹里按日期或标签回看。')
          this.tip($r('app.media.ic_tree'), '在湖边坐一会儿', '离线体验用本机规则换景。想和 AI 聊天，可在“我的”里配置模型。')
          Column({ space: 10 }) {
            Button(this.hasEntries ? '写一篇日记' : '写第一篇日记').width('100%').height(46).fontSize(16).backgroundColor(Theme.accent)
              .onClick(() => this.choose('edit'))
            Button('先试试离线体验').width('100%').height(44).fontSize(15).backgroundColor(Theme.mint)
              .fontColor(Theme.accent).onClick(() => this.choose('offline'))
            Text('进入首页').fontSize(14).fontColor(Theme.soft).height(36).onClick(() => this.choose(''))
          }.width('100%')
        }.width('100%').padding(25).alignItems(HorizontalAlign.Start)
      }.width('100%').constraintSize({ maxWidth: 540 })
    }.width('100%').height('100%').align(Alignment.Top).backgroundColor(Theme.paper)
  }
}
