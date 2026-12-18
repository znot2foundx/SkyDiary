export class Diary {
  id: number = 0;
  title: string = '';
  content: string = '';
  mood: number = 1;
  date: string = '';
  weather: string = '';
  createdAt: number = 0;
  updatedAt: number = 0;
}

export class EditorArgs {
  id: number;
  mood: number;
  weather: string;

  constructor(id: number = 0, mood: number = 1, weather: string = '') {
    this.id = id;
    this.mood = mood;
    this.weather = weather;
  }
}

export const MOODS: string[] = ['开心', '平静', '期待', '低落', '疲惫'];

export function matchesDiary(diary: Diary, query: string, mood: number): boolean {
  const word = query.trim().toLowerCase();
  return (mood < 0 || mood === diary.mood) &&
    (diary.title.toLowerCase().includes(word) || diary.content.toLowerCase().includes(word) ||
      diary.date.includes(word) || diary.weather.toLowerCase().includes(word));
}

export function sortDiary(a: Diary, b: Diary): number {
  if (a.date === b.date) {
    return b.createdAt - a.createdAt || b.id - a.id;
  }
  return a.date > b.date ? -1 : 1;
}

export function displayTitle(entry: Diary): string {
  return entry.title || entry.content.split('\n')[0].slice(0, 28);
}
