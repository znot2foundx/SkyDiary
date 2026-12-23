import { weatherKind } from './Sky';
import { Draft } from './Writing';

export class Diary {
  id: number = 0;
  title: string = '';
  content: string = '';
  date: string = '';
  weather: string = '';
  tags: string[] = [];
  pinned: boolean = false;
  createdAt: number = 0;
  updatedAt: number = 0;
  letter: string = '';
  letterVersion: number = 0;
}

export class EditorArgs {
  seed?: Draft;
  id: number;
  date: string;
  weather: string;

  constructor(id: number = 0, date: string = '', weather: string = '') {
    this.id = id;
    this.date = date;
    this.weather = weather;
  }
}

export function parseTags(raw: string): string[] {
  const result: string[] = [];
  for (const part of raw.split(/[\s,，、#＃]+/)) {
    if (part && !result.includes(part)) result.push(part);
  }
  return result;
}

export function matchesDiary(diary: Diary, query: string, kind: string): boolean {
  const word = query.trim().toLowerCase();
  if (kind && kind !== weatherKind(diary.weather)) return false;
  if (!word) return true;
  // Chinese text, dates and numbers don't need case-folded copies of long entries.
  if (word === word.toUpperCase()) {
    return diary.title.includes(word) || diary.content.includes(word) || diary.date.includes(word) ||
      diary.weather.includes(word) || diary.tags.some((tag: string) => ('#' + tag).includes(word));
  }
  return diary.title.toLowerCase().includes(word) || diary.content.toLowerCase().includes(word) ||
      diary.date.includes(word) || diary.weather.toLowerCase().includes(word) ||
      diary.tags.some((tag: string) => ('#' + tag).toLowerCase().includes(word));
}

export function sortDiary(a: Diary, b: Diary): number {
  if (a.date === b.date) {
    return b.createdAt - a.createdAt || b.id - a.id;
  }
  return a.date > b.date ? -1 : 1;
}

// 仓库按记录日倒序返回，置顶只影响首页，不打乱日历和列表的日期顺序。
export function coverEntries(rows: Diary[]): Diary[] {
  const pins: Diary[] = [];
  const recent: Diary[] = [];
  for (const row of rows) {
    if (row.pinned) pins.push(row);
    else if (recent.length < 2) recent.push(row);
    if (pins.length === 2) return pins;
  }
  return pins.concat(recent).slice(0, 2);
}

export function displayTitle(entry: Diary): string {
  return entry.title || entry.content.split('\n')[0].slice(0, 28);
}
