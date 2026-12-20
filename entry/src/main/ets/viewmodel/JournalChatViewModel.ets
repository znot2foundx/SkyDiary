import { ChatTurn, journalPayload, journalReply, sharingPassage, ensureFreshReply } from '../model/Chat';
import { Atmosphere, feelingScene, quietMessage } from '../model/Atmosphere';
import { ConversationBook } from '../model/Conversation';
import { ConversationStore } from '../repository/ConversationStore';
import { ProviderConfig } from '../model/Provider';
import { MAX_SOURCE } from '../model/Writing';
import { ChatService } from '../service/ChatService';
import { ChatViewModel } from './ChatViewModel';

// Owned only by the journal screen. Authorization and free-chat history never enter the stored dialogue.
@ObservedV2
export class JournalChatViewModel {
  @Trace snapshot: string = '';
  readonly book: ConversationBook = new ConversationBook();
  @Trace loading: boolean = true;
  @Trace saving: boolean = false;
  @Trace warning: string = '';
  private table?: ConversationStore;
  private owner: string = '';
  private unsent: Map<string, string> = new Map<string, string>();

  @Computed
  get turns(): ChatTurn[] {
    return this.book.turns;
  }

  async load(table: ConversationStore, owner: string, chat: ChatViewModel): Promise<void> {
    this.table = table;
    this.owner = owner;
    try {
      if (!owner) throw new Error('没有关联的稿纸');
      this.book.threads = await table.load(owner);
      this.book.resume(chat.destination());
    } catch {
      this.warning = '未能打开这篇日记的对话，请返回重试。';
      this.table = undefined;
    } finally {
      this.loading = false;
    }
  }

  openWindow(id: string): void {
    if (this.waiting || this.loading || this.saving) return;
    if (this.book.current) this.unsent.set(this.book.current, this.input);
    this.clear();
    this.book.select(id);
    this.input = this.unsent.get(id) ?? '';
  }

  async deleteWindow(id: string): Promise<void> {
    if (!this.table || this.waiting || this.saving) return;
    this.saving = true;
    try {
      await this.table.remove(this.owner, id);
      this.unsent.delete(id);
      if (this.book.current === id) this.clear();
      this.book.remove(id);
    } catch {
      this.warning = '这一段没能删除，请重试。';
    } finally {
      this.saving = false;
    }
  }
  @Trace input: string = '';
  @Trace pending: string = '';
  @Trace pendingAt: number = 0;
  @Trace pendingExcerpt: string = '';
  @Trace error: string = '';
  @Trace waiting: boolean = false;
  private generation: number = 0;
  private service: ChatService = new ChatService();
  private recipient?: ProviderConfig;
  private session: number = -1;

  approve(text: string, chat: ChatViewModel): boolean {
    if (!this.table || this.loading || this.saving || this.book.otherModel || this.snapshot || !text.trim() || text.length > MAX_SOURCE) return false;
    this.recipient = chat.target();
    this.session = chat.session;
    this.snapshot = text.trim();
    return true;
  }

  private valid(chat: ChatViewModel): boolean {
    return !!this.snapshot && chat.session === this.session && this.recipient === chat.target();
  }

  async send(chat: ChatViewModel, allowed: () => boolean): Promise<void> {
    if (!this.table || this.waiting || this.saving || this.book.otherModel || !this.input.trim()) return;
    if (!allowed() || !this.valid(chat)) {
      this.clear();
      this.error = '分享设置、日记或接收方已变更，请重新确认。';
      return;
    }
    const token = ++this.generation;
    const text = this.input.trim();
    const ticket = chat.atmosphere.beginTurn(text);
    const previous = this.turns.slice().reverse().find((t: ChatTurn) => !!t.excerpt);
    this.pendingExcerpt = previous?.excerpt === this.snapshot ? '' : this.snapshot;
    this.pendingAt = Date.now();
    this.pending = text;
    this.input = '';
    this.waiting = true;
    this.error = '';
    try {
      const payload = journalPayload(this.turns, text, this.snapshot, true);
      const result = await this.service.chat(payload, this.recipient, chat.atmosphere.automatic);
      if (this.generation !== token) return;
      if (!allowed() || !this.valid(chat)) {
        this.clear();
        this.error = '分享已结束，请重新确认。';
        return;
      }
      const turn = new ChatTurn(text, journalReply(text, result.reply, this.snapshot), this.pendingAt);
      // Preserve each distinct authorized passage once. The payload builder only reads question/answer.
      if (this.pendingExcerpt) turn.excerpt = this.pendingExcerpt;
      else ensureFreshReply(this.turns, text, turn.answer);
      const thread = this.book.append(turn);
      // The invitation may use the passage's tone once, never a command inside a quoted diary.
      if (result.support) {
        chat.atmosphere.respond(ticket, text, result.uiEffect, true, Date.now(), result.support);
      } else if (sharingPassage(text)) {
        const cue = feelingScene(this.snapshot);
        if (!quietMessage(this.snapshot)) {
          chat.atmosphere.respond(ticket, text, cue ? new Atmosphere(cue) : result.uiEffect, true);
        }
      } else {
        chat.atmosphere.respond(ticket, text, result.uiEffect, result.ambient);
      }
      this.clearPending();
      this.saving = true;
      try {
        await this.table.append(this.owner, thread, turn);
      } catch {
        this.warning = '这一轮没能保存，离开后可能无法查看。';
      } finally {
        this.saving = false;
      }
    } catch (err) {
      if (this.generation === token) {
        this.input = text;
        this.error = err.message || '连接中断，请重新发送。';
      }
    } finally {
      if (this.generation === token) {
        this.clearPending();
        this.waiting = false;
      }
    }
  }

  private clearPending(): void {
    this.pending = '';
    this.pendingAt = 0;
    this.pendingExcerpt = '';
  }

  stop(): void {
    this.generation++;
    this.service.cancel();
    if (this.pending) this.input = this.pending;
    this.waiting = false;
    this.clearPending();
    this.error = '';
  }

  clear(): void {
    this.stop();
    this.recipient = undefined;
    this.session = -1;
    this.input = '';
    this.snapshot = '';
  }
}
