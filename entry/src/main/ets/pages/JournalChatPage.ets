import { Landscape } from '../model/Landscape';
import { ConversationDirectory } from '../components/ConversationDirectory';
import { ChatStamp } from '../components/ChatStamp';
import { TopBar } from '../components/Common';
import { AtmosphereLayer } from '../components/AtmosphereLayer';
import { ChatBubble } from '../components/ChatBubble';
import { ChatForeground } from '../components/ChatForeground';
import { Theme } from '../constants/Theme';
import { ChatTurn, MAX_INPUT } from '../model/Chat';
import { MAX_SOURCE, WritingSource, appendText } from '../model/Writing';
import { sceneForEffect } from '../model/Atmosphere';
import { ChatViewModel } from '../viewmodel/ChatViewModel';
import { DiaryViewModel } from '../viewmodel/DiaryViewModel';
import { JournalChatViewModel } from '../viewmodel/JournalChatViewModel';
import { notice } from '../utils/Notice';

@ComponentV2
export struct JournalChatPage {
  @Require @Param source: WritingSource;
  @Require @Param diary: DiaryViewModel;
  @Require @Param chat: ChatViewModel;
  @Require @Param stack: NavPathStack;
  @Require @Param sharing: boolean;
  @Require @Param active: boolean;
  @Require @Param live: Landscape;
  @Local vm: JournalChatViewModel = new JournalChatViewModel();
  @Local preview: string = '';
  @Local body: string = '';
  @Local editing: boolean = false;
  @Local showPassage: number = 0;
  @Local directoryOpen: boolean = false;
  @Local messageHeight: number = 0;
  @Local compact: boolean = false;
  @Local shown: boolean = true;
  @Local expanded: boolean = false;
  private scroll: Scroller = new Scroller();

  @Monitor('vm.pendingAt')
  private closeCancelledPassage(): void {
    if (!this.vm.pendingAt && this.showPassage && !this.vm.turns.some((turn: ChatTurn) => turn.time === this.showPassage)) {
      this.showPassage = 0;
    }
  }

  aboutToAppear(): void {
    const owner = this.source.diaryId ? 'diary-' + this.source.diaryId : this.source.draftKey;
    this.vm.load(this.diary.conversations(), owner, this.chat);
    this.body = this.source.body;
    this.preview = this.source.selection || this.body;
  }

  @Computed
  get writer(): Resource {
    const scene = sceneForEffect(this.chat.atmosphere.current?.type ?? '', this.live.scene);
    if (/rain|storm/i.test(scene)) return $r('app.media.writer_rain');
    if (/snow/i.test(scene) || (!this.chat.atmosphere.current && this.live.warmth < -0.42)) return $r('app.media.writer_snow');
    if (/night|fog|forest|overcast|sunset/i.test(scene)) return $r('app.media.writer_coat');
    return $r('app.media.writer_sun');
  }

  private allowed(): boolean {
    return this.sharing && (!this.source.diaryId || this.diary.find(this.source.diaryId)?.updatedAt === this.source.version);
  }

  private write(value: string): void {
    if (this.source.write && this.source.write(this.body, value)) {
      this.body = value;
    } else {
      notice(this.getUIContext(), '原稿已变化，请返回编辑器核对');
    }
  }

  private insert(text: string): void {
    try {
      this.write(appendText(this.body, text));
      this.editing = true;
      this.expanded = false;
    } catch {
      notice(this.getUIContext(), '正文最多 10000 字，请精简后再试');
    }
  }

  private submit(): void {
    if (!this.allowed() || this.vm.waiting || !this.vm.input.trim()) return;
    if (!this.vm.snapshot && !this.vm.approve(this.preview, this.chat)) return;
    this.getUIContext().getFocusController().clearFocus();
    this.expanded = false;
    this.vm.send(this.chat, () => this.allowed());
  }

  private choose(id: string): void {
    this.getUIContext().getFocusController().clearFocus();
    this.vm.openWindow(id);
    this.chat.atmosphere.reset();
    this.preview = this.source.selection || this.body;
    this.showPassage = 0;
    this.expanded = false;
    this.editing = false;
    this.scroll.scrollEdge(Edge.Bottom);
  }

