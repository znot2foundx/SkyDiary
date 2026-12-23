import { common } from '@kit.AbilityKit';
import { ProviderConfig, SavedProvider } from '../model/Provider';
import { ProviderStore } from '../repository/ProviderStore';
import { Atmosphere, adjustment, pacing } from '../model/Atmosphere';
import { ChatTurn, chatPayload, MAX_INPUT, listeningReply, ensureFreshReply } from '../model/Chat';
import { Conversation, ConversationBook } from '../model/Conversation';
import { dayKey } from '../utils/Calendar';
import { ChatRepository } from '../repository/ChatRepository';
import { ChatService } from '../service/ChatService';
import { AtmosphereViewModel } from './AtmosphereViewModel';

@ObservedV2
export class ChatViewModel {
  readonly book: ConversationBook = new ConversationBook();

  @Computed
  get turns(): ChatTurn[] {
    return this.book.turns;
  }
  @Trace draft: string = '';
  @Trace pending: string = '';
  @Trace pendingAt: number = 0;
  @Trace failure: string = '';
  @Trace waiting: boolean = false;
  @Trace saving: boolean = false;
  @Trace keep: boolean = false;
  @Trace storageReady: boolean = false;
  @Trace warning: string = '';
  @Trace receiver: string = '';
  @Trace savedLabel: string = '';
  @Trace resumeExternal: boolean = false;
  @Trace modelWarning: string = '';
  @Trace connection: string = '发送时连接';
  private providers: ProviderStore = new ProviderStore();
  private saved?: SavedProvider;
  @Trace session: number = 0;
  private config?: ProviderConfig;
  private paperEffect?: Atmosphere;
  private localDraft: string = '';
  private unsent: Map<string, string> = new Map<string, string>();
  private generation: number = 0;
  private repository: ChatRepository = new ChatRepository();
  private service: ChatService = new ChatService();
  readonly atmosphere: AtmosphereViewModel = new AtmosphereViewModel();

  target(): ProviderConfig | undefined {
    return this.config;
  }

  forEditor(): boolean {
    return !!this.paperEffect && this.paperEffect === this.atmosphere.current;
  }

  destination(): string {
    return this.config ? this.config.baseURL + ' · ' + this.config.model : '';
  }

  savedConfig(): ProviderConfig | undefined {
    return this.saved?.config;
  }

  private updateSaved(record?: SavedProvider): void {
    this.saved = record;
    this.savedLabel = record?.config.label() ?? '';
    this.resumeExternal = record?.resume ?? false;
    this.modelWarning = '';
  }

  async forgetProvider(): Promise<void> {
    if (this.saving || this.waiting) throw new Error('请等待上次对话处理完毕。');
    this.saving = true;
    try {
      await this.providers.forget();
      this.updateSaved();
    } finally {
      this.saving = false;
    }
  }

  async select(config?: ProviderConfig, remember: boolean = false): Promise<void> {
    if (this.waiting || this.saving) throw new Error('请等待上次对话处理完毕。');
    this.saving = true;
    try {
      const next = config && remember ? new SavedProvider(config, true) :
        (this.saved?.resume ? new SavedProvider(this.saved.config, false) : undefined);
      if (next) {
        await this.providers.save(next);
        this.updateSaved(next);
      }
      this.switchTo(config);
    } finally {
      this.saving = false;
    }
  }

  private switchTo(config?: ProviderConfig): void {
    if (this.config === config) return;
    this.stop();
    if (!this.config) {
      this.localDraft = this.draft;
      this.rememberDraft();
    } else {
      this.book.threads.forEach((row: Conversation) => {
        if (row.recipient) this.unsent.delete(row.id);
      });
    }
    this.session++;
    this.config = config;
    this.receiver = config?.label() ?? '';
    this.connection = '发送时连接';
    this.book.resume(this.destination(), dayKey());
    this.draft = config ? '' : (this.book.current ? (this.unsent.get(this.book.current) ?? '') : this.localDraft);
  }

  private rememberDraft(): void {
    if (this.book.current) this.unsent.set(this.book.current, this.draft);
  }

  rollover(date: string): void {
    if (this.waiting || this.pending || this.saving || this.book.otherModel) return;
    const draft = this.draft;
    this.draft = '';
    this.today(date);
    if (draft) this.draft = draft;
  }

  today(date: string = dayKey()): void {
    if (this.waiting || this.pending || this.saving) return;
    this.rememberDraft();
    this.atmosphere.reset();
    this.book.resume(this.destination(), date);
    this.draft = this.unsent.get(this.book.current) ?? '';
  }

