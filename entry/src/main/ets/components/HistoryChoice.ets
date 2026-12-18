import { Theme } from '../constants/Theme';
import { ChatViewModel } from '../viewmodel/ChatViewModel';

@ComponentV2
export struct HistoryChoice {
  @Require @Param chat: ChatViewModel;
  @Param full: boolean = false;

  private confirm(): void {
    if (this.chat.receiver || !this.chat.storageReady || this.chat.saving || this.chat.waiting) return;
    const keep = this.chat.keep;
    this.getUIContext().showAlertDialog({
      title: keep ? '关闭聊天保存？' : '在设备上保存聊天？',
      message: keep ? '将删除设备上已保存的聊天。本次对话仍可继续，重启后消失。' :
        '当前及之后的本地对话会加密保存在设备上，最多保留最近 40 轮。下次打开可接着聊。',
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: { value: keep ? '关闭并删除' : '开启保存', fontColor: keep ? Theme.red : Theme.accent,
        action: () => this.chat.toggleHistory() }
    });
  }

  build() {
    Row({ space: 5 }) {
      if (this.full) {
        Text('聊天保存方式').fontSize(15).fontColor(Theme.ink)
        Blank()
      }
      Image($r('app.media.ic_lock')).width(15).height(15).colorFilter(Theme.tint(Theme.accent))
      Text(this.chat.receiver ? '外部 · 临时' : this.chat.keep ? '本机保存' : '仅本次')
        .fontSize(13).fontColor(Theme.accent)
      if (!this.chat.receiver) {
        Image($r('app.media.ic_right')).width(12).height(12)
      }
    }.height(this.full ? 39 : 34).padding({ left: this.full ? 0 : 12, right: this.full ? 0 : 9 })
    .backgroundColor(this.full ? Color.Transparent : this.chat.keep && !this.chat.receiver ? Theme.sand : Theme.white)
    .borderRadius(20).enabled(!this.chat.receiver && this.chat.storageReady && !this.chat.saving && !this.chat.waiting)
    .accessibilityGroup(true).accessibilityDescription('更改聊天保存方式').onClick(() => this.confirm())
  }
}
