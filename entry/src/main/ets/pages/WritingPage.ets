import { TopBar } from '../components/Common';
import { Theme } from '../constants/Theme';
import { ChatTurn } from '../model/Chat';
import { EditorArgs } from '../model/Diary';
import { Draft, WritingArgs, MAX_SOURCE, MAX_LETTER_NOTE, draftFromText, fromSelection, storyRows, reviewChange } from '../model/Writing';
import { dayKey } from '../utils/Calendar';
import { notice } from '../utils/Notice';
import { WritingViewModel } from '../viewmodel/WritingViewModel';
import { DiaryViewModel } from '../viewmodel/DiaryViewModel';
import { ChatViewModel } from '../viewmodel/ChatViewModel';
import { ProviderConfig } from '../model/Provider';

@ComponentV2
export struct WritingPage {
  @Require @Param args: WritingArgs;
  @Require @Param diary: DiaryViewModel;
  @Require @Param chat: ChatViewModel;
  @Require @Param sharing: boolean;
  private recipient?: ProviderConfig;
  @Require @Param stack: NavPathStack;
  @Param weather: string = '';
  @Local vm: WritingViewModel = new WritingViewModel();
  @Local selected: number[] = [];
  @Local material: string = '';
  @Local note: string = '';
  @Local preview: boolean = false;
  @Local revision: boolean = false;
  @Local saving: boolean = false;
  private scroller: Scroller = new Scroller();

  aboutToAppear(): void {
    this.recipient = this.chat.target();
    this.material = this.args.source.selection || this.args.source.body;
    this.preview = this.args.scene !== 'draft';
  }

  @Computed
  get title(): string {
    switch (this.args.scene) {
      case 'draft': return '整理成草稿';
      case 'letter': return '晴空回信';
      case 'polish': return '润色日记';
      default: return '写作助手';
    }
  }

  @Computed
  get ready(): boolean {
    return (this.sharing || this.args.scene === 'draft') && !!this.material.trim() &&
      this.material.length <= MAX_SOURCE && this.note.length <= MAX_LETTER_NOTE;
  }

  @Computed
  get caution(): string {
    if (!this.vm.result || this.args.scene === 'letter') return '';
    return reviewChange(this.material, this.args.scene === 'draft' ? this.generated.content : this.vm.result);
  }

  @Computed
  get generated(): Draft {
    return draftFromText(this.vm.result);
  }

  private toggle(index: number): void {
    this.selected = this.selected.includes(index) ? this.selected.filter((i: number) => i !== index) :
      this.selected.concat([index]);
    this.material = fromSelection(this.args.turns, this.selected);
  }

  private current(): boolean {
    const src = this.args.source;
    return !src.diaryId || this.diary.find(src.diaryId)?.updatedAt === src.version;
  }

  private async submit(): Promise<void> {
    if (!this.ready || this.vm.waiting || !this.preview) return;
    if (!this.current()) {
      notice(this.getUIContext(), '原日记已变化，请从详情重新打开');
      return;
    }
    this.getUIContext().getFocusController().clearFocus();
    if (this.chat.target() !== this.recipient) {
      notice(this.getUIContext(), '接收方已改变，请重新打开预览');
      return;
    }
    await this.vm.submit(this.args.scene, this.material, '', this.recipient, this.revision, this.note);
    this.scroller.scrollEdge(Edge.Top);
  }

  private newDiary(): void {
    const args = new EditorArgs(0, dayKey(), this.weather);
    const draft = this.generated;
    draft.date = args.date;
    draft.weather = args.weather;
    args.seed = draft;
    this.stack.replacePathByName('edit', args);
  }

  private insert(): void {
    const src = this.args.source;
    const text = this.args.scene === 'draft' ? this.generated.content : this.vm.result;
    if (src.editorIndex >= 0 && src.insert && src.insert(text)) {
      this.stack.popToIndex(src.editorIndex);
      return;
    }
    notice(this.getUIContext(), '正文已变化或超过 10000 字，原稿已保留');
  }

  private confirmReplace(): void {
    this.getUIContext().showAlertDialog({
      title: this.args.source.selection ? '用润色稿替换选段？' : '用润色稿替换原文？',
      message: this.caution + '替换后可继续修改，点保存才会更新正式日记。',
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: { value: '替换', action: () => {
        const src = this.args.source;
        if (src.replace && src.replace(this.material, this.vm.result)) this.stack.popToIndex(src.editorIndex);
        else notice(this.getUIContext(), '原稿已变更或字数超限，未替换');
      } }
    });
  }

