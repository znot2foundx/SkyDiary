// 兼容旧记录的“城市  天气  温度”快照和用户手动选择的天气。
export const SKIES: string[] = ['晴', '多云', '阴', '雨', '雪', '雾', '雷雨'];
export const UNKNOWN_SKY: string = '未记录';

export function weatherKind(snapshot: string): string {
  if (snapshot.includes('雷')) return '雷雨';
  if (snapshot.includes('雪')) return '雪';
  if (snapshot.includes('雨')) return '雨';
  if (snapshot.includes('雾')) return '雾';
  if (snapshot.includes('多云')) return '多云';
  if (snapshot.includes('阴')) return '阴';
  if (snapshot.includes('晴')) return '晴';
  return UNKNOWN_SKY;
}

export function weatherOnDate(day: string, originalDay: string, original: string, today: string,
  live: string): string {
  if (day === originalDay) return original;
  return day === today ? live : '';
}
