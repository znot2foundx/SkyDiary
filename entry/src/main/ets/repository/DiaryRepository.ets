import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Diary, parseTags } from '../model/Diary';
import { Draft, readDraft } from '../model/Writing';
import { ConversationStore } from './ConversationStore';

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
      if (!fields.includes('letter')) {
        await db.executeSql("ALTER TABLE diary ADD COLUMN letter TEXT NOT NULL DEFAULT ''");
      }
      if (!fields.includes('letter_version')) {
        await db.executeSql('ALTER TABLE diary ADD COLUMN letter_version INTEGER NOT NULL DEFAULT 0');
      }
      if (!fields.includes('photo')) {
        await db.executeSql("ALTER TABLE diary ADD COLUMN photo TEXT NOT NULL DEFAULT ''");
      }
      await db.executeSql('CREATE TABLE IF NOT EXISTS draft (' +
        'slot TEXT PRIMARY KEY, diary_id INTEGER NOT NULL, data TEXT NOT NULL, changed INTEGER NOT NULL)');
      await db.executeSql('CREATE TRIGGER IF NOT EXISTS clear_diary_draft AFTER DELETE ON diary ' +
        'BEGIN DELETE FROM draft WHERE diary_id=OLD.id; END');
      await new ConversationStore(db).prepare();
      await db.executeSql("CREATE TRIGGER IF NOT EXISTS remove_diary_threads AFTER DELETE ON diary " +
        "BEGIN DELETE FROM conversation_turn WHERE owner='diary-' || OLD.id; END");
      await db.executeSql("CREATE TRIGGER IF NOT EXISTS remove_draft_threads AFTER DELETE ON draft WHEN OLD.diary_id=0 " +
        "BEGIN DELETE FROM conversation_turn WHERE owner=OLD.slot; END");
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

  conversations(): ConversationStore {
    return new ConversationStore(this.database());
  }

  // Keep image payloads out of startup, search, statistics, export and model inputs.
  async photo(id: number): Promise<string> {
    try {
      const rows = await this.database().querySql('SELECT photo FROM diary WHERE id=?', [id]);
      try {
        return rows.goToNextRow() ? rows.getString(0) : '';
      } finally {
        rows.close();
      }
    } catch (err) {
      throw this.failure('读取照片', err.code);
    }
  }

  async list(): Promise<Diary[]> {
    let result: relationalStore.ResultSet | undefined = undefined;
    const rows: Diary[] = [];
    try {
      result = await this.database().querySql(
        'SELECT id, title, content, tags, day, weather, created_at, updated_at, pinned, letter, letter_version FROM diary ' +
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
        row.letter = result.getString(9);
        row.letterVersion = result.getLong(10);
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

  async drafts(): Promise<Draft[]> {
    const drafts: Draft[] = [];
    let result: relationalStore.ResultSet | undefined = undefined;
    try {
      result = await this.database().querySql('SELECT data,slot,diary_id FROM draft ORDER BY changed DESC');
      while (result.goToNextRow()) {
        try {
          const d = readDraft(result.getString(0), result.getString(1), result.getLong(2));
          if (d) drafts.push(d);
          else hilog.warn(0x0000, 'SkyDiary', '草稿字段无效，保留原记录');
        } catch {
          hilog.warn(0x0000, 'SkyDiary', '跳过损坏的草稿');
        }
      }
    } catch (err) {
      throw this.failure('读取草稿', err.code);
    } finally {
      try {
        result?.close();
      } catch {
        hilog.warn(0x0000, 'SkyDiary', '无法释放草稿查询结果');
      }
    }
    return drafts;
  }

  async storeDraft(d: Draft): Promise<void> {
    try {
      await this.database().executeSql('INSERT INTO draft(slot,diary_id,data,changed) VALUES(?,?,?,?) ' +
        'ON CONFLICT(slot) DO UPDATE SET diary_id=excluded.diary_id,data=excluded.data,changed=excluded.changed',
        [d.key, d.diaryId, JSON.stringify(d), d.changed]);
    } catch (err) {
      throw this.failure('暂存', err.code);
    }
  }

  async discard(key: string): Promise<void> {
    try {
      await this.database().executeSql('DELETE FROM draft WHERE slot=?', [key]);
    } catch (err) {
      throw this.failure('移除草稿', err.code);
    }
  }

  async saveLetter(id: number, version: number, text: string): Promise<void> {
    const where = new relationalStore.RdbPredicates(TABLE).equalTo('id', id).equalTo('updated_at', version);
    const values: relationalStore.ValuesBucket = { letter: text, letter_version: text ? version : 0 };
    try {
      if (await this.database().update(values, where) !== 1) throw new Error('日记已变化，请重新打开');
    } catch {
      throw new Error('无法保存回信');
    }
  }

  // 正式写入与清除对应草稿必须同时成功。
  async save(entry: Diary, slot: string, photo?: string): Promise<number> {
    const db = this.database();
    let started = false;
    try {
      db.beginTransaction();
      started = true;
      const id = await this.writeEntry(entry, photo);
      if (slot.startsWith('new-')) {
        await db.executeSql('UPDATE conversation_turn SET owner=? WHERE owner=?', ['diary-' + id, slot]);
      }
      await this.discard(slot);
      db.commit();
      return id;
    } catch {
      try {
        if (started) db.rollBack();
      } catch {
        throw new Error('请重新打开日记确认保存状态');
      }
      throw new Error('无法保存日记');
    }
  }

  private async writeEntry(entry: Diary, photo?: string): Promise<number> {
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
    if (photo !== undefined) data['photo'] = photo;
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
