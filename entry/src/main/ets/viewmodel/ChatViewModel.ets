import { common } from '@kit.AbilityKit';
import { ChatTurn, chatPayload, MAX_INPUT, MAX_TURNS } from '../model/Chat';
import { ChatRepository } from '../repository/ChatRepository';
import { ChatService } from '../service/ChatService';
import { AtmosphereViewModel } from './AtmosphereViewModel';

@ObservedV2
export class ChatViewModel {
  @Trace turns: ChatTurn[] = [];
  @Trace draft: string = '';
  @Trace pending: string = '';
  @Trace failure: string = '';
  @Trace waiting: boolean = false;
  @Trace saving: boolean = false;
  @Trace keep: boolean = false;
  @Trace storageReady: boolean = false;
  @Trace warning: string = '';
  private generation: number = 0;
  private repository: ChatRepository = new ChatRepository();
  private service: ChatService = new ChatService();
  readonly atmosphere: AtmosphereViewModel = new AtmosphereViewModel();

  async init(context: common.Context): Promise<void> {
    this.atmosphere.init(context);
    this.saving = true;
    try {
      this.keep = await this.repository.open(context);
      this.storageReady = true;
      if (this.keep) this.turns = await this.repository.load();
    } catch {
      this.warning = '聊天存储暂不可用，本次仅在内存中对话。';
      this.storageReady = false;
      this.keep = false;
    } finally {
      this.saving = false;
    }
  }

  async send(): Promise<void> {
    if (this.waiting || this.saving || this.pending || !this.draft.trim() || this.draft.length > MAX_INPUT) return;
    this.pending = this.draft.trim();
    this.draft = '';
    await this.retry();
  }

  async retry(): Promise<void> {
    if (!this.pending || this.waiting || this.saving) return;
    const token = ++this.generation;
    this.waiting = true;
    this.failure = '';
    try {
      const text = this.pending;
      const ticket = this.atmosphere.ticket();
      const result = await this.service.chat(chatPayload(this.turns, text));
      if (token !== this.generation) return;
      this.turns = this.turns.concat([new ChatTurn(text, result.reply, Date.now())]).slice(-MAX_TURNS);
      this.atmosphere.accept(ticket, result.uiEffect);
      this.pending = '';
      this.waiting = false;
      if (this.keep && this.storageReady) await this.persist(true, this.turns);
    } catch (err) {
      if (token === this.generation) this.failure = err.message || '暂时无法回复，请重试。';
    } finally {
      if (token === this.generation) this.waiting = false;
    }
  }

  // 用户停止时回填原文。旧请求晚到也不能在清空后重新出现。
  stop(): void {
    this.atmosphere.reset();
    this.generation++;
    this.service.cancel();
    if (this.pending) this.draft = this.pending;
    this.pending = '';
    this.failure = '';
    this.waiting = false;
  }

  private async persist(enabled: boolean, rows: ChatTurn[]): Promise<boolean> {
    this.saving = true;
    try {
      await this.repository.replace(enabled, rows);
      this.keep = enabled;
      this.warning = '';
      return true;
    } catch {
      this.warning = '无法更新本地记录，请检查剩余空间并重试。';
      return false;
    } finally {
      this.saving = false;
    }
  }

  async toggleHistory(): Promise<void> {
    if (this.saving || this.waiting || !this.storageReady) return;
    await this.persist(!this.keep, this.turns);
  }

  async clear(): Promise<void> {
    if (this.saving) return;
    this.stop();
    if (this.storageReady && !await this.persist(this.keep, [])) return;
    if (!this.storageReady) this.warning = '本次会话已清空，无法确认设备存储中的记录。';
    this.draft = '';
    this.turns = [];
  }
}
