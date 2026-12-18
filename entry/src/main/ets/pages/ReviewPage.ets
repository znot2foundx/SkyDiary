import { Diary } from '../model/Diary';
import { SKIES, weatherKind, UNKNOWN_SKY } from '../model/Sky';
import { skyIcon } from '../components/Common';
import { Theme } from '../constants/Theme';
import { countDays } from '../utils/Calendar';

@ComponentV2
export struct ReviewPage {
  @Require @Param entries: Diary[];
  private labels: string[] = [...SKIES, UNKNOWN_SKY];

  @Computed
  get days(): number {
    return countDays(this.entries.map((entry: Diary) => entry.date));
  }

  @Computed
  get counts(): number[] {
    const totals: number[] = this.labels.map(() => 0);
    this.entries.forEach((entry: Diary) => totals[this.labels.indexOf(weatherKind(entry.weather))]++);
    return totals;
  }

  @Builder
  numberBlock(value: number, unit: string) {
    Column({ space: 4 }) {
      Text(value.toString()).fontSize(32).fontWeight(FontWeight.Bold).fontColor(Theme.accent)
      Text(unit).fontSize(14).fontColor(Theme.soft)
    }.layoutWeight(1)
  }

  build() {
    Scroll() {
      Column({ space: 18 }) {
        Text('足迹').fontSize(26).fontWeight(FontWeight.Bold).fontColor(Theme.ink)
        Row() {
          this.numberBlock(this.days, '记录天数')
          Divider().vertical(true).height(46).color('#C4DDD5')
          this.numberBlock(this.entries.length, '日记篇数')
        }.width('100%').backgroundColor(Theme.mint).padding(24).borderRadius(Theme.corner)
        Column({ space: 23 }) {
          Text('日记里的天气').fontSize(18).fontWeight(FontWeight.Bold).fontColor(Theme.ink)
          ForEach(this.labels, (kind: string, index: number) => {
            Row({ space: 12 }) {
              Image(skyIcon(kind)).width(31).height(31)
              Text(kind).fontSize(14).width(44).fontColor(Theme.ink)
              Progress({ value: this.counts[index], total: Math.max(1, this.entries.length),
                type: ProgressType.Linear }).color(Theme.accent)
                .backgroundColor(Theme.line).style({ strokeWidth: 9 }).layoutWeight(1)
              Text(this.counts[index] + ' 篇').fontSize(13).fontColor(Theme.soft)
            }.width('100%')
          })
          Text(this.entries.length > 0 ? '按全部日记统计，同一天写多篇只计为一个记录日。' :
            '写下第一篇日记，开始收集四季的天气。')
            .fontSize(13).lineHeight(21).fontColor(Theme.soft)
        }.width('100%').padding(20).backgroundColor(Theme.white).borderRadius(Theme.corner)
        .alignItems(HorizontalAlign.Start)
      }.width('100%').alignItems(HorizontalAlign.Start).padding(Theme.edge)
    }.align(Alignment.Top).width('100%').height('100%').scrollBar(BarState.Off)
  }
}
