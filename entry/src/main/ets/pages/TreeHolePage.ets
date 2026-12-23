import { Landscape } from '../model/Landscape';
import { ConversationDirectory } from '../components/ConversationDirectory';
import { ChatBubble, EarlierTurns } from '../components/ChatBubble';
import { ChatForeground } from '../components/ChatForeground';
import { ChatStamp } from '../components/ChatStamp';
import { HistoryChoice } from '../components/HistoryChoice';
import { AtmosphereLayer } from '../components/AtmosphereLayer';
import { IconButton, TopBar } from '../components/Common';
import { Theme } from '../constants/Theme';
import { ChatTurn, MAX_INPUT } from '../model/Chat';
import { WritingArgs, WritingSource } from '../model/Writing';
import { startsGroup } from '../model/Conversation';
import { ChatViewModel } from '../viewmodel/ChatViewModel';

@ComponentV2
export struct TreeHolePage {
  @Require @Param today: string;
  @Param live: Landscape = new Landscape();
  @Param active: boolean = true;
  @Local shown: boolean = true;
  @Local roomy: boolean = true;
  @Local directoryOpen: boolean = false;
  @Local messageHeight: number = 0;
  @Require @Param vm: ChatViewModel;
  @Require @Param stack: NavPathStack;
  @Require @Param source: WritingSource;
  private scroller: Scroller = new Scroller();
  private returningToPaper: boolean = false;

  @Monitor('today')
  private rollover(): void {
    if (this.shown) this.vm.rollover(this.today);
  }

  @Computed
  get browsing(): boolean {
    return this.vm.book.otherModel || (!!this.vm.book.day && this.vm.book.day !== this.today);
  }

  private openThread(id: string): void {
    this.getUIContext().getFocusController().clearFocus();
    this.vm.openWindow(id);
    this.scroller.scrollEdge(Edge.Bottom);
  }

  private leave(): void {
    // An explicit request from the editor can continue there, on the same
    // timer. Normal back navigation always clears the scene.
    this.returningToPaper = this.source.editorIndex >= 0 && !this.vm.pending && this.vm.forEditor();
    this.stack.pop();
  }

  private confirmClear(): void {
    this.getUIContext().showAlertDialog({
      title: '清空树洞？',
      message: '所有日期、所有模型的树洞记录和输入框里的文字都会清除。日记及其选段对话不受影响。',
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: { value: '清空', fontColor: Theme.red, action: () => this.vm.clear() }
    });
  }

  @Builder
  header() {
    Row() {
      TopBar({ title: '树洞', back: () => this.leave(), hold: () => this.vm.atmosphere.dismiss() })
      Blank()
      HistoryChoice({ chat: this.vm })
      IconButton({ icon: $r('app.media.ic_trash'), label: '清空树洞',
        action: () => {
          if (!this.vm.saving) this.confirmClear();
        } })
    }.width('100%').padding({ left: 5, right: 8, top: 8, bottom: 8 })
  }

  @Builder
  suggestion(art: Resource, text: string) {
    Row({ space: 12 }) {
      Image(art).width(25).height(25)
      Text(text).layoutWeight(1).fontSize(15).fontColor(Theme.ink)
      Image($r('app.media.ic_right')).width(14).height(14).colorFilter(Theme.tint(Theme.soft))
    }.constraintSize({ maxWidth: '100%', minHeight: 43 }).padding({ top: 8, bottom: 8, left: 15, right: 14 })
    .borderRadius(22).backgroundColor('#E9FFFFFF').accessibilityGroup(true)
    .onClick(() => this.vm.draft = text)
  }

