import { Diary, EditorArgs } from '../model/Diary';
import { DiaryViewModel } from '../viewmodel/DiaryViewModel';
import { MoodPicker, TopBar } from '../components/Common';
import { dateFromKey, dayKey, prettyDay } from '../utils/Calendar';
import { Theme } from '../constants/Theme';
import { notice } from '../utils/Notice';

@ComponentV2
export struct DiaryEditor {
  @Require @Param vm: DiaryViewModel;
  @Require @Param args: EditorArgs;
  @Require @Param stack: NavPathStack;
  @Local title: string = '';
  @Local content: string = '';
  @Local mood: number = 1;
  @Local date: string = dayKey();
  private initial: Diary = new Diary();

  aboutToAppear(): void {
    const original = this.vm.find(this.args.id);
    if (original) {
      this.initial = original;
    } else {
      this.initial.date = dayKey();
      this.initial.mood = this.args.mood;
      this.initial.weather = this.args.weather;
    }
    this.mood = this.initial.mood;
    this.title = this.initial.title;
    this.content = this.initial.content;
    this.date = this.initial.date;
  }

  private switchDate(): void {
    this.getUIContext().showDatePickerDialog({
      start: new Date(1970, 0, 1),
      end: new Date(),
      selected: dateFromKey(this.date),
      onDateAccept: (value: Date) => this.date = dayKey(value)
    });
  }

  private exitEditor(): void {
    if (this.vm.writing) {
      return;
    }
    if (this.title === this.initial.title && this.content === this.initial.content &&
      this.mood === this.initial.mood && this.date === this.initial.date) {
      this.stack.pop();
      return;
    }
    this.getUIContext().showAlertDialog({
      title: '放弃这次编辑？',
      message: '离开后，未保存的文字和心情将丢失。',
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
    const entry = new Diary();
    entry.id = this.initial.id;
    entry.title = this.title.trim();
    entry.content = this.content.trim();
    entry.date = this.date;
    entry.mood = this.mood;
    // 补写其他日期时，不能用当前天气替代当时的天气。
    entry.weather = this.date === this.initial.date ? this.initial.weather : '';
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
          Button(this.vm.writing ? '保存中' : '保存').height(38).fontSize(15)
            .backgroundColor(Theme.accent).enabled(!this.vm.writing).onClick(() => this.save())
        }.width('100%').padding({ left: 5, right: Theme.edge, top: 8, bottom: 8 })
        Scroll() {
          Column({ space: 16 }) {
            Row({ space: 7 }) {
              Image($r('app.media.ic_calendar')).width(18).height(18).colorFilter(Theme.tint(Theme.accent))
              Text(this.date.slice(0, 4) + '年' + prettyDay(this.date)).fontSize(14).fontColor(Theme.accent)
              Image($r('app.media.ic_right')).width(14).height(14).colorFilter(Theme.tint(Theme.accent))
            }.height(40).onClick(() => this.switchDate())
            MoodPicker({ selected: this.mood, choose: (i: number) => this.mood = i })
            if (this.initial.weather && this.date === this.initial.date) {
              Row({ space: 7 }) {
                Image($r('app.media.ic_cloud')).width(18).height(18).colorFilter(Theme.tint(Theme.soft))
                Text(this.initial.weather).fontSize(14).fontColor(Theme.soft)
              }
            }
            Column() {
              TextInput({ text: this.title, placeholder: '标题（选填）' })
                .id('diaryTitle').height(60).fontSize(22).fontWeight(FontWeight.Bold).fontColor(Theme.ink)
                .padding(0).backgroundColor(Color.Transparent).maxLength(60).caretColor(Theme.accent)
                .onChange((value: string) => this.title = value)
              Divider().color(Theme.line)
              TextArea({ text: this.content, placeholder: '今天，有什么想记住的瞬间？' })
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
