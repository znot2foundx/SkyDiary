import { TopBar } from '../components/Common';
import { Theme } from '../constants/Theme';
import { chatPayload } from '../model/Chat';
import { ProviderConfig, TRIAL_MESSAGE } from '../model/Provider';
import { ChatViewModel } from '../viewmodel/ChatViewModel';
import { ProviderStore } from '../repository/ProviderStore';
import { ChatService } from '../service/ChatService';

@ComponentV2
export struct ModelPage {
  @Require @Param chat: ChatViewModel;
  @Require @Param stack: NavPathStack;
  @Local address: string = '';
  @Local name: string = '';
  @Local password: string = '';
  @Local saved: string = '';
  @Local remember: boolean = false;
  @Local busy: boolean = false;
  @Local status: string = '';
  @Local error: string = '';
  @Local storageWarning: string = '';
  @Local verified: string = '';
  private approved?: ProviderConfig;
  private stored?: ProviderConfig;
  private store: ProviderStore = new ProviderStore();
  private service: ChatService = new ChatService();
  private active: boolean = true;

  async aboutToAppear(): Promise<void> {
    try {
      const config = await this.store.read();
      if (!this.active) return;
      this.stored = config;
      this.saved = config?.label() ?? '';
    } catch {
      this.storageWarning = '本机安全存储暂不可用，仍可仅本次使用。';
    }
  }

  private invalidate(): void {
    this.approved = undefined;
    this.verified = '';
    this.status = '';
    this.error = '';
  }

  private confirmTrial(useSaved: boolean): void {
    if (this.busy) return;
    this.invalidate();
    try {
      const config = useSaved ? this.stored : new ProviderConfig(this.address, this.name, this.password);
      if (!config) return;
      this.getUIContext().showAlertDialog({
        title: '向外部模型试聊？',
        message: config.baseURL + '\n模型 ' + config.model + '\n仅发送 API Key 和固定测试句“' +
          TRIAL_MESSAGE + '”，不发送聊天或日记。服务商可能计费，请确认地址可信。',
        primaryButton: { value: '取消', action: () => {} },
        secondaryButton: { value: '确认试聊', action: () => this.test(config) }
      });
    } catch (err) {
      this.error = err.message;
    }
  }

  private async test(config?: ProviderConfig): Promise<void> {
    if (this.busy) return;
    this.invalidate();
    this.busy = true;
    try {
      const result = await this.service.chat(chatPayload([], TRIAL_MESSAGE), config);
      if (!this.active) return;
      this.status = '试聊回复 · ' + result.reply.slice(0, 100);
      if (config) {
        this.approved = config;
        this.verified = config.label();
      }
    } catch (err) {
      if (this.active) this.error = err.message || '试聊失败';
    } finally {
      this.busy = false;
    }
  }

  private choose(external: boolean): void {
    const config = external ? this.approved : undefined;
    if (external && !config) return;
    this.getUIContext().showAlertDialog({
      title: config ? '启用外部模型？' : '切回本地模型？',
      message: (config ? config.label() + '\n此后新对话和确认分享的文字将发往该服务，可能计费。同一地址和模型可续聊，不会转发其它模型的记录。' :
        '将恢复原来的本地聊天。') + (this.chat.receiver ? '未发送的外部消息将清除。' : ''),
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: { value: '确认切换', action: () => this.activate(config) }
    });
  }

  private async activate(config?: ProviderConfig): Promise<void> {
    if (this.busy || (config && this.approved !== config)) return;
    this.busy = true;
    try {
      if (config && this.remember && config !== this.stored) {
        await this.store.save(config);
        if (!this.active) return;
        this.stored = config;
        this.saved = config.label();
      }
      if (!this.chat.select(config)) {
        this.error = '请等待上次对话处理完毕。';
        return;
      }
      this.password = '';
      this.invalidate();
      this.status = '已切换到' + (this.chat.receiver || '本地 Ollama');
    } catch {
      this.error = '安全存储写入失败，未切换模型。请关闭记住配置后再试。';
    } finally {
      this.busy = false;
    }
  }

  private async removeSaved(): Promise<void> {
    if (this.busy) return;
    this.busy = true;
    try {
      await this.store.forget();
      this.stored = undefined;
      this.saved = '';
      this.password = '';
      this.invalidate();
      this.status = '已移除安全存储中的配置。';
    } catch {
      this.error = '删除失败，请稍后重试。';
    } finally {
      this.busy = false;
    }
  }

  @Builder
  localModel() {
    Column({ space: 10 }) {
      Text('当前使用').fontSize(13).fontColor(Theme.soft)
      Text(this.chat.receiver || '本地 Ollama').fontSize(19).fontWeight(FontWeight.Medium).fontColor(Theme.ink)
      Text('试聊只发送固定问候，不读取日记，也不进入聊天记录。').fontSize(14).lineHeight(22).fontColor(Theme.soft)
      Row({ space: 10 }) {
        Button('本地试聊').height(38).fontSize(14).backgroundColor(Theme.accent).onClick(() => this.test())
        if (this.chat.receiver) {
          Button('切回本地').height(38).fontSize(14).fontColor(Theme.accent).backgroundColor(Theme.white)
            .onClick(() => this.choose(false))
        }
      }
    }.padding(18).width('100%').alignItems(HorizontalAlign.Start).backgroundColor(Theme.mint).borderRadius(20)
  }

