import { TopBar } from '../components/Common';
import { AtmosphereLayer } from '../components/AtmosphereLayer';
import { ChatBubble } from '../components/ChatBubble';
import { Theme } from '../constants/Theme';
import { ChatTurn, MAX_INPUT } from '../model/Chat';
import { Landscape } from '../model/Landscape';
import { offlineReply } from '../model/Offline';
import { AtmosphereViewModel } from '../viewmodel/AtmosphereViewModel';

@ComponentV2
export struct OfflinePage {
  @Require @Param stack: NavPathStack;
  @Require @Param live: Landscape;
  @Require @Param active: boolean;
  @Require @Param reduced: boolean;
  @Local scene: AtmosphereViewModel = new AtmosphereViewModel();
  @Local history: ChatTurn[] = [];
  @Local draft: string = '';
  private scroll: Scroller = new Scroller();
  private sequence: number = 0;
  private examples: string[] = ['带我去海边', '想看星空', '我坚持练字六十天了', '放点烟花', '想看雪', '给我写作灵感'];
  private changes: string[] = ['再慢一点', '再淡一点', '加点爱心', '换回实况'];

  aboutToAppear(): void {
    this.scene.reduced = this.reduced;
  }

  private show(text: string): void {
    if (!text.trim() || text.length > MAX_INPUT) return;
    this.getUIContext().getFocusController().clearFocus();
    const result = offlineReply(text);
    const ticket = this.scene.beginTurn(text);
    this.scene.respond(ticket, text, result.uiEffect, result.ambient, Date.now(), result.support);
    this.history = this.history.slice(-23).concat([new ChatTurn(text, result.reply, ++this.sequence)]);
    this.scroll.scrollEdge(Edge.Bottom);
  }

  @Builder
  choices(items: string[]) {
    Scroll() {
      Row({ space: 8 }) {
        ForEach(items, (example: string) => {
          Button(example).height(36).padding({ left: 12, right: 12 }).fontSize(14).fontColor(Theme.accent).backgroundColor(Theme.mint)
            .onClick(() => this.show(example))
        }, (item: string) => item)
      }
    }.scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off).width('100%').align(Alignment.Start)
  }

  build() {
    NavDestination() {
      Stack() {
        AtmosphereLayer({ vm: this.scene, live: this.live, active: this.active, always: true })
        Column() {
          Column({ space: 4 }) {
            Row() {
              TopBar({ title: '离线体验', back: () => this.stack.pop(), hold: () => this.scene.dismiss() })
              Blank()
              Button('重新开始').fontSize(14).fontColor(Theme.accent).backgroundColor(Theme.mint)
                .onClick(() => { this.scene.reset(); this.history = []; this.draft = ''; })
            }.width('100%')
            Text('本机规则回复 · 不调用 AI · 返回即清空').fontSize(13).fontColor(Theme.soft)
          }.padding({ left: 8, right: 16, top: 6, bottom: 12 }).width('100%')
          .backgroundColor('#F2FFFFFF').borderRadius({ bottomLeft: 24, bottomRight: 24 })
          Scroll(this.scroll) {
            Column({ space: 14 }) {
              if (!this.history.length) {
                ChatBubble({ vm: this.scene, mine: false, text: '想去哪儿坐一会儿？点下方的短句，或直接告诉我。' })
              }
              ForEach(this.history, (turn: ChatTurn) => {
                ChatBubble({ vm: this.scene, mine: true, text: turn.question })
                ChatBubble({ vm: this.scene, mine: false, text: turn.answer })
              }, (turn: ChatTurn) => turn.time.toString())
            }.width('100%').padding(16).onSizeChange(() => this.scroll.scrollEdge(Edge.Bottom))
          }.layoutWeight(1).width('100%').align(Alignment.Top).scrollBar(BarState.Off)
          .onSizeChange(() => this.scroll.scrollEdge(Edge.Bottom))
          Column({ space: 9 }) {
            this.choices(this.examples)
            if (this.scene.current) {
              this.choices(this.changes)
            }
            Row({ space: 10 }) {
              TextArea({ text: this.draft, placeholder: '试试说“想看晚霞”' }).layoutWeight(1).fontSize(16)
                .constraintSize({ minHeight: 44, maxHeight: 88 }).backgroundColor(Theme.white).borderRadius(20)
                .maxLength(MAX_INPUT).onChange((s: string) => this.draft = s)
              Button('发送').height(44).fontSize(15).backgroundColor(this.scene.ink).enabled(!!this.draft.trim())
                .onClick(() => { this.show(this.draft.trim()); this.draft = ''; })
            }.width('100%')
          }.width('100%').padding(14).backgroundColor('#EDF6F8F7').borderRadius({ topLeft: 24, topRight: 24 })
        }.width('100%').height('100%')
      }.width('100%').height('100%').backgroundColor(Theme.mint)
    }.hideTitleBar(true).onWillDisappear(() => this.scene.reset())
  }
}
