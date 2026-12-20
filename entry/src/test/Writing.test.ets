import { describe, expect, it } from '@ohos/hypium';
import { ChatTurn, chatPayload } from '../main/ets/model/Chat';
import { appendText, draftFromText, fromSelection, writingPayload, storyRows, reviewChange, checkLetter } from '../main/ets/model/Writing';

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
    it('oneTapSelectionLeavesOutSceneryAndKeepsFacts', 0, () => {
      const items = ['终于通过四级啦', '带我去海边，保持30秒。', '让海浪慢一点。', '好呀', '再淡一点', '我想告诉妈妈'];
      const turns = items.map((q: string, i: number) => new ChatTurn(q, '不分享晴空的话', i));
      expect(fromSelection(turns, storyRows(turns))).assertEqual('终于通过四级啦\n我想告诉妈妈');
      expect(writingPayload('letter', '这篇', '', true, true).includes('revision')).assertFalse();
      expect(writingPayload('polish', '这篇', '', true, true).includes('revision')).assertTrue();
    });
    it('letterNoteIsOptionalSeparateAndOnlyUsedOnConsent', 0, () => {
      const note = '请聊聊小狗';
      expect(writingPayload('letter', '正文', '', true, false, '  ')).assertEqual(writingPayload('letter', '正文', '', true));
      expect(writingPayload('letter', '正文', '', true, false, note)).assertEqual(
        '{"version":1,"scene":"letter","consent":true,"source":"正文","note":"请聊聊小狗"}');
      expect(writingPayload('polish', '正文', '', true, false, note).includes(note)).assertFalse();
      expect(writingPayload('letter', '文'.repeat(1200), '', true, false, '字'.repeat(300)).includes('note')).assertTrue();
      let errors = 0;
      try { writingPayload('letter', '正文', '', false, false, note); } catch { errors++; }
      try { writingPayload('letter', '正文', '', true, false, '字'.repeat(301)); } catch { errors++; }
      expect(errors).assertEqual(2);
    });
    it('letterDoesNotAcceptTinyOrWhitespacePaddedReplies', 0, () => {
      let errors = 0;
      try { checkLetter('嗯' + ' '.repeat(150), '短篇', ''); } catch { errors++; }
      try { checkLetter('句'.repeat(100), '一页'.repeat(24), ''); } catch { errors++; }
      expect(errors).assertEqual(2);
      expect(checkLetter('句'.repeat(130) + '\n晴空', '原文', '补充').length).assertEqual(130);
      expect(checkLetter('这是我们上次见面的事。' + '句'.repeat(130), '原文', '').includes('上次见面')).assertFalse();
    });
    it('reviewFlagsChangesOfIntentNumbersAndNegation', 0, () => {
      expect(reviewChange('我想告诉妈妈', '我告诉妈妈').includes('打算')).assertTrue();
      expect(reviewChange('八块多', '八块左右').includes('价格')).assertTrue();
      expect(reviewChange('没能通过', '通过了').includes('否定')).assertTrue();
      expect(reviewChange('我想告诉妈妈', '最想告诉妈妈。')).assertEqual('');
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
