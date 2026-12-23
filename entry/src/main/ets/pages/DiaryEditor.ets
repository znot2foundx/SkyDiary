import { Landscape } from '../model/Landscape';
import { AtmosphereLayer } from '../components/AtmosphereLayer';
import { AtmosphereViewModel } from '../viewmodel/AtmosphereViewModel';
import { Diary, EditorArgs, parseTags } from '../model/Diary';
import { rankedTags, TagCount } from '../model/Review';
import { Draft, WritingSource, WritingArgs, appendText } from '../model/Writing';
import { weatherKind, weatherOnDate } from '../model/Sky';
import { DiaryViewModel } from '../viewmodel/DiaryViewModel';
import { IconButton, SkyPicker, TopBar } from '../components/Common';
import { dailyPrompt, dateFromKey, dayKey, prettyDay } from '../utils/Calendar';
import { Theme } from '../constants/Theme';
import { notice } from '../utils/Notice';
import { DiaryPhoto } from '../components/DiaryPhoto';

@ComponentV2
export struct DiaryEditor {
  @Param active: boolean = true;
  @Local photo: string | undefined = undefined;
  @Local pickingPhoto: boolean = false;
  @Param live: Landscape = new Landscape();
  @Param paper: string = Theme.paper;
  @Require @Param atmosphere: AtmosphereViewModel;
  @Require @Param vm: DiaryViewModel;
  @Require @Param args: EditorArgs;
  @Require @Param stack: NavPathStack;
  @Local title: string = '';
  @Local content: string = '';
  @Local weather: string = '';
  @Local tags: string = '';
  @Local pickingTags: boolean = false;