  private async saveLetter(): Promise<void> {
    if (this.saving || !this.current() || !this.vm.result) return;
    const src = this.args.source;
    this.saving = true;
    try {
      await this.diary.saveLetter(src.diaryId, src.version, this.vm.result);
      notice(this.getUIContext(), '回信已存入日记详情');
      this.stack.pop();
    } catch {
      notice(this.getUIContext(), '回信保存失败，原日记不受影响');
    } finally {
      this.saving = false;
    }
  }

  private keepLetter(): void {
    if (!this.diary.find(this.args.source.diaryId)?.letter) {
      this.saveLetter();
      return;
    }
    this.getUIContext().showAlertDialog({
      title: '替换上次的回信？', message: '每篇日记可以保留一封晴空回信。',
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: { value: '替换', action: () => this.saveLetter() }
    });
  }

  @Builder
  chooser() {
    Text('选几句，写成今天的一页').fontSize(21).fontWeight(FontWeight.Medium).fontColor(Theme.ink)
    Text('只列出你发过的话。可以先跳过换景和简短应答，再逐条调整。').fontSize(14).lineHeight(23).fontColor(Theme.soft)
    Row({ space: 10 }) {
      Button('帮我选生活片段').height(35).fontSize(14).fontColor(Theme.accent).backgroundColor(Theme.mint)
        .onClick(() => {
          this.selected = storyRows(this.args.turns);
          this.material = fromSelection(this.args.turns, this.selected);
          if (!this.selected.length) notice(this.getUIContext(), '没有找到合适的片段，可以手动选择');
        })
      if (this.selected.length) {
        Text('清除选择').fontSize(14).fontColor(Theme.soft).onClick(() => {
          this.selected = [];
          this.material = '';
        })
      }
    }
    ForEach(this.args.turns, (turn: ChatTurn, i: number) => {
      Row({ space: 12 }) {
        Row() {
          if (this.selected.includes(i)) {
            Image($r('app.media.ic_check')).width(16).height(16).colorFilter(Theme.tint(Theme.white))
          }
        }.width(23).height(23).borderRadius(12).border({ width: 1, color: Theme.accent })
        .backgroundColor(this.selected.includes(i) ? Theme.accent : Color.Transparent).justifyContent(FlexAlign.Center)
        Text(turn.question).fontColor(Theme.ink).fontSize(15).lineHeight(24).layoutWeight(1)
      }.width('100%').padding(17).borderRadius(18)
      .backgroundColor(this.selected.includes(i) ? Theme.mint : Theme.white).onClick(() => this.toggle(i))
    }, (turn: ChatTurn) => turn.time.toString())
  }

