import { Diary, EditorArgs, parseTags } from '../model/Diary';
import { weatherKind, weatherOnDate } from '../model/Sky';
import { DiaryViewModel } from '../viewmodel/DiaryViewModel';
import { IconButton, SkyPicker, TopBar } from '../components/Common';
import { dailyPrompt, dateFromKey, dayKey, prettyDay } from '../utils/Calendar';
import { Theme } from '../constants/Theme';
import { notice } from '../utils/Notice';

@ComponentV2
export struct DiaryEditor {
  @Require @Param vm: DiaryViewModel;
  @Require @Param args: EditorArgs;
  @Require @Param stack: NavPathStack;
  @Local title: string = '';
  @Local content: string = '';
  @Local weather: string = '';
  @Local tags: string = '';
  @Local pinned: boolean = false;
  @Local date: string = dayKey();
  private initial: Diary = new Diary();

  aboutToAppear(): void {
    const original = this.vm.find(this.args.id);
    if (original) {
      this.initial = original;
    } else {
      this.initial.date = this.args.date || dayKey();
      this.initial.weather = this.initial.date === dayKey() ? this.args.weather : '';
    }
    this.weather = this.initial.weather;
    this.tags = this.initial.tags.join(' ');
    this.pinned = this.initial.pinned;
    this.title = this.initial.title;
    this.content = this.initial.content;
    this.date = this.initial.date;
  }

  private switchDate(): void {
    this.getUIContext().showDatePickerDialog({
      start: new Date(1970, 0, 1),
      end: new Date(),
      selected: dateFromKey(this.date),
      onDateAccept: (value: Date) => {
        if (this.date === dayKey(value)) return;
        this.date = dayKey(value);
        this.weather = this.suggested();
      }
    });
  }

  private suggested(): string {
    return weatherOnDate(this.date, this.initial.date, this.initial.weather, dayKey(), this.args.weather);
  }

  private pickSky(kind: string): void {
    if (weatherKind(this.weather) === kind) {
      this.weather = '';
      return;
    }
    const original = this.suggested();
    this.weather = weatherKind(original) === kind ? original : kind;
  }

  private exitEditor(): void {
    if (this.vm.writing) {
      return;
    }
    if (this.title === this.initial.title && this.content === this.initial.content &&
      this.weather === this.initial.weather && this.date === this.initial.date &&
      this.tags === this.initial.tags.join(' ') && this.pinned === this.initial.pinned) {
      this.stack.pop();
      return;
    }
    this.getUIContext().showAlertDialog({
      title: '放弃这次编辑？',
      message: '离开后，未保存的改动将丢失。',
      primaryButton: { value: '继续写', action: () => {} },
      secondaryButton: { value: '放弃修改', fontColor: Theme.red, action: () => this.stack.pop() }
    });
  }

  private async save(): Promise<void> {
    if (this.vm.writing) {
      return;
    }
    if (!this.content.trim()) {
      notice(this.getUIContext(), '先写下一点内容吧');
      return;
    }
    const tags = parseTags(this.tags);
    if (tags.length > 3 || tags.some((tag: string) => tag.length > 8)) {
      notice(this.getUIContext(), '最多 3 个标签，每个不超过 8 个字');
      return;
    }
    const entry = new Diary();
    entry.id = this.initial.id;
    entry.title = this.title.trim();
    entry.content = this.content.trim();
    entry.date = this.date;
    entry.weather = this.weather;
    entry.tags = tags;
    entry.pinned = this.pinned;
    entry.createdAt = this.initial.createdAt || Date.now();
    entry.updatedAt = Date.now();
    try {
      await this.vm.save(entry);
    } catch {
      notice(this.getUIContext(), '保存失败，文字已保留，请重试');
      return;
    }
    notice(this.getUIContext(), '日记已保存');
    if (this.args.id === 0) {
      this.stack.replacePathByName('detail', entry.id);
    } else {
      this.stack.pop();
    }
  }

