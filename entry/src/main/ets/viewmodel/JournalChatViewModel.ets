import { ChatTurn, journalPayload, MAX_TURNS } from '../model/Chat';
import { ProviderConfig } from '../model/Provider';
import { MAX_SOURCE } from '../model/Writing';
import { ChatService } from '../service/ChatService';
import { ChatViewModel } from './ChatViewModel';

// Owned only by the journal screen. No database, free-chat history or credentials in route arguments.
@ObservedV2
export class JournalChatViewModel {
  @Trace snapshot: string = '';
  @Trace turns: ChatTurn[] = [];
  @Trace input: string = '';
  @Trace pending: string = '';
  @Trace error: string = '';
  @Trace waiting: boolean = false;
  private generation: number = 0;
  private service: ChatService = new ChatService();
  private recipient?: ProviderConfig;
  private session: number = -1;

  approve(text: string, chat: ChatViewModel): boolean {
    if (this.snapshot || !text.trim() || text.length > MAX_SOURCE) return false;
    this.recipient = chat.target();
    this.session = chat.session;
    this.snapshot = text.trim();
    return true;
  }

  private valid(chat: ChatViewModel): boolean {
    return !!this.snapshot && chat.session === this.session && this.recipient === chat.target();
  }

  async send(chat: ChatViewModel, allowed: () => boolean): Promise<void> {
    if (this.waiting || !this.input.trim()) return;
    if (!allowed() || !this.valid(chat)) {
      this.clear();
      this.error = '分享设置、日记或接收方已变更，请重新确认。';
      return;
    }
    const token = ++this.generation;
    const ticket = chat.atmosphere.ticket();
    const text = this.input.trim();
    this.pending = text;
    this.input = '';
    this.waiting = true;
    this.error = '';
    try {
      const payload = journalPayload(this.turns, text, this.snapshot, true);
      const result = await this.service.chat(payload, this.recipient);
      if (this.generation !== token) return;
      if (!allowed() || !this.valid(chat)) {
        this.clear();
        this.error = '分享已结束，请重新确认。';
        return;
      }
      this.turns = this.turns.concat([new ChatTurn(text, result.reply, Date.now())]).slice(-MAX_TURNS);
      chat.atmosphere.respond(ticket, text, result.uiEffect, result.ambient);
    } catch (err) {
      if (this.generation === token) {
        this.input = text;
        this.error = err.message || '连接中断，请重新发送。';
      }
    } finally {
      if (this.generation === token) {
        this.pending = '';
        this.waiting = false;
      }
    }
  }

  stop(): void {
    this.generation++;
    this.service.cancel();
    if (this.pending) this.input = this.pending;
    this.waiting = false;
    this.pending = '';
    this.error = '';
  }

  clear(): void {
    this.stop();
    this.recipient = undefined;
    this.session = -1;
    this.input = '';
    this.snapshot = '';
    this.turns = [];
  }
}