  @Builder
  welcome() {
    Column({ space: 9 }) {
      Column({ space: 5 }) {
        Text('到湖边坐一会儿吧').fontSize(22).fontWeight(FontWeight.Medium).fontColor(Theme.ink)
        Text(this.vm.receiver ? '我是晴空，陪你聊天的 AI。今天想从哪儿说起？' :
          '聊天需要电脑上的 Ollama 或外部模型。也可以先试试离线换景。')
          .lineHeight(21).fontSize(14).fontColor(Theme.soft)
        if (!this.vm.receiver) {
          Row({ space: 10 }) {
            Button('离线体验').fontSize(14).backgroundColor(Theme.accent)
              .onClick(() => this.stack.pushPathByName('offline', 0))
            Button('配置模型').fontSize(14).fontColor(Theme.accent).backgroundColor(Theme.mint)
              .onClick(() => this.stack.pushPathByName('model', 0))
          }
        }
      }.width('100%').padding({ left: 17, right: 14, top: 13, bottom: 13 })
      .alignItems(HorizontalAlign.Start).borderRadius({ topLeft: 5, topRight: 20, bottomLeft: 20, bottomRight: 20 })
      .backgroundColor('#EFFFFFFF')
      if (!this.vm.draft) {
        Blank().layoutWeight(1)
        this.suggestion($r('app.media.weather_sun'), '想和你分享今天的一件小事')
        this.suggestion($r('app.media.weather_rain'), '我想说说话，请先听我讲')
        this.suggestion($r('app.media.weather_part'), '今天的日记，可以从哪里写起？')
      }
    }.width('100%').height(this.roomy ? '100%' : 390)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  pendingMessage() {
    if (startsGroup(this.vm.pendingAt, this.vm.book.active?.last())) {
      ChatStamp({ time: this.vm.pendingAt, reduced: this.vm.atmosphere.reduced })
    }
    ChatBubble({ vm: this.vm.atmosphere, text: this.vm.pending, mine: true })
    if (this.vm.waiting) {
      Row({ space: 8 }) {
        LoadingProgress().width(19).height(19).color(Theme.accent)
        Text('晴空正在回复…').fontColor(Theme.soft).fontSize(14)
      }.padding(10).borderRadius(16).backgroundColor('#EEFFFFFF')
      .alignSelf(ItemAlign.Start)
    } else if (this.vm.failure) {
      Column({ space: 12 }) {
        Text(this.vm.failure).fontSize(14).lineHeight(22).fontColor(Theme.red)
        Row({ space: 10 }) {
          Button('修改').fontSize(14).backgroundColor(Theme.mint).fontColor(Theme.accent)
            .onClick(() => this.vm.stop())
          Button('重试').fontSize(14).backgroundColor(Theme.accent).onClick(() => this.vm.retry())
          Button('离线体验').fontSize(14).fontColor(Theme.accent).backgroundColor(Theme.mint)
            .onClick(() => this.stack.pushPathByName('offline', 0))
        }
        if (!this.vm.receiver && this.vm.savedLabel) {
          Button('切换至已存模型').fontSize(13).fontColor(Theme.accent).backgroundColor(Theme.mint)
            .onClick(() => this.stack.pushPathByName('model', 0))
          Text('原消息会保留在本地，不会自动转发。').fontSize(12).fontColor(Theme.soft)
        }
      }.padding(16).alignItems(HorizontalAlign.Start).width('100%').backgroundColor(Theme.white)
      .borderRadius(18)
    }
  }

  private writing(scene: string): void {
    if (this.vm.waiting || this.vm.saving) return;
    this.getUIContext().getFocusController().clearFocus();
    const args = new WritingArgs(scene, this.source, scene === 'draft' ? this.vm.turns : []);
    this.stack.pushPathByName('writing', args);
  }

  @Builder
  writingActions() {
    Row({ space: 8 }) {
      if (this.source.body.trim()) {
        Button(this.source.selection ? '聊聊选段' : '聊聊这页').fontSize(13).height(35)
          .fontColor(Theme.accent).backgroundColor(Theme.white).onClick(() => this.writing('excerpt'))
        Button(this.source.diaryId && this.source.editorIndex < 0 ? '晴空回信' : '润色').fontSize(13).height(35).fontColor(Theme.accent)
          .backgroundColor(Theme.white).onClick(() => this.writing(this.source.diaryId && this.source.editorIndex < 0 ? 'letter' : 'polish'))
      }
      if (this.vm.turns.length > 0 || this.vm.pending) {
        Button('整理成草稿').fontSize(13).height(35).fontColor(Theme.ink).backgroundColor(Theme.sand)
          .enabled(this.vm.turns.length > 0)
          .opacity(this.vm.turns.length ? 1 : 0.85)
          .animation({ duration: this.vm.atmosphere.reduced ? 0 : 320 })
          .onClick(() => this.writing('draft'))
      }
    }.enabled(!this.vm.waiting && !this.vm.saving)
  }

  @Builder
  composer() {
    Column({ space: 8 }) {
      if (this.source.body.trim() || this.vm.turns.length > 0 || this.vm.pending) {
        this.writingActions()
      }
      Row({ space: 6 }) {
        Text(this.vm.receiver || '本地 Ollama · 相连电脑').fontSize(12).fontColor(Theme.ink)
          .layoutWeight(1).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.vm.waiting ? '正在请求…' : this.vm.connection).fontSize(12).fontColor(Theme.soft)
        Image($r('app.media.ic_right')).height(14).width(14).colorFilter(Theme.tint(Theme.soft))
      }.width('100%').padding({ left: 6, right: 6 }).enabled(!this.vm.waiting && !this.vm.saving)
      .onClick(() => this.stack.pushPathByName('model', 0))
      Row({ space: 10 }) {
        TextArea({ text: this.vm.draft, placeholder: this.vm.failure ? '请修改或重试' : (this.vm.pending ? '等待回复…' : '想说点什么？') })
          .id('treeInput').maxLength(MAX_INPUT).fontSize(16).fontColor(Theme.ink).lineHeight(23)
          .layoutWeight(1).constraintSize({ minHeight: 46, maxHeight: 108 }).backgroundColor(Theme.white)
          .padding({ left: 16, right: 14, top: 11, bottom: 11 }).borderRadius(22)
          .caretColor(Theme.accent).enabled(!this.vm.pending && !this.vm.saving)
          .onChange((value: string) => this.vm.draft = value)
        if (this.vm.waiting) {
          Button('停止').fontSize(15).height(44).fontColor(Theme.accent).backgroundColor(Theme.sand)
            .onClick(() => this.vm.stop())
        } else {
          Button('发送').id('treeSend').fontSize(15).height(44).backgroundColor(this.vm.atmosphere.ink)
            .enabled(!this.vm.saving && !this.vm.pending && this.vm.draft.trim().length > 0)
            .onClick(() => {
              this.getUIContext().getFocusController().clearFocus();
              this.vm.send();
            })
        }
      }.width('100%').alignItems(VerticalAlign.Bottom)
      if (this.vm.draft.length >= 500) {
        Text(this.vm.draft.length + ' / ' + MAX_INPUT).fontColor(Theme.soft).fontSize(12)
      }
    }.width('100%').padding({ left: 16, right: 16, top: 10, bottom: 12 })
    .backgroundColor('#EBF4F8F8')
    .borderRadius({ topLeft: 23, topRight: 23 })
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
  }