  @Builder
  confirmSource() {
    Column({ space: 10 }) {
      Row({ space: 9 }) {
        Image($r('app.media.ic_lock')).height(17).width(17).colorFilter(Theme.tint(Theme.accent))
        Text('仅这一次').fontColor(Theme.accent).fontSize(15).fontWeight(FontWeight.Medium)
      }
      if (!this.sharing && this.args.scene !== 'draft') {
        Text('已禁止分享日记内容。若要使用，请在“我的 → 数据与隐私”中开启。')
          .fontColor(Theme.red).fontSize(14).lineHeight(23)
      } else {
        Text('确认后，只将' + (this.args.scene === 'letter' ? '下方日记和补充内容' : '下方文字') +
          '发送给' + (this.chat.receiver || '相连电脑上的本地 AI') + '。不会写入树洞聊天记录。')
          .fontColor(Theme.soft).fontSize(14).lineHeight(23)
      }
    }.width('100%').padding(17).alignItems(HorizontalAlign.Start).backgroundColor(Theme.mint).borderRadius(18)
    Row() {
      Text('本次分享').fontSize(16).fontWeight(FontWeight.Medium).fontColor(Theme.ink)
      Blank()
      if (this.args.scene === 'draft') {
        Text('重新选择').fontSize(14).fontColor(Theme.accent).onClick(() => this.preview = false)
      } else {
        if (this.args.source.selection) {
          Text('选段').fontSize(14).fontColor(Theme.accent).margin({ right: 16 })
            .onClick(() => this.material = this.args.source.selection)
        }
        Text('恢复全文').fontSize(14).fontColor(Theme.accent).onClick(() => this.material = this.args.source.body)
      }
    }.width('100%').height(30)
    TextArea({ text: this.material, placeholder: '在这里留下想分享的片段' })
      .id('sourcePreview').padding(16).constraintSize({ minHeight: 124, maxHeight: this.args.scene === 'letter' ? 202 : 240 })
      .lineHeight(26).fontSize(16).fontColor(Theme.ink).backgroundColor(Theme.white).borderRadius(18)
      .onChange((value: string) => this.material = value)
    Text(this.material.length > MAX_SOURCE ? '超出 1200 字，请删减到想分享的片段。' :
      '这里的修改不会改变原文。').fontSize(13).fontColor(this.material.length > MAX_SOURCE ? Theme.red : Theme.soft)
    if (this.args.scene === 'letter') {
      Column({ space: 9 }) {
        Row({ space: 8 }) {
          Text('还想告诉晴空').fontSize(16).fontWeight(FontWeight.Medium).fontColor(Theme.ink)
          Text('选填').fontSize(12).fontColor(Theme.accent).padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .backgroundColor(Theme.mint).borderRadius(10)
          Blank()
          Text(this.note.length + ' / ' + MAX_LETTER_NOTE).fontSize(13)
            .fontColor(this.note.length > MAX_LETTER_NOTE ? Theme.red : Theme.soft)
        }.width('100%')
        TextArea({ text: this.note, placeholder: '后来又发生了什么？也可以说说你最想聊的那一处。' })
          .id('letterNote').padding(15).constraintSize({ minHeight: 98, maxHeight: 152 })
          .fontSize(15).lineHeight(24).fontColor(Theme.ink).placeholderColor(Theme.soft)
          .backgroundColor(Theme.white).borderRadius(18).onChange((value: string) => this.note = value)
        Text(this.note.length > MAX_LETTER_NOTE ? '补充内容请删减至 300 字以内。' : '只用于这封回信，不会加进日记正文。')
          .fontSize(13).fontColor(this.note.length > MAX_LETTER_NOTE ? Theme.red : Theme.soft)
      }.width('100%').alignItems(HorizontalAlign.Start)
    } else {
      Row({ space: 12 }) {
        Column({ space: 3 }) {
          Text('换个写法').fontSize(15).fontColor(Theme.ink)
          Text('打散原来的句式，重新组织段落。').fontSize(13).lineHeight(19).fontColor(Theme.soft)
        }.alignItems(HorizontalAlign.Start).layoutWeight(1)
        Toggle({ type: ToggleType.Switch, isOn: this.revision }).selectedColor(Theme.accent)
          .onChange((value: boolean) => this.revision = value)
      }.width('100%').padding(14).backgroundColor(Theme.white).borderRadius(18)
    }
  }

  @Builder
  answer() {
    Column({ space: 15 }) {
      Row({ space: 10 }) {
        Image(this.args.scene === 'letter' ? $r('app.media.weather_sun') : $r('app.media.weather_part'))
          .width(30).height(30)
        Text(this.args.scene === 'draft' ? this.generated.title : this.args.scene === 'polish' ? '润色后的文字' :
          this.args.scene === 'letter' ? '写给这一天的你' : '晴空').fontSize(19).fontWeight(FontWeight.Medium)
          .fontColor(Theme.ink).layoutWeight(1)
      }.width('100%')
      Divider().color(Theme.line)
      Text(this.args.scene === 'draft' ? this.generated.content : this.vm.result)
        .fontSize(17).lineHeight(31).fontColor(Theme.ink).copyOption(CopyOptions.InApp)
      if (this.args.scene === 'letter') {
        Text('晴空').textAlign(TextAlign.End).width('100%').fontColor(Theme.accent).fontSize(15)
      }
    }.width('100%').alignItems(HorizontalAlign.Start).padding(21)
    .backgroundColor(this.args.scene === 'letter' ? '#FFFCF4' : Theme.white).borderRadius(22)
    if (this.caution) {
      Text(this.caution).fontSize(14).lineHeight(22).fontColor('#81451F')
        .padding(12).width('100%').backgroundColor(Theme.sand).borderRadius(14)
    } else {
      Text('AI 生成，长按可复制。请核对内容，原文仍保留。').fontSize(13).fontColor(Theme.soft)
    }
    Text('本次分享').fontSize(15).fontColor(Theme.accent).fontWeight(FontWeight.Medium)
    Text(this.material).fontSize(15).lineHeight(25).fontColor(Theme.soft).copyOption(CopyOptions.InApp)
    if (this.args.scene === 'letter' && this.note.trim()) {
      Text('给晴空的补充').fontSize(15).fontColor(Theme.accent).fontWeight(FontWeight.Medium)
      Text(this.note.trim()).fontSize(15).lineHeight(25).fontColor(Theme.soft)
    }
    if (this.args.scene !== 'letter' &&
      (this.args.scene === 'draft' ? this.generated.content : this.vm.result).replace(/[，。！？、\s]/g, '') ===
        this.material.replace(/[，。！？、\s]/g, '')) {
      Text('这一版改动很少。可以返回调整，换个写法再试。').fontSize(13).fontColor(Theme.soft)
    }
    Button('返回调整').fontSize(14).fontColor(Theme.accent).backgroundColor(Theme.mint)
      .onClick(() => this.vm.reset()).enabled(!this.saving)
  }

