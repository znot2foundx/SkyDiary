import { describe, it, expect } from '@ohos/hypium';
import { Diary, coverEntries, matchesDiary } from '../main/ets/model/Diary';
import { Draft, readDraft, appendText } from '../main/ets/model/Writing';
import { dayKey } from '../main/ets/utils/Calendar';
import { reviewStats } from '../main/ets/model/Review';
import { monthCells } from '../main/ets/model/Month';
import { chatPayload } from '../main/ets/model/Chat';
import { exportText } from '../main/ets/model/Export';

function sample(): Draft {
  const d = new Draft();
  d.key = 'new-1';
  d.date = '2026-12-23';
  d.content = '一朵云';
  return d;
}

export default function stabilityTest() {
  describe('Stability', () => {
    it('legacyDraftAndExplicitPhotoRemoval', 0, () => {
      const d = sample();
      expect(readDraft(JSON.stringify(d), d.key, 0)?.content).assertEqual(d.content);
      d.photo = '';
      expect(readDraft(JSON.stringify(d), d.key, 0)?.photo).assertEqual('');
      d.photo = 'data:image/jpeg;base64,/9j/2Q==';
      expect(readDraft(JSON.stringify(d), d.key, 0)?.photo).assertEqual(d.photo);
    });
    it('rejectsInvalidDatesCrossEntryDraftAndUnexpectedURLs', 0, () => {
      const d = sample();
      expect(!readDraft('broken', d.key, 0)).assertTrue();
      expect(!readDraft(JSON.stringify(d), d.key, 3)).assertTrue();
      expect(!readDraft(JSON.stringify(d), 'new-2', 0)).assertTrue();
      d.photo = 'https://example.invalid/photo.jpg';
      expect(!readDraft(JSON.stringify(d), d.key, 0)).assertTrue();
      d.photo = undefined;
      d.date = '2026-02-31';
      expect(!readDraft(JSON.stringify(d), d.key, 0)).assertTrue();
    });
    it('maximumTextLengthsAndOverflow', 0, () => {
      expect(appendText('文'.repeat(9997), '终').length).assertEqual(10000);
      expect(chatPayload([], '字'.repeat(600)).includes('字'.repeat(600))).assertTrue();
      let rejected = 0;
      try { appendText('文'.repeat(9998), '终'); } catch { rejected++; }
      try { chatPayload([], '字'.repeat(601)); } catch { rejected++; }
      expect(rejected).assertEqual(2);
    });
    it('thousandEntriesKeepSearchCalendarPinsAndStatsConsistent', 0, () => {
      const entries: Diary[] = [];
      for (let i = 0; i < 1000; i++) {
        const entry = new Diary();
        entry.id = i + 1;
        entry.content = '散步'.repeat(100) + (i === 999 ? '尽头' : '');
        entry.date = dayKey(new Date(2026, 11, 23 - i));
        entry.tags = ['散步'];
        entry.pinned = i === 31 || i === 899;
        entries.push(entry);
      }
      const stats = reviewStats(entries, '2026-12-23', '2026-12-01');
      expect(stats.days).assertEqual(1000);
      expect(stats.streak).assertEqual(1000);
      expect(stats.monthDays).assertEqual(23);
      expect(stats.tags[0].count).assertEqual(1000);
      expect(coverEntries(entries)[1].id).assertEqual(900);
      expect(entries.filter((row: Diary) => matchesDiary(row, '尽头', ''))[0].id).assertEqual(1000);
      expect(monthCells('2026-11-01', entries).filter((cell) => cell.count > 0).length).assertEqual(30);
      expect(exportText(entries).includes('尽头')).assertTrue();
    });
  });
}
