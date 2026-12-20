import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { ChatTurn, MAX_TURNS, historyReply } from '../model/Chat';

export class ChatRepository {
  private store?: relationalStore.RdbStore;

  async open(context: common.Context): Promise<boolean> {
    const config: relationalStore.StoreConfig = {
      name: 'sky_chat.db', encrypt: true, securityLevel: relationalStore.SecurityLevel.S3
    };
    try {
      const db = await relationalStore.getRdbStore(context, config);
      await db.executeSql('CREATE TABLE IF NOT EXISTS chat_turn (' +
        'id INTEGER PRIMARY KEY AUTOINCREMENT, question TEXT NOT NULL, answer TEXT NOT NULL, sent_at INTEGER NOT NULL)');
      await db.executeSql('CREATE TABLE IF NOT EXISTS local_setting (id INTEGER PRIMARY KEY, enabled INTEGER NOT NULL)');
      const result = await db.querySql('SELECT enabled FROM local_setting WHERE id = 1');
      try {
        this.store = db;
        return result.goToNextRow() && result.getLong(0) === 1;
      } finally {
        result.close();
      }
    } catch {
      throw new Error('无法读取树洞偏好');
    }
  }

  private database(): relationalStore.RdbStore {
    if (!this.store) throw new Error('聊天存储未初始化');
    return this.store;
  }

  async load(): Promise<ChatTurn[]> {
    const saved: ChatTurn[] = [];
    try {
      const rows = await this.database().querySql('SELECT question, answer, sent_at FROM chat_turn ORDER BY id DESC LIMIT ' + MAX_TURNS);
      try {
        while (rows.goToNextRow()) {
          saved.unshift(new ChatTurn(rows.getString(0), historyReply(rows.getString(1)), rows.getLong(2)));
        }
      } finally {
        rows.close();
      }
      return saved;
    } catch {
      throw new Error('无法读取本地聊天');
    }
  }

  // 每次只保存一个有上限的会话。关闭本地保存与清除落盘内容在同一事务完成。
  async replace(enabled: boolean, turns: ChatTurn[]): Promise<void> {
    const db = this.database();
    let started = false;
    try {
      db.beginTransaction();
      started = true;
      await db.executeSql('INSERT OR REPLACE INTO local_setting(id, enabled) VALUES (1, ?)', [enabled ? 1 : 0]);
      await db.executeSql('DELETE FROM chat_turn');
      if (enabled) {
        for (const turn of turns.slice(-MAX_TURNS)) {
          await db.executeSql('INSERT INTO chat_turn(question,answer,sent_at) VALUES (?,?,?)',
            [turn.question, turn.answer, turn.time]);
        }
      }
      db.commit();
    } catch {
      if (started) {
        try {
          db.rollBack();
        } catch {
          throw new Error('请重新打开树洞并确认保存状态');
        }
      }
      throw new Error('聊天存储操作失败');
    }
  }
}
