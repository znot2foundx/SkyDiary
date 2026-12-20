import { http } from '@kit.NetworkKit';
import { ProviderConfig } from '../model/Provider';
import { editReply } from '../model/Atmosphere';
import { CompatibleService } from './CompatibleService';
import { ChatRequest, ChatResult, chatFailure, describeModel, readChatResponse, semanticReply } from '../model/Chat';

// 模拟器回环端口经 hdc rport 转到开发机。离线时不切换到第三方服务。
const ADDRESS: string = 'http://127.0.0.1:18763/api/';

export class ChatService {
  private active?: http.HttpRequest;
  private compatible: CompatibleService = new CompatibleService();

  async check(): Promise<string> {
    const request = http.createHttp();
    try {
      const response = await request.request(ADDRESS + 'status', {
        method: http.RequestMethod.GET, expectDataType: http.HttpDataType.STRING,
        usingCache: false, connectTimeout: 3000, readTimeout: 5500
      });
      if (response.responseCode !== 200) return chatFailure(response.responseCode);
      if (typeof response.result === 'string') return describeModel(response.result);
      return chatFailure(502);
    } catch {
      return chatFailure(0);
    } finally {
      request.destroy();
    }
  }

  cancel(): void {
    this.compatible.cancel();
    const request = this.active;
    this.active = undefined;
    request?.destroy();
  }

  async write(body: string, config?: ProviderConfig): Promise<string> {
    if (config) return (await this.compatible.run(config, body, true)).reply;
    return (await this.request(body, 'writing')).reply;
  }

  async chat(body: string, config?: ProviderConfig, visual: boolean = true): Promise<ChatResult> {
    const input = JSON.parse(body) as ChatRequest;
    const latest = input.messages[input.messages.length - 1].content;
    const local = editReply(latest);
    if (local) return { reply: visual ? local : '画面切换已关闭，可以在“我的”里重新开启。' };
    if (config) return this.compatible.run(config, body, false);
    const result = await this.request(body, 'chat');
    const resolved = semanticReply(result, latest, input.source);
    if (resolved) return resolved;
    return { reply: result.reply, uiEffect: result.uiEffect, ambient: result.ambient };
  }

  private async request(body: string, endpoint: string): Promise<ChatResult> {
    const request = http.createHttp();
    this.active = request;
    try {
      let response: http.HttpResponse;
      try {
        response = await request.request(ADDRESS + endpoint, {
          method: http.RequestMethod.POST,
          header: { 'Content-Type': 'application/json' },
          extraData: body,
          expectDataType: http.HttpDataType.STRING,
          usingCache: false,
          connectTimeout: 5000,
          readTimeout: 82000
        });
      } catch (err) {
        throw new Error(chatFailure(err.code === 2300028 ? 408 : 0));
      }
      if (response.responseCode !== 200) throw new Error(chatFailure(response.responseCode));
      if (typeof response.result !== 'string') throw new Error(chatFailure(502));
      try {
        return readChatResponse(response.result);
      } catch {
        throw new Error(chatFailure(502));
      }
    } finally {
      if (request === this.active) this.cancel();
    }
  }
}
