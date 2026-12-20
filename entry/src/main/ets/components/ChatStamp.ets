import { Theme } from '../constants/Theme';
import { clockText, dayKey } from '../utils/Calendar';

const ENTER_MS: number = 320;

// Derive progress from send time so even an immediate local answer can
// finish the entrance. Archived stamps never replay it.
@ComponentV2
export struct ChatStamp {
  @Require @Param time: number;
  @Require @Param reduced: boolean;
  @Param excerpt: string = '';
  @Param expanded: boolean = false;
  @Event toggle: () => void = () => {};
  @Local progress: number = 1;

  aboutToAppear(): void {
    const elapsed = Date.now() - this.time;
    if (!this.reduced && elapsed >= 0 && elapsed < ENTER_MS) this.progress = elapsed / ENTER_MS;
  }

  build() {
    Column({ space: 4 }) {
      Text(dayKey(new Date(this.time)).slice(5) + '  ' + clockText(this.time) +
        (this.excerpt ? (this.expanded ? '  ·  收起片段' : '  ·  查看当时的片段') : ''))
        .fontSize(12).fontColor(this.excerpt ? Theme.accent : Theme.soft)
      if (this.excerpt && this.expanded) {
        Text(this.excerpt).fontSize(14).fontColor(Theme.ink).lineHeight(22)
      }
    }.padding({ top: this.excerpt ? 6 : 3, bottom: this.excerpt ? 6 : 3, left: 12, right: 12 })
    .backgroundColor(this.excerpt ? '#EDFFFFFF' : '#CCFFFFFF').borderRadius(15)
    .opacity(this.progress)
    .translate({ y: 4 * (1 - this.progress) })
    .onAppear(() => {
      if (this.progress < 1) {
        this.getUIContext().animateTo({ duration: Math.round(ENTER_MS * (1 - this.progress)),
          curve: Curve.EaseOut }, () => this.progress = 1);
      }
    })
    .hitTestBehavior(this.excerpt ? HitTestMode.Default : HitTestMode.None)
    .onClick(() => this.toggle())
  }
}
