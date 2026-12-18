import { Diary } from '../model/Diary';
import { ReviewStats, TagCount, reviewStats } from '../model/Review';
import { moveMonth } from '../model/Month';
import { MonthGrid } from '../components/MonthGrid';
import { IconButton, skyIcon } from '../components/Common';
import { Theme } from '../constants/Theme';

@ComponentV2
struct RecordMetric {
  @Require @Param value: number;
  @Require @Param unit: string;

  build() {
    Column({ space: 3 }) {
      Text(this.value.toString()).fontSize(28).fontWeight(FontWeight.Medium).fontColor('#FFFCF0')
      Text(this.unit).fontSize(13).fontColor('#F4FAFC')
    }.width('100%')
  }
}

@ComponentV2
export struct ReviewPage {
  @Require @Param entries: Diary[];
  @Require @Param today: string;
  @Event tag: (value: string) => void = () => {};
  @Event date: (value: string) => void = () => {};
  @Event write: (value: string) => void = () => {};
  @Local shown: string = '';
  @Local expanded: boolean = false;

  @Computed
  get month(): string {
    return this.shown || moveMonth(this.today, 0);
  }

  @Computed
  get stats(): ReviewStats {
    return reviewStats(this.entries, this.today, this.month);
  }

  private turn(delta: number): void {
    const next = moveMonth(this.month, delta);
    if (next > this.today || next < '1970-01-01') return;
    this.shown = next === moveMonth(this.today, 0) ? '' : next;
  }

  @Builder
  summary() {
    Stack() {
      Image($r('app.media.sky_night')).width('100%').height('100%').objectFit(ImageFit.Cover)
      Row().width('100%').height('100%').linearGradient({ angle: 90,
        colors: [['#E92A4559', 0], ['#BD2F485B', 0.6], ['#77254052', 1]] })
      Column({ space: 13 }) {
        Row() {
          RecordMetric({ value: this.stats.streak, unit: '连续记录' }).layoutWeight(1)
          Divider().vertical(true).height(28).color('#69EAF1F1')
          RecordMetric({ value: this.stats.days, unit: '记录天数' }).layoutWeight(1)
          Divider().vertical(true).height(28).color('#69EAF1F1')
          RecordMetric({ value: this.entries.length, unit: '日记篇数' }).layoutWeight(1)
        }.width('100%')
        Text(this.stats.streak > 0 ? '连续天数从今天或昨天往前计算' : '从今天开始，留下一点生活的痕迹')
          .fontSize(12).fontColor('#EDF4F5')
      }.width('100%').padding(10)
    }.height(122).width('100%').borderRadius(Theme.corner).clip(true)
  }

  @Builder
  calendar() {
    Column({ space: 9 }) {
      Row() {
        IconButton({ icon: $r('app.media.ic_back'), label: '上个月', action: () => this.turn(-1) })
        Blank()
        Text(this.month.slice(0, 4) + ' 年 ' + Number(this.month.slice(5, 7)) + ' 月')
          .fontSize(18).fontWeight(FontWeight.Medium).fontColor(Theme.ink)
        Blank()
        Column() {
          IconButton({ icon: $r('app.media.ic_right'), label: '下个月', action: () => this.turn(1) })
        }.enabled(!!this.shown).opacity(this.shown ? 1 : 0.25)
      }.width('100%')
      MonthGrid({ month: this.month, entries: this.entries, today: this.today, selected: this.today,
        compact: true, select: (date: string, count: number) => {
          if (count) this.date(date);
          else this.write(date);
        } })
      Divider().color(Theme.line)
      Row() {
        Text('本月记录 ' + this.stats.monthDays + ' 天  ·  ' + this.stats.monthEntries + ' 篇')
          .fontSize(13).fontColor(Theme.accent)
        Blank()
        if (this.shown) {
          Text('回到本月').fontColor(Theme.accent).fontSize(13).height(30).onClick(() => this.shown = '')
        } else {
          Text('点日期回看或补写').fontSize(12).fontColor(Theme.soft).height(30)
        }
      }.width('100%')
    }.padding({ left: 14, right: 14, top: 6, bottom: 9 }).backgroundColor(Theme.white).borderRadius(Theme.corner)
  }

  @Builder
  tags() {
    Column({ space: 14 }) {
      Row() {
        Text('常用标签').fontSize(17).fontWeight(FontWeight.Medium).fontColor(Theme.ink)
        Blank()
        if (this.stats.tags.length > 6) {
          Text(this.expanded ? '收起' : '全部 ' + this.stats.tags.length).fontSize(13).fontColor(Theme.accent)
            .onClick(() => this.expanded = !this.expanded)
        }
      }.width('100%')
      if (!this.stats.tags.length) {
        Text('写日记时加上标签，就能从这里找到它。').fontColor(Theme.soft).fontSize(14)
      } else {
        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach(this.expanded ? this.stats.tags : this.stats.tags.slice(0, 6), (item: TagCount, i: number) => {
            Row({ space: 6 }) {
              Text('#' + item.label).fontSize(14).fontColor(Theme.ink).maxLines(1)
                .constraintSize({ maxWidth: 152 }).textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(item.count.toString()).fontSize(13).fontColor(Theme.soft)
            }.backgroundColor([Theme.mint, '#F8E5D7', '#E4EEE4', '#EDE7F6'][i % 4])
            .height(35).padding({ left: 12, right: 12 }).borderRadius(13).margin({ right: 7, bottom: 7 })
            .accessibilityGroup(true).accessibilityText(item.label + '，' + item.count + '篇')
            .onClick(() => this.tag(item.label))
          }, (item: TagCount) => item.label + ':' + item.count)
        }.width('100%')
      }
    }.alignItems(HorizontalAlign.Start).width('100%').padding(18).backgroundColor(Theme.white).borderRadius(Theme.corner)
  }

  @Builder
  weather() {
    Column({ space: 15 }) {
      Text('日记里的天气').fontSize(17).fontWeight(FontWeight.Medium).fontColor(Theme.ink)
      ForEach(this.stats.skies, (kind: string, index: number) => {
        Row({ space: 10 }) {
          Image(skyIcon(kind)).width(25).height(25)
          Text(kind).fontSize(14).width(44).fontColor(Theme.ink)
          Progress({ value: this.stats.counts[index], total: Math.max(1, this.entries.length),
            type: ProgressType.Linear }).color(Theme.accent).backgroundColor(Theme.line)
            .style({ strokeWidth: 7 }).layoutWeight(1)
          Text(this.stats.counts[index] + ' 篇').fontSize(13).fontColor(Theme.soft)
        }.width('100%')
      })
      Text('标签与天气按全部已保存的日记统计。').fontSize(13).fontColor(Theme.soft)
    }.width('100%').padding(18).backgroundColor(Theme.white).borderRadius(Theme.corner)
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Scroll() {
      Column({ space: 15 }) {
        Text('足迹').fontSize(26).fontWeight(FontWeight.Bold).fontColor(Theme.ink)
        this.summary()
        this.calendar()
        this.tags()
        this.weather()
      }.width('100%').alignItems(HorizontalAlign.Start).padding(Theme.edge)
    }.align(Alignment.Top).width('100%').height('100%').scrollBar(BarState.Off)
  }
}
