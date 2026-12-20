import { ChatService } from '../service/ChatService';
import { ProviderConfig } from '../model/Provider';
import { writingPayload, checkLetter } from '../model/Writing';

// 每个预览页面单独持有。与树洞会话、历史及重试队列没有共享状态。
@ObservedV2
export class WritingViewModel {
  @Trace result: string = '';
  @Trace waiting: boolean = false;
  @Trace error: string = '';
  private generation: number = 0;
  private service: ChatService = new ChatService();

  async submit(scene: string, source: string, question: string, target?: ProviderConfig, revision: boolean = false,
    note: string = ''): Promise<void> {
    if (this.waiting) return;
    const token = ++this.generation;
    this.waiting = true;
    this.error = '';
    try {
      const payload = writingPayload(scene, source, question, true, revision, note);
      const result = await this.service.write(payload, target);
      if (this.generation === token) this.result = scene === 'letter' ? checkLetter(result, source, note) : result;
    } catch (err) {
      if (this.generation === token) this.error = err.message || '暂时没有收到回复';
    } finally {
      if (this.generation === token) this.waiting = false;
    }
  }

  reset(): void {
    this.generation++;
    this.service.cancel();
    this.waiting = false;
    this.result = '';
    this.error = '';
  }
}
