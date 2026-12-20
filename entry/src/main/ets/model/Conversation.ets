import { ChatTurn } from './Chat';
import { dayKey } from '../utils/Calendar';

// Use the send time for both the pending row and its archived counterpart.
export function startsGroup(time: number, previous?: number): boolean {
  return previous === undefined || time < previous || time - previous >= 5 * 60000 ||
    dayKey(new Date(time)) !== dayKey(new Date(previous));
}

export class Conversation {
  id: string;
  day: string;
  recipient: string;
  turns: ChatTurn[] = [];

  constructor(id: string, day: string, recipient: string) {
    this.id = id;
    this.day = day;
    this.recipient = recipient;
  }

  heading(): string {
    const first = this.turns[0];
    if (!first) return '新对话';
    const text = first.question === '我想和你分享这一段' && first.excerpt ? first.excerpt : first.question;
    return text.replace(/\s+/g, ' ').slice(0, 36);
  }

  last(): number {
    return this.turns.length ? this.turns[this.turns.length - 1].time : 0;
  }
}

// The directory is only for local navigation. Requests get the current thread's turns, never the directory.
@ObservedV2
export class ConversationBook {
  @Trace threads: Conversation[] = [];
  @Trace current: string = '';
  @Trace recipient: string = '';
  @Trace day: string = '';
  @Trace limit: number = 24;

  @Computed
  get active(): Conversation | undefined {
    return this.threads.find((row: Conversation) => row.id === this.current);
  }

  @Computed
  get turns(): ChatTurn[] {
    return this.active?.turns ?? [];
  }

  @Computed
  get visible(): ChatTurn[] {
    return this.turns.slice(-this.limit);
  }

  @Computed
  get timeMarks(): number[] {
    const rows = this.visible;
    return rows.filter((turn: ChatTurn, index: number) => startsGroup(turn.time, rows[index - 1]?.time))
      .map((turn: ChatTurn) => turn.time);
  }

  @Computed
  get otherModel(): boolean {
    return !!this.active && this.active.recipient !== this.recipient;
  }

  resume(recipient: string, day: string = ''): void {
    this.recipient = recipient;
    this.day = day;
    this.limit = 24;
    this.current = this.threads.find((row: Conversation) =>
      row.recipient === recipient && (!day || row.day === day))?.id ?? '';
  }

  select(id: string): void {
    const match = this.threads.find((row: Conversation) => row.id === id);
    if (id && !match) return;
    if (match && this.day) this.day = match.day;
    this.current = id;
    this.limit = 24;
  }

  // New windows enter the directory only after their first completed exchange.
  append(turn: ChatTurn): Conversation {
    if (this.otherModel) throw new Error('请切回原模型或开启新对话');
    const previous = this.active;
    const id = previous?.id ?? (turn.time.toString() + '-' + Math.random().toString(36).slice(2));
    const row = new Conversation(id, this.day || dayKey(new Date(turn.time)), this.recipient);
    row.turns = (previous?.turns ?? []).concat([turn]);
    this.threads = [row].concat(this.threads.filter((other: Conversation) => other.id !== id));
    this.current = row.id;
    return row;
  }

  remove(id: string): void {
    this.threads = this.threads.filter((row: Conversation) => row.id !== id);
    if (id === this.current) this.resume(this.recipient, this.day);
  }
}
