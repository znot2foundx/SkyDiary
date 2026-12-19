import { describe, expect, it } from '@ohos/hypium';
import { Diary } from '../main/ets/model/Diary';
import { JournalFilter, reviewStats } from '../main/ets/model/Review';
import { exportText } from '../main/ets/model/Export';

function entry(date: string, tags: string[] = [], weather: string = ''): Diary {
  const row = new Diary();
  row.date = date;
  row.tags = tags;
  row.weather = weather;
  return row;
}

export default function reviewTest() {
  describe('Review', () => {
    it('emptyAndInterruptedRuns', 0, () => {
      expect(reviewStats([], '2026-01-03', '2026-01-01').streak).assertEqual(0);
      expect(reviewStats([entry('2026-01-01')], '2026-01-03', '2026-01-01').streak).assertEqual(0);
    });
    it('duplicatesAndYearBoundary', 0, () => {
      const stats = reviewStats([entry('2026-01-01'), entry('2026-01-01'), entry('2025-12-31')],
        '2026-01-02', '2026-01-01');
      expect(stats.streak).assertEqual(2);
      expect(stats.days).assertEqual(2);
      expect(stats.monthDays).assertEqual(1);
      expect(stats.monthEntries).assertEqual(2);
    });
    it('leapDayRestoresRunAndDeleteBreaksIt', 0, () => {
      const rows = [entry('2024-03-01'), entry('2024-02-28')];
      rows.push(entry('2024-02-29'));
      expect(reviewStats(rows, '2024-03-01', '2024-02-01').streak).assertEqual(3);
      rows.pop();
      expect(reviewStats(rows, '2024-03-01', '2024-02-01').streak).assertEqual(1);
    });
    it('tagsAreCountedOncePerEntryAndWeatherByEntry', 0, () => {
      const stats = reviewStats([entry('2026-05-01', ['旅行', '旅行', '学校'], '中雨'),
        entry('2026-05-01', ['学校'])], '2026-05-01', '2026-05-01');
      expect(stats.tags[0].label).assertEqual('学校');
      expect(stats.tags[0].count).assertEqual(2);
      expect(stats.tags[1].count).assertEqual(1);
      expect(stats.counts[stats.skies.indexOf('雨')]).assertEqual(1);
      expect(stats.counts[stats.skies.indexOf('未记录')]).assertEqual(1);
    });
    it('readingCopyOmitsPrivateMetadataAndLetters', 0, () => {
      const row = entry('2026-05-21', ['校园'], '雨');
      row.content = '在湖边听雨。';
      row.letter = '不应导出的回信';
      row.id = 96725;
      const result = exportText([row]);
      expect(result.includes('在湖边听雨。')).assertTrue();
      expect(result.includes('#校园')).assertTrue();
      expect(result.includes(row.letter)).assertFalse();
      expect(result.includes('96725')).assertFalse();
    });
    it('exactTagAndDateAreIndependent', 0, () => {
      const row = entry('2026-02-01', ['旅行计划']);
      row.title = '旅行';
      expect(new JournalFilter('旅行').matches(row)).assertFalse();
      expect(new JournalFilter('旅行计划').matches(row)).assertTrue();
      expect(new JournalFilter('', '2026-02-01').matches(row)).assertTrue();
      expect(new JournalFilter('', '2026-02-02').matches(row)).assertFalse();
    });
  });
}
