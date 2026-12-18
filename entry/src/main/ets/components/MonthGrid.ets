import { Diary } from '../model/Diary';
import { CalendarCell, monthCells } from '../model/Month';
import { Theme } from '../constants/Theme';
import { skyIcon, skyTint } from './Common';

@ComponentV2
export struct MonthGrid {
  @Require @Param entries: Diary[];
  @Require @Param month: string;
  @Require @Param today: string;
  @Require @Param selected: string;
  @Param compact: boolean = false;
  @Event select: (date: string, count: number) => void = () => {};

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

  @Builder
  day(cell: CalendarCell) {
    Column({ space: 2 }) {
      if (cell.date) {
        Text(cell.number.toString()).fontSize(14)
          .fontColor(cell.date > this.today ? '#B8C3CA' : Theme.ink)
          .fontWeight(cell.date === this.today || cell.count > 0 ? FontWeight.Bold : FontWeight.Regular)
        if (cell.count > 0) {
          Image(skyIcon(cell.sky)).width(this.compact ? 15 : 18).height(this.compact ? 15 : 18).rotate({ angle: cell.number % 2 ? -9 : 8 })
        } else if (cell.date === this.today) {
          Circle().width(5).height(5).fill(Theme.accent)
        }
      }
    }.width('100%').height(this.compact ? 37 : 45).justifyContent(FlexAlign.Center)
    .backgroundColor(cell.count ? skyTint(cell.sky) : Color.Transparent)
    .borderRadius(13).border({ width: 1.4, color: cell.date === this.selected ? Theme.accent : Color.Transparent })
    .enabled(cell.date.length > 0 && cell.date <= this.today)
    .accessibilityGroup(true).accessibilityText(cell.date + ' ' + cell.count + ' 篇' + (cell.count ? cell.sky : ''))
    .onClick(() => this.select(cell.date, cell.count))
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
    Column({ space: 6 }) {
      Row({ space: 3 }) {
        ForEach(['一', '二', '三', '四', '五', '六', '日'], (label: string) => {
          Text(label).layoutWeight(1).textAlign(TextAlign.Center).fontSize(13).fontColor(Theme.soft)
        })
      }.width('100%')
      Column({ space: this.compact ? 3 : 5 }) {
        ForEach(this.weeks, (row: CalendarCell[]) => {
          this.week(row)
        }, (row: CalendarCell[]) => row.map((cell: CalendarCell) => cell.date + cell.sky + cell.count).join('|'))
      }.width('100%')
    }.width('100%')
  }
}