  build() {
    NavDestination() {
      Column() {
        Row() {
          TopBar({ title: this.args.id ? '编辑日记' : '写日记', back: () => this.exitEditor() })
          Blank()
          IconButton({ icon: $r('app.media.ic_tree'), label: '树洞', tint: Theme.accent,
            action: () => {
              if (!this.vm.writing) {
                this.getUIContext().getFocusController().clearFocus();
                this.stack.pushPathByName('tree', 0);
              }
            } })
          Button(this.vm.writing ? '保存中' : '保存').height(38).fontSize(15)
            .backgroundColor(Theme.accent).enabled(!this.vm.writing).onClick(() => this.save())
        }.width('100%').padding({ left: 5, right: Theme.edge, top: 8, bottom: 8 })
        Scroll() {
          Column({ space: 16 }) {
            Row() {
              Row({ space: 5 }) {
                Image($r('app.media.ic_calendar')).width(17).height(17)
                Text(this.date.slice(0, 4) + '年' + prettyDay(this.date)).fontSize(14).fontColor(Theme.ink)
                Image($r('app.media.ic_right')).width(13).height(13)
              }.height(42).onClick(() => this.switchDate())
              Blank()
              Row({ space: 3 }) {
                Image(this.pinned ? $r('app.media.ic_pinned') : $r('app.media.ic_pin')).width(17).height(17)
                Text(this.pinned ? '已置顶' : '置顶').fontSize(13).fontColor(Theme.accent)
              }.height(38).padding({ left: 10, right: 10 }).borderRadius(15)
              .backgroundColor(this.pinned ? Theme.sand : Theme.mint).onClick(() => this.pinned = !this.pinned)
            }.width('100%')
            Column({ space: 10 }) {
              SkyPicker({ selected: weatherKind(this.weather), choose: (kind: string) => this.pickSky(kind) })
              Text(this.weather ? this.weather + '    ·    再点一次可取消' : '可选一个天气，留在这一天')
                .fontSize(13).fontColor(Theme.soft)
            }.width('100%')
            Column() {
              TextInput({ text: this.title, placeholder: '标题（选填）' })
                .id('diaryTitle').height(60).fontSize(22).fontWeight(FontWeight.Bold).fontColor(Theme.ink)
                .padding(0).backgroundColor(Color.Transparent).maxLength(60).caretColor(Theme.accent)
                .onChange((value: string) => this.title = value)
              Divider().color(Theme.line)
              TextInput({ text: this.tags, placeholder: '# 标签   用空格分隔，最多 3 个' })
                .id('diaryTags').height(44).fontSize(14).fontColor(Theme.accent).padding(0)
                .backgroundColor(Color.Transparent).maxLength(60).caretColor(Theme.accent)
                .onChange((value: string) => this.tags = value)
              Divider().color(Theme.line)
              TextArea({ text: this.content,
                placeholder: this.date === dayKey() ? dailyPrompt(this.date) : '那天，有什么想记住的瞬间？' })
                .id('diaryBody').fontSize(17).lineHeight(30).fontColor(Theme.ink).caretColor(Theme.accent)
                .backgroundColor(Color.Transparent).maxLength(10000).constraintSize({ minHeight: 280 })
                .padding({ top: 16, bottom: 16, left: 0, right: 0 }).onChange((value: string) => this.content = value)
              Text(this.content.length + ' / 10000').width('100%').textAlign(TextAlign.End)
                .fontSize(12).fontColor(Theme.faint)
            }.padding({ left: 18, right: 18, bottom: 15 }).backgroundColor(Theme.white)
            .borderRadius(Theme.corner).width('100%')
          }.padding({ left: Theme.edge, right: Theme.edge, bottom: 22 })
          .width('100%').alignItems(HorizontalAlign.Start)
        }.layoutWeight(1).align(Alignment.Top).scrollBar(BarState.Off)
      }.width('100%').height('100%').backgroundColor(Theme.paper)
    }.hideTitleBar(true).onBackPressed(() => {
      this.exitEditor();
      return true;
    })
  }
}
