const DAYS: string[] = ['日', '一', '二', '三', '四', '五', '六'];

export function padded(value: number): string {
  return value.toString().padStart(2, '0');
}

// 使用本地日历日期，避免 UTC 转换把凌晨的日记归到前一天。
export function dayKey(date: Date = new Date()): string {
  return `${date.getFullYear()}-${padded(date.getMonth() + 1)}-${padded(date.getDate())}`;
}

export function dateFromKey(key: string): Date {
  return new Date(Number(key.slice(0, 4)), Number(key.slice(5, 7)) - 1, Number(key.slice(8, 10)));
}

export function prettyDay(key: string): string {
  const date = dateFromKey(key);
  return `${date.getMonth() + 1}月${date.getDate()}日  星期${DAYS[date.getDay()]}`;
}

export function clockText(timestamp: number): string {
  const date = new Date(timestamp);
  return `${padded(date.getHours())}:${padded(date.getMinutes())}`;
}

export function countDays(keys: string[]): number {
  return new Set<string>(keys).size;
}
