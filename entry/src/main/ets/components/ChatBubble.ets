import { Theme } from '../constants/Theme';
import { AtmosphereViewModel } from '../viewmodel/AtmosphereViewModel';
import { bubbleMotif } from '../model/Atmosphere';
import { BubbleLight } from './BubbleLight';

@ComponentV2
export struct ChatBubble {
  @Require @Param vm: AtmosphereViewModel;
  @Require @Param text: string;
  @Require @Param mine: boolean;
  @Param latest: boolean = false;

  @Computed
  get motif(): string {
    if (this.mine || !this.latest || this.vm.reduced || !this.vm.automatic) return '';
    return bubbleMotif(this.vm.current);
  }

  build() {
    Row() {
      if (!this.mine) {
        Image($r('app.media.weather_part')).width(29).height(29).margin({ right: 8, top: 6 })
      }
      Stack({ alignContent: Alignment.TopEnd }) {
        Text(this.text).fontSize(16).lineHeight(25)
          .copyOption(CopyOptions.InApp).fontColor(this.mine ? Theme.white : Theme.ink)
          .padding({ left: 16, right: 16, top: 12, bottom: 12 })
          .backgroundColor(this.mine ? this.vm.ink : this.vm.paper)
          .animation({ duration: this.vm.reduced ? 0 : 470 })
          .borderRadius({ topLeft: this.mine ? 19 : 4, topRight: this.mine ? 4 : 19, bottomLeft: 19, bottomRight: 19 })
        if (this.motif) {
          BubbleLight({ kind: this.motif, tempo: this.vm.tempo, intensity: this.vm.current?.intensity ?? 0 })
            .offset({ x: 10, y: -7 })
        }
      }.constraintSize({ maxWidth: '82%' })
    }.width('100%').alignItems(VerticalAlign.Top).justifyContent(this.mine ? FlexAlign.End : FlexAlign.Start)
  }
}
