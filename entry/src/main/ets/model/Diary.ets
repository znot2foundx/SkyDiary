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
  return (kind === '' || kind === weatherKind(diary.weather)) &&
    (diary.title.toLowerCase().includes(word) || diary.content.toLowerCase().includes(word) ||
      diary.date.includes(word) || diary.weather.toLowerCase().includes(word) ||
      diary.tags.some((tag: string) => ('#' + tag).toLowerCase().includes(word)));
}

export function sortDiary(a: Diary, b: Diary): number {
  if (a.date === b.date) {
    return b.createdAt - a.createdAt || b.id - a.id;
  }
  return a.date > b.date ? -1 : 1;
}

// 仓库按记录日倒序返回，置顶只影响首页，不打乱日历和列表的日期顺序。
export function coverEntries(rows: Diary[]): Diary[] {
  const pins = rows.filter((item: Diary) => item.pinned);
  return pins.concat(rows.filter((item: Diary) => !item.pinned)).slice(0, 2);
}

export function displayTitle(entry: Diary): string {
  return entry.title || entry.content.split('\n')[0].slice(0, 28);
}
