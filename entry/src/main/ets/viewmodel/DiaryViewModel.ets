import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { DiaryRepository } from '../repository/DiaryRepository';
import { Diary, sortDiary } from '../model/Diary';

@ObservedV2
export class DiaryViewModel {
  @Trace entries: Diary[] = [];
  @Trace loading: boolean = true;
  @Trace failed: boolean = false;
  @Trace writing: boolean = false;
  private repository: DiaryRepository = new DiaryRepository();

  async load(context: common.Context): Promise<void> {
    this.loading = true;
    try {
      await this.repository.open(context);
      this.entries = await this.repository.list();
      this.failed = false;
    } catch (err) {
      this.failed = true;
      hilog.error(0x0000, 'SkyDiary', '数据库初始化失败 %{public}d', err.code);
    } finally {
      this.loading = false;
    }
  }

  find(id: number): Diary | undefined {
    return this.entries.find((entry: Diary) => entry.id === id);
  }

  // 数据库写入成功后才替换数组，避免详情页和列表显示未提交的数据。
  async save(entry: Diary): Promise<void> {
    if (this.writing || !entry.content.trim()) {
      throw new Error('无法保存');
    }
    this.writing = true;
    try {
      entry.id = await this.repository.save(entry);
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
      await this.repository.remove(id);
      this.entries = this.entries.filter((item: Diary) => item.id !== id);
    } finally {
      this.writing = false;
    }
  }
}
