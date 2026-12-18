import { Theme } from '../constants/Theme';

@Entry
@ComponentV2
struct Index {
  @Local tab: number = 0;
  private tabs: string[] = ['今日', '日记', '写日记', '心晴', '我的'];

  build() {
    Column() {
      Text(this.tabs[this.tab]).fontSize(26).fontColor(Theme.ink).layoutWeight(1)
      Row() {
        ForEach(this.tabs, (name: string, index: number) => {
          Button(name).fontColor(this.tab === index ? Theme.accent : Theme.soft)
            .backgroundColor(Theme.white).layoutWeight(1).onClick(() => this.tab = index)
        })
      }.padding(10).backgroundColor(Theme.white)
    }.height('100%').width('100%').backgroundColor(Theme.paper)
  }
}