  @Builder
  actions() {
    Row({ space: 10 }) {
      if (this.vm.waiting) {
        LoadingProgress().height(23).width(23).color(Theme.accent)
        Text('晴空正在读…').fontSize(15).fontColor(Theme.soft).layoutWeight(1)
        Button('停止').fontColor(Theme.ink).backgroundColor(Theme.sand).onClick(() => this.vm.reset())
      } else if (this.vm.result) {
        if (this.args.source.insert) {
          Button('追加到文末').fontSize(15).backgroundColor(Theme.accent).layoutWeight(1)
            .onClick(() => this.insert())
        }
        if (this.args.scene === 'draft') {
          Button('新建日记').fontSize(15).backgroundColor(Theme.accent).layoutWeight(1).onClick(() => this.newDiary())
        } else if (this.args.scene === 'letter') {
          Button('保存这封回信').fontSize(15).backgroundColor(Theme.accent).layoutWeight(1)
            .enabled(!this.saving).onClick(() => this.keepLetter())
        } else if (this.args.scene === 'polish' && this.args.source.replace &&
          this.material.trim() === (this.args.source.selection || this.args.source.body).trim()) {
          Button(this.args.source.selection ? '替换选段' : '替换原文').fontSize(15).backgroundColor(Theme.accent).layoutWeight(1)
            .onClick(() => this.confirmReplace())
        }
      } else {
        Text(this.material.length + ' / ' + MAX_SOURCE).fontSize(13)
          .fontColor(this.material.length > MAX_SOURCE ? Theme.red : Theme.soft)
        Blank()
        Button('取消').fontSize(14).fontColor(Theme.accent).backgroundColor(Theme.mint).onClick(() => this.stack.pop())
        if (!this.preview) {
          Button('预览').fontSize(15).backgroundColor(Theme.accent).enabled(this.selected.length > 0)
            .onClick(() => {
              this.preview = true;
              this.scroller.scrollEdge(Edge.Top);
            })
        } else {
          Button('确认并发送').fontSize(15).backgroundColor(Theme.accent).enabled(this.ready)
            .onClick(() => this.submit())
        }
      }
    }.width('100%').padding({ left: 18, right: 18, top: 10, bottom: 12 })
  }

  build() {
    NavDestination() {
      Column() {
        Row() {
          TopBar({ title: this.title, back: () => {
            if (!this.saving) this.stack.pop();
          } })
        }.width('100%').padding(8)
        Scroll(this.scroller) {
          Column({ space: 14 }) {
            if (this.vm.result) {
              this.answer()
            } else if (this.preview) {
              this.confirmSource()
            } else {
              this.chooser()
            }
          }.width('100%').padding({ left: 18, right: 18, bottom: 18 })
          .alignItems(HorizontalAlign.Start).enabled(!this.vm.waiting)
        }.layoutWeight(1).scrollBar(BarState.Off).align(Alignment.Top)
        if (this.vm.error) {
          Text(this.vm.error).fontSize(14).fontColor(Theme.red).margin({ left: 18, right: 18 })
        }
        this.actions()
      }.width('100%').height('100%').backgroundColor(Theme.paper)
    }.hideTitleBar(true).onBackPressed(() => this.saving).onWillDisappear(() => {
      this.vm.reset();
    })
  }
}
