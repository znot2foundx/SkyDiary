import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Diary, parseTags } from '../model/Diary';

const TABLE: string = 'diary';
const CREATE_DIARY: string = `CREATE TABLE IF NOT EXISTS diary (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  content TEXT NOT NULL,
  mood INTEGER NOT NULL CHECK (mood BETWEEN 0 AND 4),
  day TEXT NOT NULL,
  weather TEXT NOT NULL DEFAULT '',
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  tags TEXT NOT NULL DEFAULT '',
  pinned INTEGER NOT NULL DEFAULT 0
)`;

export class DiaryRepository {
  private store?: relationalStore.RdbStore;

  private failure(operation: string, code: number): Error {
    hilog.error(0x0000, 'SkyDiary', 'RDB %{public}s 失败，错误码 %{public}d', operation, code);
    return new Error(operation + '失败');
  }

  async open(context: common.Context): Promise<void> {
    const config: relationalStore.StoreConfig = {
      name: 'sky_diary.db',
      securityLevel: relationalStore.SecurityLevel.S3,
      encrypt: true
    };
    try {
      const db = await relationalStore.getRdbStore(context, config);
      await db.executeSql(CREATE_DIARY);
      // 旧库没有书签字段。逐列检查，升级中断后再次启动也能恢复。
      const fields: string[] = [];
      const info = await db.querySql('PRAGMA table_info(diary)');
      try {
        while (info.goToNextRow()) {
          fields.push(info.getString(1));
        }
      } finally {
        info.close();
      }
      if (!fields.includes('tags')) {
        await db.executeSql("ALTER TABLE diary ADD COLUMN tags TEXT NOT NULL DEFAULT ''");
      }
      if (!fields.includes('pinned')) {
        await db.executeSql('ALTER TABLE diary ADD COLUMN pinned INTEGER NOT NULL DEFAULT 0');
      }
      this.store = db;
    } catch (err) {
      throw this.failure('初始化', err.code);
    }
  }

  private database(): relationalStore.RdbStore {
    if (!this.store) {
      throw new Error('数据库未就绪');
    }
    return this.store;
  }

  async list(): Promise<Diary[]> {
    let result: relationalStore.ResultSet | undefined = undefined;
    const rows: Diary[] = [];
    try {
      result = await this.database().querySql(
        'SELECT id, title, content, tags, day, weather, created_at, updated_at, pinned FROM diary ' +
        'ORDER BY day DESC, created_at DESC, id DESC');
      while (result.goToNextRow()) {
        const row = new Diary();
        row.id = result.getLong(0);
        row.title = result.getString(1);
        row.content = result.getString(2);
        row.tags = parseTags(result.getString(3));
        row.date = result.getString(4);
        row.weather = result.getString(5);
        row.createdAt = result.getLong(6);
        row.updatedAt = result.getLong(7);
        row.pinned = result.getLong(8) === 1;
        rows.push(row);
      }
    } catch (err) {
      throw this.failure('查询', err.code);
    } finally {
      try {
        result?.close();
      } catch (err) {
        hilog.warn(0x0000, 'SkyDiary', '无法释放查询结果 %{public}d', err.code);
      }
    }
    return rows;
  }

  async save(entry: Diary): Promise<number> {
    const data: relationalStore.ValuesBucket = {
      title: entry.title,
      content: entry.content,
      tags: entry.tags.join(' '),
      pinned: entry.pinned ? 1 : 0,
      day: entry.date,
      weather: entry.weather,
      created_at: entry.createdAt,
      updated_at: entry.updatedAt
    };
    try {
      if (entry.id === 0) {
        // 旧版本此列为必填。更新时不覆盖旧值。
        data['mood'] = 1;
        const id = await this.database().insert(TABLE, data);
        if (id <= 0) {
          throw new Error('写入失败');
        }
        return id;
      }
      const predicate = new relationalStore.RdbPredicates(TABLE).equalTo('id', entry.id);
      if (await this.database().update(data, predicate) !== 1) {
        throw new Error('记录不存在');
      }
      return entry.id;
    } catch (err) {
      throw this.failure('保存', err.code);
    }
  }

  async remove(id: number): Promise<void> {
    try {
      const predicate = new relationalStore.RdbPredicates(TABLE).equalTo('id', id);
      if (await this.database().delete(predicate) !== 1) {
        throw new Error('记录不存在');
      }
    } catch (err) {
      throw this.failure('删除', err.code);
    }
  }
}