  build() {
    NavDestination() {
      Stack() {
        Stack() {
          AtmosphereLayer({ vm: this.vm.atmosphere, live: this.live, always: true, active: this.shown && this.active })
        }.width('100%').height('100%').hitTestBehavior(HitTestMode.None)
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
        Column() {
          Column() {
            this.header()
            ConversationDirectory({ book: this.vm.book, today: this.today,
              busy: this.vm.waiting || this.vm.saving || !!this.vm.pending, expanded: (open: boolean) => this.directoryOpen = open,
              choose: (id: string) => this.openThread(id), remove: (id: string) => this.vm.deleteWindow(id) })
          }.width('100%').backgroundColor('#E8F4F8F8')
          .borderRadius({ bottomLeft: 23, bottomRight: 23 })
          .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP])
          if (this.vm.modelWarning) {
            Text(this.vm.modelWarning).fontColor(Theme.red).fontSize(13).margin({ left: 18, right: 18 }).backgroundColor(Theme.white)
          }
          if (this.vm.warning) {
            Text(this.vm.warning).fontColor(Theme.red).fontSize(13).margin({ left: 18, right: 18 }).backgroundColor(Theme.white)
          }
          if (this.directoryOpen) {
            Blank().layoutWeight(1).width('100%')
          } else if (this.vm.turns.length === 0 && !this.vm.pending && this.roomy) {
            Column() {
              this.welcome()
            }.width('100%').layoutWeight(1).padding({ left: 19, right: 19, top: 18, bottom: 16 })
          } else {
            Stack() {
              Scroll(this.scroller) {
                Column({ space: 15 }) {
                  if (this.vm.turns.length === 0 && !this.vm.pending) {
                    this.welcome()
                  }
                  EarlierTurns({ book: this.vm.book })
                  ForEach(this.vm.book.visible, (turn: ChatTurn) => {
                    Column({ space: 14 }) {
                      if (this.vm.book.timeMarks.includes(turn.time)) {
                        ChatStamp({ time: turn.time, reduced: this.vm.atmosphere.reduced })
                      }
                      ChatBubble({ vm: this.vm.atmosphere, text: turn.question, mine: true })
                      ChatBubble({ vm: this.vm.atmosphere, text: turn.answer, mine: false })
                    }.width('100%')
                  }, (turn: ChatTurn) => this.vm.book.current + '-' + turn.time.toString())
                  if (this.vm.pending) {
                    Column({ space: 14 }) {
                      this.pendingMessage()
                    }.width('100%')
                  }
                }.width('100%').padding({ left: 18, right: 18, top: 8, bottom: 12 })
                .onSizeChange((_, size: SizeOptions) => {
                  this.messageHeight = Number(size.height);
                  if (this.vm.pending || (this.vm.turns.length && this.vm.book.limit === 24)) this.scroller.scrollEdge(Edge.Bottom);
                })
              }.height('100%').width('100%').scrollBar(BarState.Off).align(Alignment.Top)
              .onSizeChange(() => {
                if (this.vm.pending || this.vm.turns.length) this.scroller.scrollEdge(Edge.Bottom);
              })
              ChatForeground({ vm: this.vm.atmosphere, contentHeight: this.messageHeight,
                active: this.shown && this.active && !this.vm.pending && !this.browsing })
            }.layoutWeight(1).width('100%').clip(true)
          }
          if (this.browsing && !this.vm.pending) {
            Row() {
              Text(this.vm.book.otherModel ? '来自其他模型 · 仅回看' : this.vm.book.day + ' · 回看')
                .fontColor(Theme.ink).fontSize(14)
              Blank()
              Button('回到今天').height(38).fontSize(14).backgroundColor(Theme.accent)
                .onClick(() => this.vm.today(this.today))
            }.width('100%').padding(16).backgroundColor('#EFF4F8F8')
          } else {
            this.composer()
          }
        }.width('100%').height('100%')
      }.width('100%').height('100%').backgroundColor('#DAE6E8')
      .onAreaChange((_, area: Area) => this.roomy = Number(area.height) >= 590)
    }.hideTitleBar(true).onBackPressed(() => {
      this.leave();
      return true;
    }).onWillShow(() => {
      this.shown = true;
      if (this.vm.book.otherModel) this.vm.today(this.today);
      else if (this.vm.book.day !== this.today) this.vm.rollover(this.today);
    }).onWillHide(() => {
      this.shown = false;
      if (!this.returningToPaper) this.vm.atmosphere.reset();
    }).onWillDisappear(() => {
      if (!this.returningToPaper) this.vm.stop();
    })
  }
}
