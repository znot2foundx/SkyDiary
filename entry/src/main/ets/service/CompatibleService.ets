import { rcp } from '@kit.RemoteCommunicationKit';
import { ChatRequest, ChatResult } from '../model/Chat';
import { ProviderConfig, completionBody, completionResult, providerFailure } from '../model/Provider';

export class CompatibleService {
  private active?: rcp.Session;

  cancel(): void {
    this.active?.cancel();
  }

  async run(config: ProviderConfig, payload: string, writing: boolean): Promise<ChatResult> {
    const body = completionBody(config.model, payload, writing,
      config.baseURL === 'https://api.deepseek.com/v1' || config.baseURL === 'https://api.deepseek.com');
    let session: rcp.Session;
    try {
      session = rcp.createSession({ requestConfiguration: {
        transfer: { autoRedirect: false, timeout: { connectMs: 6000, transferMs: 75000 } }
      } });
    } catch {
      throw new Error('无法初始化外部模型连接。');
    }
    this.active = session;
    try {
      let response: rcp.Response;
      try {
        const req = new rcp.Request(config.baseURL + '/chat/completions', 'POST',
          { 'content-type': 'application/json', 'authorization': 'Bearer ' + config.key }, body);
        response = await session.fetch(req);
      } catch {
        throw new Error('外部模型连接失败或超时，请检查网络和服务地址。');
      }
      if (response.statusCode !== 200) throw new Error(providerFailure(response.statusCode));
      try {
        const input = writing ? undefined : JSON.parse(payload) as ChatRequest;
        const messages = input?.messages ?? [];
        const latest = writing ? '' : messages[messages.length - 1].content;
        const previous = messages.length > 1 ? messages[messages.length - 2].content : '';
        return completionResult(response.toString() ?? '', writing, latest, previous, input?.source);
      } catch {
        throw new Error('返回格式不完整，请检查是否兼容 Chat Completions。');
      }
    } finally {
      if (this.active === session) this.active = undefined;
      session.close();
    }
  }
}