  @Computed
  get suggestions(): TagCount[] {
    const selected = parseTags(this.tags);
    if (selected.length >= 3) return [];
    return rankedTags(this.vm.entries).filter((t: TagCount) => !selected.includes(t.label)).slice(0, 5);
  }
  @Local pinned: boolean = false;
  @Local date: string = dayKey();
  @Local recovery: Draft | undefined = undefined;
  @Local hint: string = '';
  @Local closing: boolean = false;
  @Local visible: boolean = true;
  @Local selection: string = '';
  private selectionStart: number = 0;
  private slot: string = '';
  private timer: number = -1;
  private revision: number = 0;
  private lastCopy: string = '';
  private lastPhoto: string | undefined = undefined;
  private ready: boolean = false;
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
    this.slot = original ? 'edit-' + original.id : 'new-' + Date.now();
    if (this.args.seed) {
      this.restore(this.args.seed);
    } else {
      this.recovery = this.vm.drafts.find((d: Draft) => original ? d.diaryId === original.id :
        d.diaryId === 0 && d.date === this.date);
    }
    this.ready = true;
    if (this.args.seed && !this.args.seed.key) this.schedule();
  }

  private restore(draft: Draft): void {
    this.photo = draft.photo;
    if (draft.key) this.slot = draft.key;
    this.title = draft.title;
    this.content = draft.content;
    this.tags = draft.tags;
    this.weather = draft.weather;
    this.date = draft.date;
    this.pinned = draft.pinned;
    this.recovery = undefined;
    this.hint = draft.key ? '已恢复本机草稿' : '请核对内容后保存';
  }

  private changed(): boolean {
    return this.photo !== undefined || this.title !== this.initial.title || this.content !== this.initial.content ||
      this.weather !== this.initial.weather || this.date !== this.initial.date ||
      this.tags !== this.initial.tags.join(' ') || this.pinned !== this.initial.pinned;
  }

  private cancelTimer(): void {
    if (this.timer >= 0) clearTimeout(this.timer);
    this.timer = -1;
  }

  @Monitor('active')
  private flushWhenHidden(): void {
    if (!this.active) this.flush();
  }

  @Monitor('title', 'content', 'date', 'weather', 'tags', 'pinned', 'photo')
  private schedule(): void {
    if (!this.ready || this.closing || this.recovery) return;
    this.cancelTimer();
    this.timer = setTimeout(() => this.flush(), 650);
  }

  private async flush(): Promise<void> {
    this.cancelTimer();
    if (!this.ready || this.closing || this.recovery) return;
    const draft = new Draft();
    draft.key = this.slot;
    draft.diaryId = this.args.id;
    draft.title = this.title;
    draft.content = this.content;
    draft.tags = this.tags;
    draft.weather = this.weather;
    draft.date = this.date;
    draft.pinned = this.pinned;
    const changed = this.changed();
    const copy = changed ? JSON.stringify(draft) : '';
    if (copy === this.lastCopy && this.lastPhoto === this.photo &&
      (changed || !this.vm.drafts.some((d: Draft) => d.key === this.slot))) return;
    draft.photo = this.photo;
    this.lastPhoto = this.photo;
    const token = ++this.revision;
    this.lastCopy = copy;
    draft.changed = Date.now();
    try {
      await this.vm.changeDraft(this.slot, changed ? draft : undefined);
      if (token === this.revision) this.hint = changed ? '草稿已加密暂存' : '';
    } catch {
      if (token === this.revision) {
        this.lastCopy = 'retry';
        this.hint = '暂存失败，请手动保存';
      }
    }
  }

  private source(): WritingSource {
    const source = new WritingSource();
    source.draftKey = this.slot;
    source.diaryId = this.initial.id;
    source.version = this.initial.updatedAt;
    source.body = this.content;
    source.selection = this.selection;
    source.editorIndex = this.stack.size() - 1;
    const start = this.selection ? this.selectionStart : 0;
    const selected = this.selection || this.content;
    source.write = (expected: string, revised: string): boolean => {
      if (this.closing || this.content !== expected || revised.length > 10000) return false;
      this.content = revised;
      this.selection = '';
      source.body = revised;
      source.selection = '';
      return true;
    };
    source.replace = (original: string, revised: string): boolean => {
      if (!source.write || original.trim() !== selected.trim() || !revised.trim() ||
        this.content.slice(start, start + selected.length) !== selected) return false;
      return source.write(source.body, this.content.slice(0, start) + revised.trim() + this.content.slice(start + selected.length));
    };
    source.insert = (text: string): boolean => {
      if (this.closing || this.content !== source.body) return false;
      try {
        this.content = appendText(this.content, text);
        this.selection = '';
        return true;
      } catch {
        return false;
      }
    };
    return source;
  }

  private assist(scene: string): void {
    if (this.vm.writing || this.closing || this.recovery || this.pickingPhoto) return;
    const source = this.source();
    this.getUIContext().getFocusController().clearFocus();
    if (scene === 'tree') this.stack.pushPathByName('tree', source);
    else this.stack.pushPathByName('writing', new WritingArgs(scene, source));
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

  private async discard(): Promise<void> {
    if (this.closing) return;
    this.cancelTimer();
    this.closing = true;
    try {
      await this.vm.changeDraft(this.slot);
      this.stack.pop();
    } catch {
      this.closing = false;
      notice(this.getUIContext(), '草稿未能清除，请稍后再试');
    }
  }

  private exitEditor(): void {
    if (this.vm.writing || this.closing || this.pickingPhoto) return;
    if (this.recovery) {
      this.stack.pop();
      return;
    }
    if (!this.changed()) {
      this.discard();
      return;
    }
    this.getUIContext().showAlertDialog({
      title: '这次编辑还没保存',
      message: '可以把草稿留在本机，稍后从日记页继续写。',
      buttons: [
        { value: '继续写', action: () => {} },
        { value: '保留草稿', action: () => this.leaveDraft() },
        { value: this.initial.id ? '放弃修改' : '放弃草稿和对话', fontColor: Theme.red, action: () => this.discard() }
      ]
    });
  }

  private async leaveDraft(): Promise<void> {
    if (this.closing) return;
    this.lastCopy = '';
    const saving = this.flush();
    this.closing = true;
    await saving;
    if (this.lastCopy === 'retry') {
      this.closing = false;
      return;
    }
    this.stack.pop();
  }

  private async save(): Promise<void> {
    if (this.vm.writing || this.closing || this.recovery || this.pickingPhoto) {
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
    entry.letter = this.initial.letter;
    entry.letterVersion = this.initial.letterVersion;
    this.cancelTimer();
    this.closing = true;
    try {
      await this.vm.save(entry, this.slot, this.photo);
    } catch {
      this.closing = false;
      this.schedule();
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
      Stack() {
        if (this.visible) {
          AtmosphereLayer({ vm: this.atmosphere, live: this.live, active: this.active })
        }
        Column() {
          Column() {
            Row() {
              TopBar({ title: this.args.id ? '编辑日记' : '写日记', back: () => this.exitEditor(),
                hold: () => this.atmosphere.dismiss() })
              Blank()
              IconButton({ icon: $r('app.media.ic_tree'), label: '树洞', tint: Theme.accent,
                action: () => this.assist('tree') })
              Button(this.vm.writing ? '保存中' : '保存').height(38).fontSize(15)
                .backgroundColor(Theme.accent).enabled(!this.vm.writing && !this.closing && !this.recovery && !this.pickingPhoto).onClick(() => this.save())
            }.width('100%').padding({ left: 5, right: Theme.edge, top: 8, bottom: 8 })
          }.width('100%').backgroundColor(this.atmosphere.current ? '#ECF7FAFA' : Color.Transparent)
          .borderRadius({ bottomLeft: 23, bottomRight: 23 })
          if (this.recovery) {
            Column({ space: 14 }) {
              Image($r('app.media.ic_book')).width(35).height(35)
              Text('要继续上次的草稿吗？').fontSize(20).fontWeight(FontWeight.Medium).fontColor(Theme.ink)
              Text(this.recovery.title || this.recovery.content || this.recovery.date).maxLines(3)
                .textOverflow({ overflow: TextOverflow.Ellipsis }).fontSize(15).lineHeight(24).fontColor(Theme.soft)
              Button('恢复草稿').backgroundColor(Theme.accent).onClick(() => {
                if (this.recovery) this.restore(this.recovery);
              })
              Button(this.args.id ? '返回详情' : '另写一篇').backgroundColor(Theme.mint).fontColor(Theme.accent)
                .onClick(() => {
                  if (this.args.id) this.stack.pop();
                  else this.recovery = undefined;
                })
            }.padding(24).width('90%').backgroundColor(Theme.white).borderRadius(22).margin({ top: 36 })
          } else {
            Scroll() {
              Column({ space: 16 }) {
                Column({ space: 8 }) {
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
                }.width('100%').padding({ left: 5, right: 5, top: 5, bottom: 10 }).margin({ top: 5 })
                .backgroundColor(this.atmosphere.current ? '#E8FFFFFF' : Color.Transparent).borderRadius(20)
                Column() {
                  TextInput({ text: this.title, placeholder: '标题（选填）' })
                    .id('diaryTitle').height(60).fontSize(22).fontWeight(FontWeight.Bold).fontColor(Theme.ink)
                    .padding(0).backgroundColor(Color.Transparent).maxLength(60).caretColor(Theme.accent)
                    .onChange((value: string) => this.title = value)
                  Divider().color(Theme.line)
                  TextInput({ text: this.tags, placeholder: '# 标签   用空格分隔，最多 3 个' })
                    .id('diaryTags').height(44).fontSize(14).fontColor(Theme.accent).padding(0)
                    .backgroundColor(Color.Transparent).maxLength(60).caretColor(Theme.accent)
                    .onFocus(() => this.pickingTags = true)
                    .onChange((value: string) => this.tags = value)
                  if (this.pickingTags && this.suggestions.length) {
                    Scroll() {
                      Row({ space: 7 }) {
                        ForEach(this.suggestions, (item: TagCount) => {
                          Text('#' + item.label).fontSize(13).fontColor(Theme.accent)
                            .height(32).padding({ left: 10, right: 10 }).backgroundColor(Theme.mint).borderRadius(14)
                            .onClick(() => this.tags = parseTags(this.tags).concat([item.label]).join(' '))
                        }, (item: TagCount) => item.label)
                      }
                    }.scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off)
                    .width('100%').align(Alignment.Start).margin({ bottom: 8 })
                  }
                  Divider().color(Theme.line)
                  DiaryPhoto({ vm: this.vm, diaryId: this.initial.id, version: this.initial.updatedAt,
                    editable: true, pending: this.photo, busy: (value: boolean) => this.pickingPhoto = value,
                    change: (value: string | undefined) => {
                      this.photo = value;
                      this.flush();
                    } })
                  TextArea({ text: this.content,
                    placeholder: this.date === dayKey() ? dailyPrompt(this.date) : '那天，有什么想记住的瞬间？' })
                    .onFocus(() => this.pickingTags = false)
                    .onTextSelectionChange((start: number, end: number) => {
                      // 键盘收起时系统会折叠选区，保留刚选的范围直到取消、编辑或进入预览。
                      if (end > start) {
                        this.selectionStart = start;
                        this.selection = this.content.slice(start, end);
                      }
                    })
                    .id('diaryBody').fontSize(17).lineHeight(30).fontColor(Theme.ink).caretColor(Theme.accent)
                    .backgroundColor(Color.Transparent).maxLength(10000).constraintSize({ minHeight: 280 })
                    .padding({ top: 16, bottom: 16, left: 0, right: 0 }).onChange((value: string) => {
                      this.content = value;
                      this.selection = '';
                    })
                  Row() {
                    Text(this.hint).fontSize(12).fontColor(Theme.soft)
                    Blank()
                    Text(this.content.length + ' / 10000').fontSize(12).fontColor(Theme.faint)
                  }.width('100%')
                }.padding({ left: 18, right: 18, bottom: 15 })
                .backgroundColor(this.atmosphere.current ? '#E0' + this.atmosphere.paper.slice(1) : Theme.white)
                .borderRadius(Theme.corner).width('100%')
              }.padding({ left: Theme.edge, right: Theme.edge, bottom: 22 })
              .width('100%').alignItems(HorizontalAlign.Start)
            }.layoutWeight(1).align(Alignment.Top).scrollBar(BarState.Off).enabled(!this.closing)
            Row({ space: 10 }) {
              if (this.selection) {
                Text('取消选段').fontSize(14).fontColor(Theme.accent).height(38).onClick(() => this.selection = '')
              } else {
                Image($r('app.media.ic_tree')).width(23).height(23).colorFilter(Theme.tint(Theme.accent))
                Text('晴空').fontSize(15).fontColor(Theme.accent)
              }
              Blank()
              Button(this.selection ? '聊聊选段' : '聊聊这页').fontSize(14).height(38).backgroundColor(Theme.mint)
                .fontColor(Theme.accent).onClick(() => this.assist('excerpt'))
              Button(this.selection ? '润色选段' : '润色').fontSize(14).height(38).backgroundColor(Theme.sand)
                .fontColor(Theme.ink).onClick(() => this.assist('polish'))
            }.width('100%').padding({ left: 22, right: 20, top: 8, bottom: 10 })
            .backgroundColor(this.atmosphere.current ? '#F2F7FAFA' : Color.Transparent)
            .borderRadius({ topLeft: 23, topRight: 23 }).enabled(!!this.content.trim() && !this.closing)
          }
        }.width('100%').height('100%')
      }.width('100%').height('100%').backgroundColor(this.paper)
    }.hideTitleBar(true).onWillShow(() => {
      this.visible = true;
    }).onWillHide(() => {
      this.visible = false;
      this.atmosphere.reset();
      this.selection = '';
      this.flush();
    }).onWillDisappear(() => {
      this.cancelTimer();
      this.ready = false;
    }).onBackPressed(() => {
      this.exitEditor();
      return true;
    })
  }
}
