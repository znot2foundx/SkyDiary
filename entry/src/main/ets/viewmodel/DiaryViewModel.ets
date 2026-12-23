import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { DiaryRepository } from '../repository/DiaryRepository';
import { ConversationStore } from '../repository/ConversationStore';
import { Diary, sortDiary } from '../model/Diary';
import { Draft } from '../model/Writing';

@ObservedV2
export class DiaryViewModel {
  @Trace entries: Diary[] = [];
  @Trace drafts: Draft[] = [];
  @Trace loading: boolean = true;
  @Trace failed: boolean = false;
  @Trace writing: boolean = false;
  private repository: DiaryRepository = new DiaryRepository();
  private draftQueue: Promise<void> = Promise.resolve();

  async load(context: common.Context): Promise<void> {
    this.loading = true;
    try {
      await this.repository.open(context);
      this.entries = await this.repository.list();
      this.drafts = await this.repository.drafts();
      this.failed = false;
    } catch (err) {
      this.failed = true;
      hilog.error(0x0000, 'SkyDiary', '数据库初始化失败 %{public}d', err.code);
    } finally {
      this.loading = false;
    }
  }

  conversations(): ConversationStore {
    return this.repository.conversations();
  }

  find(id: number): Diary | undefined {
    return this.entries.find((entry: Diary) => entry.id === id);
  }

  // 输入防抖、页面切换和确认放弃都经过同一队列，避免迟到的写入复活草稿。
  changeDraft(key: string, draft?: Draft): Promise<void> {
    if (this.writing) return Promise.reject(new Error('正在保存'));
    const task = this.draftQueue.then(async () => {
      if (draft) await this.repository.storeDraft(draft);
      else await this.repository.discard(key);
      const rest = this.drafts.filter((item: Draft) => item.key !== key);
      this.drafts = draft ? [draft].concat(rest) : rest;
    });
    this.draftQueue = task.catch(() => {});
    return task;
  }

  async saveLetter(id: number, version: number, text: string): Promise<void> {
    const original = this.find(id);
    if (this.writing || !original || original.updatedAt !== version) throw new Error('日记已变化');
    this.writing = true;
    try {
      await this.draftQueue;
      await this.repository.saveLetter(id, version, text);
      const updated = JSON.parse(JSON.stringify(original)) as Diary;
      updated.letter = text;
      updated.letterVersion = text ? version : 0;
      this.entries = this.entries.map((item: Diary) => item.id === id ? updated : item);
    } finally {
      this.writing = false;
    }
  }

  async photo(id: number): Promise<string> {
    return this.repository.photo(id);
  }

  async save(entry: Diary, slot: string, photo?: string): Promise<void> {
    if (this.writing || !entry.content.trim()) {
      throw new Error('无法保存');
    }
    this.writing = true;
    try {
      await this.draftQueue;
      entry.id = await this.repository.save(entry, slot, photo);
      this.drafts = this.drafts.filter((item: Draft) => item.key !== slot);
      const all = this.entries.filter((item: Diary) => item.id !== entry.id);
      all.push(entry);
      this.entries = all.sort(sortDiary);
    } finally {
      this.writing = false;
    }
  }

  async remove(id: number): Promise<void> {
    if (this.writing) {
      throw new Error('正在保存');
    }
    this.writing = true;
    try {
      await this.draftQueue;
      await this.repository.remove(id);
      this.drafts = this.drafts.filter((item: Draft) => item.diaryId !== id);
      this.entries = this.entries.filter((item: Diary) => item.id !== id);
    } finally {
      this.writing = false;
    }
  }
}
