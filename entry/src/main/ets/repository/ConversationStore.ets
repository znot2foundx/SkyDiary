import { relationalStore } from '@kit.ArkData';
import { Conversation } from '../model/Conversation';
import { ChatTurn, historyReply } from '../model/Chat';

// Tree and diary databases share the schema but have independent deletion policies.
export class ConversationStore {
  private db: relationalStore.RdbStore;

  constructor(db: relationalStore.RdbStore) {
    this.db = db;
  }

  async prepare(): Promise<void> {
    try {
      await this.db.executeSql('CREATE TABLE IF NOT EXISTS conversation_turn (' +
        'seq INTEGER PRIMARY KEY AUTOINCREMENT, owner TEXT NOT NULL, thread TEXT NOT NULL, ' +
        'day TEXT NOT NULL, recipient TEXT NOT NULL, question TEXT NOT NULL, answer TEXT NOT NULL, ' +
        'sent_at INTEGER NOT NULL, excerpt TEXT NOT NULL)');
      await this.db.executeSql('CREATE INDEX IF NOT EXISTS conversation_owner ON conversation_turn(owner,thread,seq)');
    } catch {
      throw new Error('对话存储操作失败');
    }
  }

  async load(owner: string): Promise<Conversation[]> {
    try {
      const rows = await this.db.querySql('SELECT thread,day,recipient,question,answer,sent_at,excerpt ' +
        'FROM conversation_turn WHERE owner=? ORDER BY seq', [owner]);
      const grouped = new Map<string, Conversation>();
      try {
        while (rows.goToNextRow()) {
          const id = rows.getString(0);
          let group = grouped.get(id);
          if (!group) {
            group = new Conversation(id, rows.getString(1), rows.getString(2));
            grouped.set(id, group);
          }
          const turn = new ChatTurn(rows.getString(3), historyReply(rows.getString(4)), rows.getLong(5));
          const excerpt = rows.getString(6);
          if (excerpt) turn.excerpt = excerpt;
          group.turns.push(turn);
        }
      } finally {
        rows.close();
      }
      return Array.from(grouped.values()).sort((a: Conversation, b: Conversation) => b.last() - a.last());
    } catch {
      throw new Error('对话存储操作失败');
    }
  }

  async append(owner: string, row: Conversation, turn: ChatTurn): Promise<void> {
    try {
      await this.db.executeSql('INSERT INTO conversation_turn ' +
        '(owner,thread,day,recipient,question,answer,sent_at,excerpt) VALUES(?,?,?,?,?,?,?,?)',
        [owner, row.id, row.day, row.recipient, turn.question, turn.answer, turn.time, turn.excerpt ?? '']);
    } catch {
      throw new Error('对话存储操作失败');
    }
  }

  async remove(owner: string, id: string): Promise<void> {
    try {
      await this.db.executeSql('DELETE FROM conversation_turn WHERE owner=? AND thread=?', [owner, id]);
    } catch {
      throw new Error('对话存储操作失败');
    }
  }
}
