import { TopBar } from '../components/Common';
import { Theme } from '../constants/Theme';
import { chatPayload } from '../model/Chat';
import { ProviderConfig, TRIAL_MESSAGE } from '../model/Provider';
import { ChatViewModel } from '../viewmodel/ChatViewModel';
import { ChatService } from '../service/ChatService';

@ComponentV2
export struct ModelPage {
  @Require @Param chat: ChatViewModel;
  @Require @Param stack: NavPathStack;
  @Local address: string = '';
  @Local name: string = '';
  @Local password: string = '';
  @Local remember: boolean = true;
  @Local busy: boolean = false;
  @Local status: string = '';
  @Local error: string = '';
  @Local verified: string = '';
  private approved?: ProviderConfig;
  private service: ChatService = new ChatService();
  private active: boolean = true;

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
      const config = useSaved ? this.chat.savedConfig() : new ProviderConfig(this.address, this.name, this.password);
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

  private choose(config?: ProviderConfig): void {
    if (this.busy || this.chat.saving) return;
    const remember = !!config && (config === this.chat.savedConfig() || this.remember);
    this.getUIContext().showAlertDialog({
      title: config ? (remember ? '设为默认模型？' : '仅本次启用？') : '切回本地模型？',
      message: (config ? config.baseURL + '\n' + config.model + '\n' +
        (remember ? '在本机安全保存此配置，启动时自动选用。' : '重启后使用本地模型。') +
        '新对话和确认分享的文字将发往该服务，可能计费。' :
        '恢复本地聊天，下次启动也使用本地模型。已存配置会保留。') +
        (this.chat.receiver && config !== this.chat.target() ? '未发送的外部消息将清除。' : ''),
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: { value: '确认切换', action: () => this.activate(config, remember) }
    });
  }

  private async activate(config: ProviderConfig | undefined, remember: boolean): Promise<void> {
    if (this.busy || (config && this.approved !== config && config !== this.chat.savedConfig())) return;
    this.busy = true;
    try {
      await this.chat.select(config, remember);
      if (!this.active) return;
      this.password = '';
      this.invalidate();
      this.status = '已切换到 ' + (this.chat.receiver || '本地 Ollama');
    } catch (err) {
      this.error = err.message || '未能保存选择，请重试。';
    } finally {
      this.busy = false;
    }
  }

  private async removeSaved(): Promise<void> {
    if (this.busy) return;
    this.busy = true;
    try {
      await this.chat.forgetProvider();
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
      Text(this.chat.receiver || '本地 Ollama').fontSize(17).fontWeight(FontWeight.Medium).fontColor(Theme.ink)
      Text(this.chat.resumeExternal ? '已设为默认，下次启动直接使用' : '启动默认 · 本地 Ollama')
        .fontSize(13).fontColor(Theme.soft)
      if (this.chat.modelWarning) {
        Text(this.chat.modelWarning).fontColor(Theme.red).fontSize(13)
      }
      if (this.chat.savedLabel && !this.chat.resumeExternal) {
        Button('启用已存模型并设为默认').fontSize(14).backgroundColor(Theme.accent)
          .onClick(() => this.choose(this.chat.savedConfig()))
        Text(this.chat.savedLabel).fontSize(13).fontColor(Theme.soft)
      }
      Text('试聊只发送固定问候，不读取日记，也不进入聊天记录。').fontSize(14).lineHeight(22).fontColor(Theme.soft)
      if (!this.chat.receiver) {
        Text('无需配置，先离线体验').fontColor(Theme.accent).fontSize(15).height(38)
          .onClick(() => this.stack.pushPathByName('offline', 0))
      }
      Row({ space: 10 }) {
        Button('本地试聊').height(38).fontSize(14).backgroundColor(Theme.accent).onClick(() => this.test())
        if (this.chat.receiver) {
          Button('切回本地').height(38).fontSize(14).fontColor(Theme.accent).backgroundColor(Theme.white)
            .onClick(() => this.choose())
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
        Text('保存新配置并设为默认').fontSize(15).fontColor(Theme.ink)
        Blank()
        Toggle({ type: ToggleType.Switch, isOn: this.remember }).selectedColor(Theme.accent)
          .onChange((value: boolean) => this.remember = value)
      }.width('100%')
      Text(this.remember ? '确认启用后替换已存配置。下次启动直接使用，无需试聊。' :
        '新配置仅本次使用，不覆盖已存密钥。下次启动使用本地模型。').fontSize(13).lineHeight(20).fontColor(Theme.soft)
      Button('测试外部连接').height(40).width('100%').fontSize(15).backgroundColor(Theme.accent)
        .onClick(() => this.confirmTrial(false))
      if (this.chat.savedLabel) {
        Divider().color(Theme.line)
        Text('已保存 · ' + this.chat.savedLabel).fontSize(14).fontColor(Theme.soft)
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
          }.width('100%').padding({ left: 18, right: 18, bottom: 22 }).enabled(!this.busy && !this.chat.saving)
        }.layoutWeight(1).align(Alignment.Top).scrollBar(BarState.Off)
        if (this.busy || this.status || this.error) {
          Column({ space: 8 }) {
            Text(this.busy ? '正在处理…' : this.error || this.status).fontSize(14).lineHeight(21)
              .fontColor(this.error ? Theme.red : Theme.ink)
            if (this.verified && !this.busy) {
              Button('启用 ' + this.verified).fontSize(14).backgroundColor(Theme.accent)
                .onClick(() => this.choose(this.approved))
            }
          }.padding(12).width('100%').backgroundColor(Theme.white)
        }
      }.width('100%').height('100%').backgroundColor(Theme.paper)
    }.hideTitleBar(true).onWillDisappear(() => {
      this.active = false;
      this.service.cancel();
      this.password = '';
      this.approved = undefined;
    })
  }
}