  private endSharing(): void {
    this.getUIContext().showAlertDialog({
      title: '结束这段分享？',
      message: '停止分享这段文字，对话仍可在目录回看。已发出的文字无法撤回。',
      primaryButton: { value: '再聊聊', action: () => {} },
      secondaryButton: { value: '结束分享', action: () => {
        this.vm.clear();
        this.chat.atmosphere.reset();
        this.preview = this.source.selection || this.body;
        this.expanded = false;
        this.editing = false;
      } }
    });
  }

  @Builder
  top() {
    Row() {
      TopBar({ title: '聊聊这一段', back: () => this.stack.pop(), hold: () => this.chat.atmosphere.dismiss() })
      Blank()
      if (this.vm.snapshot) {
        Button('结束分享').height(34).fontSize(13).fontColor(Theme.ink).backgroundColor(Theme.white)
          .onClick(() => this.endSharing())
      } else {
        Row({ space: 5 }) {
          Image($r('app.media.ic_lock')).width(15).height(15).colorFilter(Theme.tint(Theme.accent))
          Text('本机加密').fontSize(13).fontColor(Theme.accent)
        }.padding(9).backgroundColor(Theme.white).borderRadius(16)
      }
    }.width('100%').padding({ left: 5, right: 16, top: 8, bottom: 8 })
    .backgroundColor('#EFF4F8F8').borderRadius({ bottomLeft: 22, bottomRight: 22 })
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP])
  }

  @Builder
  invitation() {
    Column({ space: 9 }) {
      Row({ space: 8 }) {
        Image($r('app.media.ic_book')).width(19).height(19).colorFilter(Theme.tint(Theme.accent))
        Text(this.vm.turns.length ? '接着聊 · 确认片段' : '本次分享').fontWeight(FontWeight.Medium).fontSize(16).fontColor(Theme.ink)
        Blank()
        if (this.source.selection) {
          Text('选段').fontSize(13).fontColor(Theme.accent).onClick(() => this.preview = this.source.selection)
        }
        Text('恢复全文').fontSize(13).fontColor(Theme.accent).onClick(() => this.preview = this.body)
      }.width('100%').height(27)
      TextArea({ text: this.preview, placeholder: '留下想分享的片段' }).id('journalPreview')
        .constraintSize({ minHeight: 65, maxHeight: this.compact ? 88 : 142 })
        .fontSize(16).lineHeight(25).fontColor(Theme.ink).backgroundColor('#F2F6F5')
        .padding(12).borderRadius(13).onChange((value: string) => this.preview = value)
      if (this.sharing) {
        Text(this.preview.length > MAX_SOURCE ? '超过 1200 字，请先删减。' :
          '每轮发送此片段和当前对话最近 4 轮。片段和问答随日记在本机加密保存。')
          .fontSize(13).lineHeight(20).fontColor(this.preview.length > MAX_SOURCE ? Theme.red : Theme.soft)
      } else {
        Text('已禁止分享日记，可在“我的 → 数据与隐私”中开启。').fontSize(14).fontColor(Theme.red)
      }
    }.width('100%').padding(15).alignItems(HorizontalAlign.Start).backgroundColor('#F7FFFFFF')
    .borderRadius({ topLeft: 5, topRight: 20, bottomLeft: 20, bottomRight: 20 })
  }

  @Builder
  notebook() {
    if (this.vm.snapshot) {
      Column({ space: 7 }) {
        Row({ space: 8 }) {
          Image($r('app.media.ic_lock')).width(14).height(14).colorFilter(Theme.tint(Theme.accent))
          Text(this.expanded ? '收起分享片段' : this.vm.snapshot).fontSize(14).fontColor(Theme.ink).layoutWeight(1)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(this.expanded ? '收起' : '查看').fontSize(13).fontColor(Theme.accent)
        }.width('100%').height(28).onClick(() => {
          this.expanded = !this.expanded;
          this.editing = false;
        })
        if (this.expanded) {
          Scroll() {
            Text(this.vm.snapshot).fontSize(15).lineHeight(23).fontColor(Theme.ink).width('100%')
          }.constraintSize({ maxHeight: this.compact ? 65 : 145 })
        }
        if (this.editing && this.source.write) {
          TextArea({ text: this.body, placeholder: '接着写下这一页…' }).id('sidePaper')
            .height(this.compact ? 68 : 148).maxLength(10000).fontSize(16).lineHeight(25)
            .padding(10).backgroundColor('#FFFAEF').fontColor(Theme.ink).borderRadius(12)
            .onChange((value: string) => this.write(value))
          Text('正在编辑原稿 · 新文字不会自动发给晴空').fontSize(12).fontColor(Theme.soft)
        }
      }.padding({ left: 14, right: 14, top: 6, bottom: 6 }).width('92%').borderRadius(16)
      .backgroundColor('#F5FFFFFF').margin({ top: 9 })
    }
  }

  @Builder
  passage(time: number, excerpt: string) {
    ChatStamp({ time: time, excerpt: excerpt, expanded: this.showPassage === time,
      reduced: this.chat.atmosphere.reduced,
      toggle: () => this.showPassage = this.showPassage === time ? 0 : time })
  }

  @Builder
  conversation() {
    Scroll(this.scroll) {
      Column({ space: 13 }) {
        if (this.vm.turns.length > this.vm.book.limit) {
          Button('查看更早的对话').height(32).fontSize(13).fontColor(Theme.accent).backgroundColor(Theme.white)
            .onClick(() => this.vm.book.limit += 24)
        }
        ForEach(this.vm.book.visible, (turn: ChatTurn) => {
          Column({ space: 10 }) {
            if (turn.excerpt) {
              this.passage(turn.time, turn.excerpt)
            }
            ChatBubble({ text: turn.question, mine: true, vm: this.chat.atmosphere })
            ChatBubble({ text: turn.answer, mine: false, vm: this.chat.atmosphere })
          }.width('100%')
        }, (turn: ChatTurn) => this.vm.book.current + '-' + turn.time.toString())
        if (!this.vm.snapshot && !this.vm.book.otherModel && !this.vm.loading) {
          this.invitation()
        }
        if (this.vm.pending) {
          Column({ space: 10 }) {
            if (this.vm.pendingExcerpt) {
              this.passage(this.vm.pendingAt, this.vm.pendingExcerpt)
            }
            ChatBubble({ text: this.vm.pending, mine: true, vm: this.chat.atmosphere })
            Text('晴空正在读…').fontSize(14).fontColor(Theme.soft).backgroundColor(Theme.white)
              .padding(10).borderRadius(14).alignSelf(ItemAlign.Start)
          }.width('100%')
        }
      }.width('100%').padding({ left: 17, right: 17, top: 12, bottom: 8 })
      .onSizeChange((_, size: SizeOptions) => {
        this.messageHeight = Number(size.height);
        if (!this.showPassage && this.vm.book.limit === 24) this.scroll.scrollEdge(Edge.Bottom);
      })
    }.id('journalMessages').width('100%').height('100%').clip(true).scrollBar(BarState.Off).align(Alignment.Top)
    .onSizeChange(() => {
      if (!this.showPassage && this.vm.book.limit === 24) this.scroll.scrollEdge(Edge.Bottom);
    })
  }

  @Builder
  dock() {
    Column({ space: 8 }) {
      if (!this.vm.snapshot && !this.compact) {
        Row({ space: 8 }) {
          Button('陪我读读').height(35).fontSize(14).fontColor(Theme.accent).backgroundColor(Theme.mint)
            .onClick(() => this.vm.input = '我想和你分享这一段')
          Button('给点灵感').height(35).fontSize(14).fontColor(Theme.ink).backgroundColor(Theme.sand)
            .onClick(() => this.vm.input = '我想接着写，能给一个具体的小问题吗？')
        }
      } else if (this.vm.snapshot && this.source.write && (!this.compact || this.editing)) {
        Row({ space: 10 }) {
          Button(this.editing ? '收起稿纸' : '边聊边写').fontSize(14).height(34).fontColor(Theme.ink)
            .backgroundColor(Theme.sand).onClick(() => {
              this.getUIContext().getFocusController().clearFocus();
              this.expanded = false;
              this.editing = !this.editing;
            })
          if (this.vm.turns.length && !this.vm.waiting) {
            Button('追加这条回复').fontSize(13).height(34).fontColor(Theme.accent).backgroundColor(Theme.white)
              .onClick(() => this.insert(this.vm.turns[this.vm.turns.length - 1].answer))
          }
        }
      }
      if (this.vm.error) {
        Text(this.vm.error).fontSize(13).fontColor(Theme.red)
      }
      Text((this.vm.snapshot ? '分享中 · ' : '确认后发给 ') + (this.chat.receiver || '相连电脑上的晴空'))
        .fontSize(12).fontColor(Theme.soft).maxLines(2)
      Row({ space: 8 }) {
        TextArea({ text: this.vm.input, placeholder: this.vm.snapshot ? '接着聊…' : '想和晴空说什么？' })
          .id('journalInput').layoutWeight(1).maxLength(MAX_INPUT).constraintSize({ minHeight: 44, maxHeight: 85 })
          .fontSize(16).lineHeight(23).fontColor(Theme.ink).backgroundColor(Theme.white).borderRadius(20)
          .padding({ left: 14, right: 14, top: 10, bottom: 10 }).enabled(!this.vm.waiting)
          .onChange((value: string) => this.vm.input = value)
        if (this.vm.waiting) {
          Button('停止').height(42).backgroundColor(Theme.sand).fontColor(Theme.ink).onClick(() => this.vm.stop())
        } else {
          Button(this.vm.snapshot ? '发送' : '确认并发送').id('journalSend').height(43).fontSize(15)
            .backgroundColor(this.chat.atmosphere.ink).onClick(() => this.submit())
            .enabled(this.sharing && !!this.vm.input.trim() &&
              (!!this.vm.snapshot || (!!this.preview.trim() && this.preview.length <= MAX_SOURCE)))
        }
      }.width('100%')
    }.width('100%').padding({ left: 15, right: 15, top: 11, bottom: 12 })
    .backgroundColor('#F0F4F8F8').borderRadius({ topLeft: 22, topRight: 22 })
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
  }

  build() {
    NavDestination() {
      Stack() {
        Stack() {
          AtmosphereLayer({ vm: this.chat.atmosphere, live: this.live, always: true, active: this.shown && this.active })
        }.width('100%').height('100%').hitTestBehavior(HitTestMode.None)
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
        Column() {
          Column() {
            this.top()
            ConversationDirectory({ book: this.vm.book, busy: this.vm.waiting || this.vm.loading || this.vm.saving,
              expanded: (open: boolean) => this.directoryOpen = open,
              choose: (id: string) => this.choose(id), remove: (id: string) => {
                if (id === this.vm.book.current) this.choose('');
                this.vm.deleteWindow(id);
              } })
          }.width('100%').backgroundColor('#F2F4F8F8').borderRadius({ bottomLeft: 22, bottomRight: 22 })
          if (this.vm.warning) {
            Text(this.vm.warning).fontSize(13).fontColor(Theme.red).padding(6).backgroundColor(Theme.white)
          }
          if (!this.directoryOpen) {
            this.notebook()
          }
          Stack({ alignContent: Alignment.BottomEnd }) {
            if (!this.compact) {
              ForEach([this.writer], (outfit: Resource) => {
                Image(outfit).width(205).height(136).objectFit(ImageFit.Contain)
                  .id('shoreWriter').hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
                  .transition(TransitionEffect.OPACITY.animation({
                    duration: this.chat.atmosphere.reduced || !this.active ? 0 : 560, curve: Curve.EaseInOut }))
              }, (outfit: Resource) => outfit.id.toString())
            }
            if (!this.directoryOpen) {
              this.conversation()
              ChatForeground({ vm: this.chat.atmosphere, contentHeight: this.messageHeight,
                active: this.shown && this.active && !!this.vm.snapshot && !this.vm.pending && !this.showPassage })
            }
          }.layoutWeight(1).width('100%').clip(true)
          if (this.vm.loading) {
            LoadingProgress().width(28).height(28)
          } else if (this.vm.book.otherModel) {
            Text('其他模型的对话仅供回看，可开启新对话。').fontSize(14).fontColor(Theme.ink)
              .backgroundColor(Theme.white).padding(14)
          } else {
            this.dock()
          }
        }.width('100%').height('100%')
      }.width('100%').height('100%').backgroundColor('#DAE6E8')
      .onAreaChange((_, area: Area) => this.compact = Number(area.height) < 580)
    }.hideTitleBar(true).onWillShow(() => this.shown = true)
    .onWillHide(() => {
      this.shown = false;
      this.chat.atmosphere.reset();
      this.vm.clear();
    })
  }
}
