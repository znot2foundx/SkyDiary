import { Diary } from './Diary';
import { dateFromKey, dayKey } from '../utils/Calendar';
import { SKIES, UNKNOWN_SKY, weatherKind } from './Sky';

export class TagCount {
  label: string;
  count: number = 1;

  constructor(label: string) {
    this.label = label;
  }
}

export class JournalFilter {
  tag: string;
  date: string;

  constructor(tag: string = '', date: string = '') {
    this.tag = tag;
    this.date = date;
  }

  matches(entry: Diary): boolean {
    return (!this.tag || entry.tags.includes(this.tag)) && (!this.date || entry.date === this.date);
  }
}

export class ReviewStats {
  days: number = 0;
  streak: number = 0;
  monthDays: number = 0;
  monthEntries: number = 0;
  tags: TagCount[] = [];
  skies: string[] = [...SKIES, UNKNOWN_SKY];
  counts: number[] = this.skies.map(() => 0);
}

export function rankedTags(entries: Diary[]): TagCount[] {
  const all = new Map<string, TagCount>();
  for (const entry of entries) {
    new Set<string>(entry.tags).forEach((label: string) => {
      if (!label.trim()) return;
      const item = all.get(label);
      if (item) item.count++;
      else all.set(label, new TagCount(label));
    });
  }
  // Entries are newest first. Preserve that order when counts tie.
  return Array.from(all.values()).sort((a: TagCount, b: TagCount) => b.count - a.count);
}

export function reviewStats(entries: Diary[], today: string, month: string): ReviewStats {
  const result = new ReviewStats();
  const dates = new Set<string>();
  const prefix = month.slice(0, 7);
  for (const entry of entries) {
    if (entry.date.startsWith(prefix)) {
      result.monthEntries++;
      if (!dates.has(entry.date)) result.monthDays++;
    }
    dates.add(entry.date);
    result.counts[result.skies.indexOf(weatherKind(entry.weather))]++;
  }
  result.days = dates.size;
  result.tags = rankedTags(entries);
  // Keep yesterday's run alive while today is still available to write.
  const cursor = dateFromKey(today);
  if (!dates.has(today)) cursor.setDate(cursor.getDate() - 1);
  while (dates.has(dayKey(cursor))) {
    result.streak++;
    cursor.setDate(cursor.getDate() - 1);
  }
  return result;
}