  openWindow(id: string): void {
    if (this.waiting || this.pending || this.saving) return;
    if (!id && !this.book.current && this.book.day === dayKey()) return;
    this.rememberDraft();
    this.atmosphere.reset();
    if (!id) this.book.day = dayKey();
    this.book.select(id);
    this.draft = this.unsent.get(this.book.current) ?? '';
  }

  async deleteWindow(id: string): Promise<void> {
    if (this.waiting || this.pending || this.saving) return;
    this.saving = true;
    try {
      if (this.keep) await this.repository.table().remove('tree', id);
      const active = id === this.book.current;
      if (active) this.atmosphere.reset();
      this.unsent.delete(id);
      this.book.remove(id);
      if (active) this.draft = this.unsent.get(this.book.current) ?? '';
    } catch {
      this.warning = '这一段没能删除，请重试。';
    } finally {
      this.saving = false;
    }
  }

  async init(context: common.Context): Promise<void> {
    this.atmosphere.init(context);
    this.saving = true;
    try {
      this.updateSaved(await this.providers.read());
      if (this.saved?.resume) this.switchTo(this.saved.config);
    } catch {
      this.modelWarning = '无法读取已存模型，本次使用本地。请解锁设备后重启应用。';
    }
    try {
      this.keep = await this.repository.open(context);
      this.storageReady = true;
      if (this.keep) this.book.threads = await this.repository.table().load('tree');
    } catch {
      this.warning = '聊天存储暂不可用，本次仅在内存中对话。';
      this.storageReady = false;
      this.keep = false;
    } finally {
      this.saving = false;
      this.book.resume(this.destination(), dayKey());
    }
  }

  async send(): Promise<void> {
    if (this.waiting || this.saving || this.pending || !this.draft.trim() || this.draft.length > MAX_INPUT) return;
    if (this.book.otherModel) return;
    if (this.book.day !== dayKey()) {
      // Preserve the text the user just typed even when a midnight rollover
      // happens before the next foreground timer tick.
      this.book.resume(this.destination(), dayKey());
      this.atmosphere.reset();
    }
    this.pendingAt = Date.now();
    this.pending = this.draft.trim();
    if (/^(请|晴空[，, ]*)?(恢复原样|恢复默认|关掉氛围|关闭特效|不要特效|跟随天气|换回实况)[。！!吧]*$/.test(this.pending)) {
      this.atmosphere.dismiss();
    }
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
      const ticket = this.atmosphere.beginTurn(text);
      const result = await this.service.chat(chatPayload(this.turns, text), this.config, this.atmosphere.automatic);
      if (token !== this.generation) return;
      this.connection = '上次回复成功';
      const turn = new ChatTurn(text, listeningReply(text, result.reply), this.pendingAt);
      ensureFreshReply(this.turns, text, turn.answer);
      const thread = this.book.append(turn);
      this.unsent.delete(thread.id);
      if (!this.config) this.localDraft = '';
      const delta = adjustment(text);
      const continuingPaper = !!this.paperEffect && (delta !== 0 || !!pacing(text));
      const effect = this.atmosphere.respond(ticket, text, result.uiEffect, result.ambient, Date.now(), result.support);
      this.paperEffect = continuingPaper || (!result.ambient && /日记|编辑器|稿纸|纸张/.test(text)) ? effect : undefined;
      this.pending = '';
      this.pendingAt = 0;
      this.waiting = false;
      if (this.keep && this.storageReady) {
        this.saving = true;
        try {
          await this.repository.table().append('tree', thread, turn);
        } catch {
          this.warning = '这轮对话只留在内存中，未能写入设备。';
        } finally {
          this.saving = false;
        }
      }
    } catch (err) {
      if (token === this.generation) {
        this.connection = '上次回复失败';
        this.failure = err.message || '暂时无法回复，请重试。';
      }
    } finally {
      if (token === this.generation) this.waiting = false;
    }
  }

  // 用户停止时回填原文。旧请求晚到也不能在清空后重新出现。
  stop(): void {
    this.paperEffect = undefined;
    this.atmosphere.reset();
    this.generation++;
    this.service.cancel();
    if (this.pending) this.draft = this.pending;
    this.pending = '';
    this.pendingAt = 0;
    this.failure = '';
    this.waiting = false;
  }

  private async persist(enabled: boolean, rows: Conversation[]): Promise<boolean> {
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
    await this.persist(!this.keep, this.book.threads);
  }

  async clear(): Promise<void> {
    if (this.saving) return;
    this.stop();
    if (this.storageReady && !await this.persist(this.keep, [])) return;
    if (!this.storageReady) this.warning = '本次会话已清空，无法确认设备存储中的记录。';
    this.draft = '';
    this.book.threads = [];
    this.book.select('');
    this.unsent.clear();
    this.localDraft = '';
    this.today();
  }
}
