import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { ChatTurn } from '../model/Chat';
import { Conversation } from '../model/Conversation';
import { ConversationStore } from './ConversationStore';
import { dayKey } from '../utils/Calendar';

export class ChatRepository {
  private store?: relationalStore.RdbStore;

  async open(context: common.Context): Promise<boolean> {
    try {
      const config: relationalStore.StoreConfig = {
        name: 'sky_chat.db', encrypt: true, securityLevel: relationalStore.SecurityLevel.S3
      };
      const db = await relationalStore.getRdbStore(context, config);
      this.store = db;
      await db.executeSql('CREATE TABLE IF NOT EXISTS local_setting (id INTEGER PRIMARY KEY, enabled INTEGER NOT NULL)');
      await db.executeSql('CREATE TABLE IF NOT EXISTS chat_turn (' +
        'id INTEGER PRIMARY KEY AUTOINCREMENT, question TEXT NOT NULL, answer TEXT NOT NULL, sent_at INTEGER NOT NULL)');
      const table = this.table();
      await table.prepare();
      const result = await db.querySql('SELECT enabled FROM local_setting WHERE id=1');
      let enabled = true;
      try {
        if (result.goToNextRow()) enabled = result.getLong(0) === 1;
      } finally {
        result.close();
      }
      // Preserve explicit opt-outs. Import older, single-window history once, by local date.
      const legacy = await db.querySql('SELECT question,answer,sent_at FROM chat_turn ORDER BY id');
      const turns: ChatTurn[] = [];
      try {
        while (legacy.goToNextRow()) turns.push(new ChatTurn(legacy.getString(0), legacy.getString(1), legacy.getLong(2)));
      } finally {
        legacy.close();
      }
      if (turns.length) {
        db.beginTransaction();
        try {
          if (enabled) {
            for (const turn of turns) {
              const date = dayKey(new Date(turn.time));
              await table.append('tree', new Conversation('legacy-' + date, date, ''), turn);
            }
          }
          await db.executeSql('DELETE FROM chat_turn');
          db.commit();
        } catch {
          db.rollBack();
          throw new Error('旧对话迁移失败');
        }
      }
      return enabled;
    } catch {
      throw new Error('树洞存储未就绪');
    }
  }

  private database(): relationalStore.RdbStore {
    if (!this.store) throw new Error('聊天存储未初始化');
    return this.store;
  }

  table(): ConversationStore {
    return new ConversationStore(this.database());
  }

  // Full replacement is reserved for a user-confirmed change in retention policy or clearing all.
  async replace(enabled: boolean, threads: Conversation[]): Promise<void> {
    try {
      const db = this.database();
      const table = this.table();
      db.beginTransaction();
      try {
        await db.executeSql('INSERT OR REPLACE INTO local_setting(id, enabled) VALUES (1, ?)', [enabled ? 1 : 0]);
        await db.executeSql('DELETE FROM conversation_turn WHERE owner=?', ['tree']);
        if (enabled) {
          for (const row of threads) {
            for (const turn of row.turns) await table.append('tree', row, turn);
          }
        }
        db.commit();
      } catch {
        db.rollBack();
        throw new Error('聊天存储操作失败');
      }
    } catch {
      throw new Error('聊天存储操作失败');
    }
  }
}
