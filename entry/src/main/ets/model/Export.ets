import { Diary } from './Diary';

// This is a reading copy, not a database backup. Explicitly select fields.
export function exportText(entries: Diary[]): string {
  const pages = entries.map((item: Diary) => {
    const tags = item.tags.length ? '  #' + item.tags.join(' #') : '';
    const heading = item.date + (item.weather ? '  ' + item.weather : '') + tags;
    return heading + '\n' + (item.title ? item.title + '\n' : '') + '\n' + item.content;
  });
  return '晴空日记  ·  ' + entries.length + ' 篇\n\n' + pages.join('\n\n────────────\n\n') + '\n';
}
