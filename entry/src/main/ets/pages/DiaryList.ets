import { Diary, matchesDiary } from '../model/Diary';
import { JournalFilter } from '../model/Review';
import { SKIES } from '../model/Sky';
import { DiaryViewModel } from '../viewmodel/DiaryViewModel';
import { EntryCard, EmptyJournal } from '../components/Common';
import { Theme } from '../constants/Theme';

@ComponentV2
export struct DiaryList {
  @Require @Param vm: DiaryViewModel;
  @Param initial: JournalFilter = new JournalFilter();
  @Param nested: boolean = false;
  @Event open: (id: number) => void = () => {};
  @Event create: () => void = () => {};
  @Event drafts: () => void = () => {};
  @Local keyword: string = '';
  @Local filter: string = '';
  @Local cleared: boolean = false;

  private reset(): void {
    this.keyword = '';
    this.filter = '';
    this.cleared = true;
  }

  @Computed
  get results(): Diary[] {
    return this.vm.entries.filter((entry: Diary) => (this.cleared || this.initial.matches(entry)) &&
      matchesDiary(entry, this.keyword, this.filter));
  }

  build() {
    Column({ space: 14 }) {
      Row() {
        if (this.nested && !this.cleared) {
          Row({ space: 6 }) {
            Text(this.initial.tag ? '#' + this.initial.tag : this.initial.date).fontSize(15)
              .fontColor(Theme.accent).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
            Image($r('app.media.ic_close')).width(15).height(15)
          }.layoutWeight(1).height(36).padding({ left: 13, right: 12 }).borderRadius(18)
          .backgroundColor(Theme.mint).onClick(() => this.reset()).accessibilityText('清除筛选')
        } else {
          Text('我的日记').fontSize(23).fontWeight(FontWeight.Bold).fontColor(Theme.ink)
        }
        Blank()
        if (this.vm.drafts.length > 0 && !this.nested) {
          Button('草稿箱 ' + this.vm.drafts.length).fontSize(13).height(36).fontColor(Theme.accent)
            .backgroundColor(Theme.mint).onClick(() => this.drafts())
        } else {
          Text('共 ' + this.results.length + ' 篇').fontSize(14).fontColor(Theme.soft).margin({ left: 10 })
        }
        Button('写日记').height(36).fontSize(14).margin({ left: 12 }).backgroundColor(Theme.accent)
          .onClick(() => this.create())
      }.width('100%')
      Search({ value: this.keyword, placeholder: '搜索文字、标签、天气或日期' })
        .height(46).backgroundColor(Theme.white).fontColor(Theme.ink)
        .onChange((s: string) => this.keyword = s)
      Row({ space: 3 }) {
        ForEach(['', ...SKIES], (value: string) => {
          Button(value || '全部').height(36).fontSize(12).padding(0).layoutWeight(1)
            .fontColor(this.filter === value ? Theme.white : Theme.soft)
            .backgroundColor(this.filter === value ? Theme.accent : Theme.white)
            .onClick(() => this.filter = value)
        })
      }.width('100%')
      if (this.results.length > 0) {
        List({ space: 12 }) {
          ForEach(this.results, (entry: Diary, index: number) => {
            ListItem() {
              Column({ space: 10 }) {
                if (index === 0 || this.results[index - 1].date.slice(0, 7) !== entry.date.slice(0, 7)) {
                  Text(entry.date.slice(0, 4) + ' 年 ' + Number(entry.date.slice(5, 7)) + ' 月')
                    .fontColor(Theme.soft).fontSize(14).fontWeight(FontWeight.Medium)
                }
                EntryCard({ entry: entry, open: this.open })
              }.width('100%').alignItems(HorizontalAlign.Start)
            }
          }, (entry: Diary, index: number) => index + '-' + entry.id + '-' + entry.updatedAt)
        }.layoutWeight(1).width('100%').scrollBar(BarState.Off).contentEndOffset(15)
      } else {
        EmptyJournal({ filtered: this.vm.entries.length > 0, action: () => {
          if (this.vm.entries.length > 0) {
            this.reset();
          } else {
            this.create();
          }
        } })
      }
    }.padding({ top: this.nested ? 4 : 22, left: Theme.edge, right: Theme.edge }).width('100%').height('100%')
  }
}
