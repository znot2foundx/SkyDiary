import { describe, it, expect } from '@ohos/hypium';
import { Diary, displayTitle, matchesDiary, sortDiary, coverEntries, parseTags } from '../main/ets/model/Diary';
import { monthCells, moveMonth } from '../main/ets/model/Month';
import { weatherKind, weatherOnDate, UNKNOWN_SKY } from '../main/ets/model/Sky';
import { countDays, dailyPrompt, dayKey, dateFromKey } from '../main/ets/utils/Calendar';

export default function diaryTest() {
  describe('Diary', () => {
    it('localDateRoundtrip', 0, () => {
      expect(dayKey(new Date(2026, 0, 1, 0, 1))).assertEqual('2026-01-01');
      expect(dayKey(dateFromKey('2024-02-29'))).assertEqual('2024-02-29');
    });
    it('dailyWritingPromptsFollowLocalWeek', 0, () => {
      expect(dailyPrompt('2026-12-18') === dailyPrompt('2026-12-19')).assertFalse();
      expect(dailyPrompt('2026-12-18')).assertEqual(dailyPrompt('2026-12-25'));
    });
    it('distinctDays', 0, () => {
      expect(countDays(['2026-01-10', '2026-01-10', '2026-01-11'])).assertEqual(2);
      expect(countDays([])).assertEqual(0);
    });
    it('queryAndSkyAreCombined', 0, () => {
      const item = new Diary();
      item.title = 'Sunrise';
      item.content = '在海边看日出';
      item.tags = ['远足', '旅行'];
      item.weather = '厦门  晴  21°C';
      item.date = '2026-01-05';
      expect(matchesDiary(item, ' sunrise ', '晴')).assertTrue();
      expect(matchesDiary(item, '海边', '多云')).assertFalse();
      expect(matchesDiary(item, '厦门', '')).assertTrue();
      expect(matchesDiary(item, '2026-01', '晴')).assertTrue();
      expect(matchesDiary(item, '#旅行', '晴')).assertTrue();
    });
    it('monthStartsOnMonday', 0, () => {
      expect(moveMonth('2026-01-31', -1)).assertEqual('2025-12-01');
      const days = monthCells('2024-02-01', []);
      expect(days[3].date).assertEqual('2024-02-01');
      expect(days[31].date).assertEqual('2024-02-29');
      expect(monthCells('2025-03-01', []).length).assertEqual(42);
    });
    it('doodlesUseNewestWeatherOnThatDay', 0, () => {
      const first = new Diary();
      first.date = '2026-12-01';
      const second = new Diary();
      second.date = first.date;
      second.weather = '福州  小雨  15°C';
      const third = new Diary();
      third.date = first.date;
      third.weather = '晴';
      const days = monthCells('2026-12-01', [first, second, third]);
      expect(days[1].count).assertEqual(3);
      expect(days[1].sky).assertEqual('雨');
      expect(days[2].count).assertEqual(0);
    });
    it('pinDoesNotReorderTimeline', 0, () => {
      const a = new Diary();
      a.id = 1;
      const b = new Diary();
      b.id = 2;
      const c = new Diary();
      c.id = 3;
      c.pinned = true;
      const original = [a, b, c];
      const covers = coverEntries(original);
      expect(covers[0].id).assertEqual(3);
      expect(covers[1].id).assertEqual(1);
      expect(original[0].id).assertEqual(1);
    });
    it('normalizesTags', 0, () => {
      expect(parseTags(' #旅行，旅行  ＃散步、海边').join('/')).assertEqual('旅行/散步/海边');
    });
    it('weatherSymbolGroups', 0, () => {
      expect(weatherKind('晴间多云')).assertEqual('多云');
      expect(weatherKind('上海  阵雪  0°C')).assertEqual('雪');
      expect(weatherKind('雷雨')).assertEqual('雷雨');
      expect(weatherKind('')).assertEqual(UNKNOWN_SKY);
    });
    it('backdatingClearsTodayWeather', 0, () => {
      expect(weatherOnDate('2026-01-10', '2026-01-11', '晴', '2026-01-11', '晴')).assertEqual('');
      expect(weatherOnDate('2026-01-10', '2026-01-10', '雪', '2026-01-11', '晴')).assertEqual('雪');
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
