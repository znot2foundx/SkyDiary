import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { Diary } from '../model/Diary';

const TABLE: string = 'diary';
const CREATE_DIARY: string = `CREATE TABLE IF NOT EXISTS diary (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  content TEXT NOT NULL,
  mood INTEGER NOT NULL CHECK (mood BETWEEN 0 AND 4),
  day TEXT NOT NULL,
  weather TEXT NOT NULL DEFAULT '',
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
)`;

export class DiaryRepository {
  private store?: relationalStore.RdbStore;

  async open(context: common.Context): Promise<void> {
    const config: relationalStore.StoreConfig = {
      name: 'sky_diary.db',
      securityLevel: relationalStore.SecurityLevel.S3,
      encrypt: true
    };
    const db = await relationalStore.getRdbStore(context, config);
    await db.executeSql(CREATE_DIARY);
    this.store = db;
  }

  private database(): relationalStore.RdbStore {
    if (!this.store) {
      throw new Error('数据库未就绪');
    }
    return this.store;
  }

  async list(): Promise<Diary[]> {
    const result = await this.database().querySql(
      'SELECT id, title, content, mood, day, weather, created_at, updated_at FROM diary ' +
      'ORDER BY day DESC, created_at DESC, id DESC');
    const rows: Diary[] = [];
    try {
      while (result.goToNextRow()) {
        const row = new Diary();
        row.id = result.getLong(0);
        row.title = result.getString(1);
        row.content = result.getString(2);
        row.mood = result.getLong(3);
        row.date = result.getString(4);
        row.weather = result.getString(5);
        row.createdAt = result.getLong(6);
        row.updatedAt = result.getLong(7);
        rows.push(row);
      }
    } finally {
      result.close();
    }
    return rows;
  }

  async save(entry: Diary): Promise<number> {
    const data: relationalStore.ValuesBucket = {
      title: entry.title,
      content: entry.content,
      mood: entry.mood,
      day: entry.date,
      weather: entry.weather,
      created_at: entry.createdAt,
      updated_at: entry.updatedAt
    };
    if (entry.id === 0) {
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
  }

  async remove(id: number): Promise<void> {
    const predicate = new relationalStore.RdbPredicates(TABLE).equalTo('id', id);
    if (await this.database().delete(predicate) !== 1) {
      throw new Error('记录不存在');
    }
  }
}
