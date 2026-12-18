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

const DAILY_PROMPTS: string[] = [
  '今天，有什么想记住的瞬间？', '今天的天空，让你想起了什么？',
  '如果今天是一张照片，你会拍下什么？', '今天听到的哪句话，让你停了一下？',
  '今天有什么意料之外的小事？', '回家的路上，你注意到了什么？',
  '今天的哪一刻，你很想和别人分享？'
];

export function dailyPrompt(day: string): string {
  return DAILY_PROMPTS[dateFromKey(day).getDay()];
}
