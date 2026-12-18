import { dayKey, dateFromKey } from '../utils/Calendar';
import { Diary } from './Diary';
import { weatherKind, UNKNOWN_SKY } from './Sky';

export class CalendarCell {
  date: string = '';
  number: number = 0;
  count: number = 0;
  sky: string = UNKNOWN_SKY;
}

export function moveMonth(key: string, delta: number): string {
  const date = dateFromKey(key);
  date.setDate(1);
  date.setMonth(date.getMonth() + delta);
  return dayKey(date);
}

export function monthCells(month: string, entries: Diary[]): CalendarCell[] {
  const start = dateFromKey(moveMonth(month, 0));
  const lead = (start.getDay() + 6) % 7;
  const length = new Date(start.getFullYear(), start.getMonth() + 1, 0).getDate();
  const cells: CalendarCell[] = [];
  for (let i = 0; i < Math.ceil((lead + length) / 7) * 7; i++) {
    const cell = new CalendarCell();
    const day = i - lead + 1;
    if (day > 0 && day <= length) {
      cell.number = day;
      cell.date = dayKey(new Date(start.getFullYear(), start.getMonth(), day));
    }
    cells.push(cell);
  }
  for (const row of entries) {
    if (!row.date.startsWith(month.slice(0, 7))) continue;
    const cell = cells[lead + Number(row.date.slice(8)) - 1];
    if (!cell || row.date !== cell.date) continue;
    cell.count++;
    // 同日多篇时，用记录顺序中最近一篇有天气的日记。
    if (cell.sky === UNKNOWN_SKY) cell.sky = weatherKind(row.weather);
  }
  return cells;
}
