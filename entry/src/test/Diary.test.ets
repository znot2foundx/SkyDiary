import { describe, it, expect } from '@ohos/hypium';
import { Diary, displayTitle, matchesDiary, sortDiary } from '../main/ets/model/Diary';
import { countDays, dayKey, dateFromKey } from '../main/ets/utils/Calendar';

export default function diaryTest() {
  describe('Diary', () => {
    it('localDateRoundtrip', 0, () => {
      expect(dayKey(new Date(2026, 0, 1, 0, 1))).assertEqual('2026-01-01');
      expect(dayKey(dateFromKey('2024-02-29'))).assertEqual('2024-02-29');
    });
    it('distinctDays', 0, () => {
      expect(countDays(['2026-01-10', '2026-01-10', '2026-01-11'])).assertEqual(2);
      expect(countDays([])).assertEqual(0);
    });
    it('queryAndMoodAreCombined', 0, () => {
      const item = new Diary();
      item.title = 'Sunrise';
      item.content = '在海边看日出';
      item.mood = 2;
      item.weather = '厦门  晴  21°C';
      item.date = '2026-01-05';
      expect(matchesDiary(item, ' sunrise ', 2)).assertTrue();
      expect(matchesDiary(item, '海边', 1)).assertFalse();
      expect(matchesDiary(item, '厦门', -1)).assertTrue();
      expect(matchesDiary(item, '2026-01', 2)).assertTrue();
    });
    it('untitledDiaryUsesFirstLine', 0, () => {
      const item = new Diary();
      item.content = '第一行\n第二行';
      expect(displayTitle(item)).assertEqual('第一行');
    });
    it('sortByRecordedDayThenCreation', 0, () => {
      const first = new Diary();
      first.date = '2026-02-12';
      first.createdAt = 8;
      const second = new Diary();
      second.date = '2026-01-10';
      second.createdAt = 18;
      expect(sortDiary(first, second) < 0).assertTrue();
      second.date = first.date;
      expect(sortDiary(first, second) > 0).assertTrue();
    });
  });
}
