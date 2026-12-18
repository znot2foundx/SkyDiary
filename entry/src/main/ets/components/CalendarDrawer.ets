import { Theme } from '../constants/Theme';
import { Diary, displayTitle } from '../model/Diary';
import { CalendarCell, monthCells, moveMonth } from '../model/Month';
import { weatherKind } from '../model/Sky';
import { clockText, prettyDay } from '../utils/Calendar';
import { IconButton, skyIcon, skyTint } from './Common';

@ComponentV2
export struct CalendarDrawer {
  @Require @Param entries: Diary[];
  @Require @Param today: string;
  @Event close: () => void = () => {};
  @Event open: (id: number) => void = () => {};
  @Event write: (day: string) => void = () => {};
  @Local month: string = '';
  @Local selected: string = '';

  aboutToAppear(): void {
    this.selected = this.today;
    this.month = moveMonth(this.today, 0);
  }

  @Computed
  get cells(): CalendarCell[] {
    return this.month ? monthCells(this.month, this.entries) : [];
  }

  @Computed
  get weeks(): CalendarCell[][] {
    const rows: CalendarCell[][] = [];
    for (let i = 0; i < this.cells.length; i += 7) {
      rows.push(this.cells.slice(i, i + 7));
    }
    return rows;
  }

  @Computed
  get selectedEntries(): Diary[] {
    return this.entries.filter((entry: Diary) => entry.date === this.selected);
  }

  private turn(delta: number): void {
    const next = moveMonth(this.month, delta);
    if (next > this.today || next < '1970-01-01') return;
    this.month = next;
    const marked = this.entries.find((entry: Diary) => entry.date.slice(0, 7) === next.slice(0, 7));
    this.selected = this.today.startsWith(next.slice(0, 7)) ? this.today : marked?.date ?? next;
  }

  @Builder
  day(cell: CalendarCell) {
    Column({ space: 2 }) {
      if (cell.date) {
        Text(cell.number.toString()).fontSize(14)
          .fontColor(cell.date > this.today ? '#B8C3CA' : Theme.ink)
          .fontWeight(cell.date === this.today || cell.count > 0 ? FontWeight.Bold : FontWeight.Regular)
        if (cell.count > 0) {
          Image(skyIcon(cell.sky)).width(18).height(18).rotate({ angle: cell.number % 2 ? -9 : 8 })
        } else if (cell.date === this.today) {
          Circle().width(5).height(5).fill(Theme.accent)
        }
      }
    }.width('100%').height(45).justifyContent(FlexAlign.Center)
    .backgroundColor(cell.count ? skyTint(cell.sky) : Color.Transparent)
    .borderRadius(13).border({ width: 1.4, color: cell.date === this.selected ? Theme.accent : Color.Transparent })
    .enabled(cell.date.length > 0 && cell.date <= this.today)
    .accessibilityGroup(true).accessibilityText(cell.date + ' ' + cell.count + ' 篇' + (cell.count ? cell.sky : ''))
    .onClick(() => this.selected = cell.date)
  }

  @Builder
  week(cells: CalendarCell[]) {
    Row({ space: 3 }) {
      ForEach(cells, (cell: CalendarCell) => {
        Column() {
          this.day(cell)
        }.layoutWeight(1)
      }, (cell: CalendarCell, index: number) => index + cell.date + cell.sky + cell.count)
    }.width('100%')
  }

  build() {
    Column() {
      Row() {
        Text('日历').fontSize(24).fontWeight(FontWeight.Medium).fontColor(Theme.ink)
        Blank()
        Button('今天').height(35).fontSize(14).fontColor(Theme.accent).backgroundColor(Theme.mint)
          .onClick(() => {
            this.month = moveMonth(this.today, 0);
            this.selected = this.today;
          })
        IconButton({ icon: $r('app.media.ic_close'), label: '收起日历', action: this.close })
      }.padding({ left: 18, right: 5, top: 14, bottom: 6 }).width('100%')
      Scroll() {
        Column({ space: 12 }) {
          Row() {
            IconButton({ icon: $r('app.media.ic_back'), label: '上个月', action: () => this.turn(-1) })
            Blank()
            Text(this.month.slice(0, 4) + ' 年 ' + Number(this.month.slice(5, 7)) + ' 月')
              .fontSize(18).fontWeight(FontWeight.Medium).fontColor(Theme.ink)
            Blank()
            Column() {
              IconButton({ icon: $r('app.media.ic_right'), label: '下个月', action: () => this.turn(1) })
            }.enabled(this.month < moveMonth(this.today, 0))
            .opacity(this.month < moveMonth(this.today, 0) ? 1 : 0.25)
          }.width('100%')
          Row({ space: 3 }) {
            ForEach(['一', '二', '三', '四', '五', '六', '日'], (label: string) => {
              Text(label).layoutWeight(1).textAlign(TextAlign.Center).fontSize(13).fontColor(Theme.soft)
            })
          }.width('100%')
          Column({ space: 5 }) {
            ForEach(this.weeks, (row: CalendarCell[]) => {
              this.week(row)
            }, (row: CalendarCell[]) => row.map((cell: CalendarCell) => cell.date + cell.sky + cell.count).join('|'))
          }.width('100%')
          Divider().color(Theme.line).margin({ top: 5 })
          Row() {
            Text(this.selected ? prettyDay(this.selected) : '').fontColor(Theme.ink).fontSize(16)
            Blank()
            Button(this.selected === this.today ? '写日记' : '补写').height(36).fontSize(14)
              .backgroundColor(Theme.accent).onClick(() => this.write(this.selected))
          }.width('100%')
          if (this.selectedEntries.length === 0) {
            Text('这一天还没有日记').fontSize(14).fontColor(Theme.soft).padding({ top: 14 })
          }
          ForEach(this.selectedEntries, (entry: Diary) => {
            Row({ space: 10 }) {
              Image(skyIcon(weatherKind(entry.weather))).width(28).height(28)
              Column({ space: 5 }) {
                Text(displayTitle(entry)).maxLines(1).fontColor(Theme.ink).fontSize(16)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Text(clockText(entry.createdAt) + (entry.weather ? '   ' + entry.weather : ''))
                  .fontSize(12).fontColor(Theme.soft).maxLines(1)
              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
              Image($r('app.media.ic_right')).width(15).height(15)
            }.padding(12).backgroundColor(Theme.white).borderRadius(16).width('100%')
            .onClick(() => this.open(entry.id))
          }, (entry: Diary) => entry.id + '-' + entry.updatedAt)
        }.width('100%').padding({ left: 13, right: 13, bottom: 26 })
      }.layoutWeight(1).width('100%').align(Alignment.Top).scrollBar(BarState.Off)
    }.height('100%').width('87%').constraintSize({ maxWidth: 390 }).backgroundColor(Theme.paper)
    .borderRadius({ topRight: 26, bottomRight: 26 })
    .gesture(PanGesture({ direction: PanDirection.Left, distance: 25 })
      .onActionEnd(() => this.close()))
    .transition(TransitionEffect.move(TransitionEdge.START))
  }
}
