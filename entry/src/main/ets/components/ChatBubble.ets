import { Theme } from '../constants/Theme';
import { AtmosphereViewModel } from '../viewmodel/AtmosphereViewModel';
import { ConversationBook } from '../model/Conversation';

@ComponentV2
export struct EarlierTurns {
  @Require @Param book: ConversationBook;

  build() {
    if (this.book.turns.length > this.book.limit) {
      Button('查看更早的对话').height(32).fontSize(13).fontColor(Theme.accent).backgroundColor(Theme.white)
        .onClick(() => this.book.limit += 24)
    }
  }
}

@ComponentV2
export struct ChatBubble {
  @Require @Param vm: AtmosphereViewModel;
  @Require @Param text: string;
  @Require @Param mine: boolean;

  build() {
    Row() {
      if (!this.mine) {
        Image($r('app.media.weather_part')).width(29).height(29).margin({ right: 8, top: 6 })
      }
      Text(this.text).constraintSize({ maxWidth: '82%' }).fontSize(16).lineHeight(25)
        .copyOption(CopyOptions.InApp).fontColor(this.mine ? Theme.white : Theme.ink)
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })
        .backgroundColor(this.mine ? this.vm.ink : this.vm.paper)
        .animation({ duration: this.vm.reduced ? 0 : 470 })
        .borderRadius({ topLeft: this.mine ? 19 : 4, topRight: this.mine ? 4 : 19, bottomLeft: 19, bottomRight: 19 })
    }.width('100%').alignItems(VerticalAlign.Top).justifyContent(this.mine ? FlexAlign.End : FlexAlign.Start)
  }
}
