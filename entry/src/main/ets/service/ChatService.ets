import { http } from '@kit.NetworkKit';
import { chatFailure, readReply } from '../model/Chat';

// 模拟器回环端口经 hdc rport 转到开发机。离线时不切换到第三方服务。
const ADDRESS: string = 'http://127.0.0.1:18763/api/';

export class ChatService {
  private active?: http.HttpRequest;

  cancel(): void {
    const request = this.active;
    this.active = undefined;
    request?.destroy();
  }

  async ask(body: string, writing: boolean = false): Promise<string> {
    const request = http.createHttp();
    this.active = request;
    try {
      let response: http.HttpResponse;
      try {
        response = await request.request(ADDRESS + (writing ? 'writing' : 'chat'), {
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
        return readReply(response.result);
      } catch {
        throw new Error(chatFailure(502));
      }
    } finally {
      if (request === this.active) this.cancel();
    }
  }
}
