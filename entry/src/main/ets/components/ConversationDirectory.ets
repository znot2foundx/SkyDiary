import { Theme } from '../constants/Theme';
import { Conversation, ConversationBook } from '../model/Conversation';
import { CalendarCell, monthCells, moveMonth } from '../model/Month';
import { clockText, dayKey } from '../utils/Calendar';

// The same folded directory is used in the diary and tree. Only the tree groups by civil day.
@ComponentV2
export struct ConversationDirectory {
  @Require @Param book: ConversationBook;
  @Param today: string = '';
  @Param busy: boolean = false;
  @Event choose: (id: string) => void = () => {};
  @Event remove: (id: string) => void = () => {};
  @Event expanded: (open: boolean) => void = () => {};
  @Local opened: boolean = false;
  @Local calendar: boolean = false;
  @Local selected: string = '';
  @Local month: string = '';

  @Monitor('opened')
  private changed(): void {
    this.expanded(this.opened);
  }

  @Computed
  get windows(): Conversation[] {
    return this.book.threads.filter((item: Conversation) => !this.today || item.day === this.selected);
  }

  @Computed
  get weeks(): CalendarCell[][] {
    const rows: CalendarCell[][] = [];
    if (!this.month) return rows;
    const cells = monthCells(this.month, []);
    const counts = new Map<string, number>();
    this.book.threads.forEach((row: Conversation) => counts.set(row.day, (counts.get(row.day) ?? 0) + 1));
    cells.forEach((cell: CalendarCell) => cell.count = counts.get(cell.date) ?? 0);
    for (let i = 0; i < cells.length; i += 7) rows.push(cells.slice(i, i + 7));
    return rows;
  }

  private toggle(date: boolean): void {
    this.getUIContext().getFocusController().clearFocus();
    if (this.opened && (!date || this.calendar)) {
      this.opened = false;
      return;
    }
    this.selected = this.book.day || this.today;
    this.month = this.selected;
    this.calendar = date;
    this.opened = true;
  }

  private open(id: string): void {
    this.opened = false;
    this.choose(id);
  }

  private pick(key: string): void {
    this.selected = key;
    this.calendar = false;
    const rows = this.book.threads.filter((item: Conversation) => item.day === key);
    if (rows.length === 1) this.open(rows[0].id);
  }

  private confirm(row: Conversation): void {
    this.getUIContext().showAlertDialog({
      title: '删除这段对话？',
      message: '仅移除这个窗口中的 ' + row.turns.length + ' 轮问答和关联片段。不会修改日记。',
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: { value: '删除', fontColor: Theme.red, action: () => this.remove(row.id) }
    });
  }

  @Builder
  datePicker() {
    Column({ space: 4 }) {
      Row() {
        Button('‹').height(31).width(42).fontColor(Theme.accent).backgroundColor(Theme.mint)
          .accessibilityText('上个月').onClick(() => this.month = moveMonth(this.month, -1))
        Blank()
        Text(this.month.slice(0, 7)).fontSize(16).fontWeight(FontWeight.Medium).fontColor(Theme.ink)
        Blank()
        Button('›').height(31).width(42).fontColor(Theme.accent).backgroundColor(Theme.mint)
          .accessibilityText('下个月').enabled(this.month.slice(0, 7) < this.today.slice(0, 7))
          .onClick(() => this.month = moveMonth(this.month, 1))
      }.width('100%')
      Row() {
        ForEach(['一','二','三','四','五','六','日'], (day: string) => {
          Text(day).layoutWeight(1).textAlign(TextAlign.Center).fontSize(12).fontColor(Theme.soft)
        })
      }.width('100%')
      ForEach(this.weeks, (week: CalendarCell[]) => {
        Row() {
          ForEach(week, (cell: CalendarCell) => {
            Column({ space: 2 }) {
              if (cell.date) {
                Text(cell.number.toString()).fontSize(14)
                  .fontColor(cell.date === this.selected ? Theme.white : (cell.count ? Theme.ink : Theme.faint))
                Circle().height(4).width(4).fill(cell.count ?
                  (cell.date === this.selected ? Theme.sand : Theme.accent) : Color.Transparent)
              }
            }.layoutWeight(1).height(32).justifyContent(FlexAlign.Center).borderRadius(12)
            .backgroundColor(cell.date && cell.date === this.selected ? Theme.accent : (cell.count ? Theme.mint : Color.Transparent))
            .enabled(!!cell.count || cell.date === this.today).accessibilityGroup(true)
            .accessibilityText(cell.date + ' ' + cell.count + ' 段对话').onClick(() => this.pick(cell.date))
          })
        }.width('100%')
      })
      Text('有圆点的日期可以回看对话').fontSize(12).fontColor(Theme.soft)
    }.width('100%')
  }