  @Builder
  customModel() {
    Column({ space: 12 }) {
      Text('自定义 API').fontSize(18).fontWeight(FontWeight.Medium).fontColor(Theme.ink)
      Text('仅支持 HTTPS 的 Chat Completions 兼容服务。填写根地址，应用会追加 /chat/completions。')
        .fontSize(14).fontColor(Theme.soft).lineHeight(22)
      Text('填入 DeepSeek 官方地址与模型').fontSize(14).fontColor(Theme.accent).height(36)
        .onClick(() => {
          if (this.address !== 'https://api.deepseek.com/v1') this.password = '';
          this.address = 'https://api.deepseek.com/v1';
          this.name = 'deepseek-flash';
          this.invalidate();
        })
      TextInput({ text: this.address, placeholder: 'https://example.com/v1' }).id('baseURL')
        .height(46).fontSize(15).backgroundColor(Theme.paper).maxLength(220)
        .onChange((s: string) => {
          if (s !== this.address) this.password = '';
          this.address = s;
          this.invalidate();
        })
      TextInput({ text: this.name, placeholder: '模型名称' }).id('modelName')
        .height(46).fontSize(15).backgroundColor(Theme.paper).maxLength(90)
        .onChange((s: string) => { this.name = s; this.invalidate(); })
      TextInput({ text: this.password, placeholder: 'API Key' }).id('apiKey').type(InputType.Password)
        .enableAutoFill(false).copyOption(CopyOptions.None).showPasswordIcon(false)
        .height(46).fontSize(15).backgroundColor(Theme.paper).maxLength(600)
        .onChange((s: string) => { this.password = s; this.invalidate(); })
      Row() {
        Text('启用时记住配置').fontSize(15).fontColor(Theme.ink)
        Blank()
        Toggle({ type: ToggleType.Switch, isOn: this.remember }).selectedColor(Theme.accent)
          .onChange((value: boolean) => this.remember = value)
      }.width('100%')
      Text(this.remember ? '保存在本机安全存储中，替换旧配置。重启后需重新试聊启用。' :
        '默认仅本次使用。每次冷启动都先用本地模型。').fontSize(13).lineHeight(20).fontColor(Theme.soft)
      Button('测试外部连接').height(40).width('100%').fontSize(15).backgroundColor(Theme.accent)
        .onClick(() => this.confirmTrial(false))
      if (this.saved) {
        Divider().color(Theme.line)
        Text('已保存 · ' + this.saved).fontSize(14).fontColor(Theme.soft)
        Row({ space: 14 }) {
          Button('用已存配置试聊').height(36).fontSize(14).fontColor(Theme.accent).backgroundColor(Theme.mint)
            .onClick(() => this.confirmTrial(true))
          Text('移除配置').height(36).fontSize(14).fontColor(Theme.red).onClick(() => {
            this.getUIContext().showAlertDialog({ title: '移除已存配置？',
              message: '删除安全存储里的地址、模型和密钥。当前启用的连接不变，可切回本地结束。',
              primaryButton: { value: '取消', action: () => {} },
              secondaryButton: { value: '移除', fontColor: Theme.red, action: () => this.removeSaved() } });
          })
        }
      }
      if (this.storageWarning) {
        Text(this.storageWarning).fontColor(Theme.soft).fontSize(13)
      }
    }.width('100%').alignItems(HorizontalAlign.Start).padding(18).backgroundColor(Theme.white).borderRadius(20)
  }

  build() {
    NavDestination() {
      Column() {
        Row() {
          TopBar({ title: '树洞模型', back: () => this.stack.pop() })
        }.width('100%').padding(8)
        Scroll() {
          Column({ space: 14 }) {
            this.localModel()
            this.customModel()
          }.width('100%').padding({ left: 18, right: 18, bottom: 22 }).enabled(!this.busy)
        }.layoutWeight(1).align(Alignment.Top).scrollBar(BarState.Off)
        if (this.busy || this.status || this.error) {
          Column({ space: 8 }) {
            Text(this.busy ? '正在处理…' : this.error || this.status).fontSize(14).lineHeight(21)
              .fontColor(this.error ? Theme.red : Theme.ink)
            if (this.verified && !this.busy) {
              Button('启用 ' + this.verified).fontSize(14).backgroundColor(Theme.accent)
                .onClick(() => this.choose(true))
            }
          }.padding(12).width('100%').backgroundColor(Theme.white)
        }
      }.width('100%').height('100%').backgroundColor(Theme.paper)
    }.hideTitleBar(true).onWillDisappear(() => {
      this.active = false;
      this.service.cancel();
      this.password = '';
      this.stored = undefined;
      this.approved = undefined;
    })
  }
}
