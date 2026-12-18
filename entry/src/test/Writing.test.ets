import { describe, expect, it } from '@ohos/hypium';
import { ChatTurn, chatPayload } from '../main/ets/model/Chat';
import { appendText, draftFromText, fromSelection, writingPayload } from '../main/ets/model/Writing';

export default function writingTest() {
  describe('Writing', () => {
    it('explicitSingleUseSelectionOnly', 0, () => {
      const text = writingPayload('excerpt', ' 私人测试句 ', ' 哪个细节？ ', true);
      expect(text).assertEqual('{"version":1,"scene":"excerpt","consent":true,"source":"私人测试句",' +
        '"question":"哪个细节？"}');
      expect(chatPayload([], '接着聊').includes('私人测试句')).assertFalse();
      expect(writingPayload('letter', '新的日记', '不相关的问题', true).includes('question')).assertFalse();
    });
    it('noConsentAndUnknownTasksRejected', 0, () => {
      let count = 0;
      try { writingPayload('polish', '原文', '', false); } catch { count++; }
      try { writingPayload('free_chat', '原文', '', true); } catch { count++; }
      try { writingPayload('letter', '  ', '', true); } catch { count++; }
      try { writingPayload('excerpt', '原文', '', true); } catch { count++; }
      try { writingPayload('excerpt', '原文', '问'.repeat(301), true); } catch { count++; }
      try { writingPayload('draft', '字'.repeat(1201), '', true); } catch { count++; }
      expect(count).assertEqual(6);
      expect(writingPayload('polish', '字'.repeat(1200), '', true).includes('polish')).assertTrue();
    });
    it('userOnlyChronologicalFragments', 0, () => {
      const turns = [new ChatTurn('甲', '助手一', 1), new ChatTurn('乙', '助手二', 2), new ChatTurn('丙', '助手三', 3)];
      expect(fromSelection(turns, [2, 0, 2])).assertEqual('甲\n丙');
      expect(fromSelection(turns, [])).assertEqual('');
    });
    it('draftTitleAndFallback', 0, () => {
      const normal = draftFromText('桥上\n\n夜里有风。');
      expect(normal.title).assertEqual('桥上');
      expect(normal.content).assertEqual('夜里有风。');
      expect(draftFromText('只有一行').content).assertEqual('只有一行');
      expect(draftFromText('长'.repeat(61) + '\n正文').content.length).assertEqual(64);
    });
    it('appendNeverOverwritesOrTruncates', 0, () => {
      expect(appendText('原文', '新句')).assertEqual('原文\n\n新句');
      expect(appendText('', '新句')).assertEqual('新句');
      let rejected = false;
      try { appendText('原'.repeat(9998), '新'); } catch { rejected = true; }
      expect(rejected).assertTrue();
    });
  });
}