  @Builder
  item(row: Conversation) {
    Row({ space: 6 }) {
      Column({ space: 5 }) {
        Text(row.heading()).width('100%').fontSize(15).fontColor(Theme.ink)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text((this.today ? '' : row.day + '  ') + clockText(row.last()) + '  ·  ' + row.turns.length +
          ' 轮  ·  ' + (row.recipient ? row.recipient.split('/')[2] : '本机') +
          (row.recipient !== this.book.recipient ? '  ·  仅回看' : ''))
          .fontSize(12).fontColor(Theme.soft).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      }.layoutWeight(1).alignItems(HorizontalAlign.Start).padding({ top: 8, bottom: 8 })
      .onClick(() => this.open(row.id))
      if (row.id === this.book.current) {
        Image($r('app.media.ic_check')).width(18).height(18).colorFilter(Theme.tint(Theme.accent))
      }
      Image($r('app.media.ic_trash')).width(35).height(35).padding(9)
        .colorFilter(Theme.tint(Theme.soft)).accessibilityText('删除这段对话').onClick(() => this.confirm(row))
    }.padding({ left: 12, right: 4 }).width('100%').borderRadius(14)
    .backgroundColor(this.book.current === row.id ? Theme.mint : Theme.paper)
  }

  build() {
    Column({ space: 7 }) {
      Row({ space: 7 }) {
        Row({ space: 5 }) {
          Image($r('app.media.ic_book')).width(16).height(16).colorFilter(Theme.tint(Theme.accent))
          Text(this.opened ? '收起目录' : '对话目录').fontSize(14).fontColor(Theme.accent)
          Image($r('app.media.ic_right')).width(12).height(12).rotate({ angle: this.opened ? -90 : 90 })
        }.height(32).id('threadDirectory').onClick(() => this.toggle(false))
        if (this.today) {
          Row({ space: 4 }) {
            Image($r('app.media.ic_calendar')).width(16).height(16).colorFilter(Theme.tint(Theme.accent))
            Text(this.book.day === this.today ? '今天' : this.book.day.slice(5)).fontSize(13).fontColor(Theme.ink)
          }.height(32).padding({ left: 8, right: 8 }).borderRadius(14).backgroundColor(Theme.white)
          .id('threadCalendar').onClick(() => this.toggle(true))
        }
        Blank()
        Button('＋ 开启新对话').id('newThread').height(32).fontSize(13).fontColor(Theme.accent)
          .backgroundColor(Theme.mint).padding({ left: 11, right: 11 }).onClick(() => this.open(''))
      }.width('100%')
      if (this.opened) {
        Scroll() {
          Column({ space: 7 }) {
            if (this.calendar) {
              this.datePicker()
            } else {
              Row() {
                Text((this.today ? this.selected : '这篇日记') + '  ·  ' + this.windows.length + ' 段对话')
                  .fontSize(13).fontColor(Theme.soft)
                Blank()
                if (this.today) {
                  Text('按日期查找').fontSize(13).fontColor(Theme.accent).onClick(() => this.calendar = true)
                }
              }.width('100%').height(26)
              if (!this.windows.length) {
                Text('聊完第一轮，就会在这里留下一页。').fontSize(14).fontColor(Theme.soft).padding(10)
              }
              ForEach(this.windows, (row: Conversation) => {
                this.item(row)
              }, (row: Conversation) => row.id + '-' + row.turns.length)
            }
          }.width('100%')
        }.width('100%').constraintSize({ maxHeight: '42%' }).scrollBar(BarState.Auto)
      }
    }.width('100%').padding({ left: 18, right: 16, bottom: 8 }).enabled(!this.busy)
  }
}
