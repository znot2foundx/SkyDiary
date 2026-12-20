import { describe, expect, it } from '@ohos/hypium';
import { ChatTurn, chatFailure, chatPayload, describeModel, readReply, journalPayload, historyReply, journalReply, ensureFreshReply } from '../main/ets/model/Chat';
import { completionBody } from '../main/ets/model/Provider';
import { ConversationBook, startsGroup } from '../main/ets/model/Conversation';

interface Message {
  content: string;
  role: string;
}

interface Payload {
  scene: string;
  messages: Message[];
}

export default function chatTest() {
  describe('Chat', () => {
    it('stampUsesTheSendTimeAcrossMinuteAndDayBoundaries', 0, () => {
      const start = new Date(2026, 11, 20, 12, 59, 59).getTime();
      expect(startsGroup(start)).assertTrue();
      expect(startsGroup(start + 299999, start)).assertFalse();
      expect(startsGroup(start + 300000, start)).assertTrue();
      expect(startsGroup(start - 1, start)).assertTrue();
      const midnight = new Date(2026, 11, 21).getTime();
      expect(startsGroup(midnight, midnight - 1)).assertTrue();
    });
    it('groupMarksFollowTheVisibleWindowWhenOlderTurnsAreLoaded', 0, () => {
      const book = new ConversationBook();
      const start = new Date(2026, 11, 20, 13).getTime();
      for (let n = 0; n < 25; n++) book.append(new ChatTurn('问', '答', start + n * 1000));
      expect(book.timeMarks.length).assertEqual(1);
      expect(book.timeMarks[0]).assertEqual(start + 1000);
      book.limit = 48;
      expect(book.timeMarks[0]).assertEqual(start);
      const pending = start + 324000;
      expect(startsGroup(pending, book.active?.last())).assertTrue();
      book.append(new ChatTurn('过一会儿', '好', pending));
      expect(book.timeMarks.length).assertEqual(2);
      expect(book.timeMarks[1]).assertEqual(pending);
    });
    it('aRepeatedAnswerCannotAppendToAnOrdinaryFollowup', 0, () => {
      const reply = '今天吃的面这么香呀，你今天是在哪家店买的？';
      const turns = [new ChatTurn('面好香！', reply, 1)];
      let blocked = false;
      try { ensureFreshReply(turns, '就是学校北门那家。', reply.replace('？', '。')); } catch { blocked = true; }
      expect(blocked).assertTrue();
      ensureFreshReply(turns, '请再说一遍', reply);
      ensureFreshReply(turns, '就是学校北门那家。', '啊，原来在北门。');
    });
    it('directoryResumesLatestThreadWithoutLeakingOtherWindows', 0, () => {
      const book = new ConversationBook();
      book.resume('', '2026-12-19');
      const first = book.append(new ChatTurn('昨天', '旧消息', 1));
      book.resume('', '2026-12-20');
      expect(book.turns.length).assertEqual(0);
      const today = book.append(new ChatTurn('今天', '第一段', 2));
      book.select('');
      expect(book.threads.length).assertEqual(2);
      expect(book.turns.length).assertEqual(0);
      book.append(new ChatTurn('新话题', '第二段', 3));
      expect(book.threads.length).assertEqual(3);
      expect(chatPayload(book.turns, '再聊聊').includes('第一段')).assertFalse();
      book.select(today.id);
      book.append(new ChatTurn('接着说', '嗯', 4));
      book.resume('', '2026-12-20');
      expect(book.current).assertEqual(today.id);
      expect(book.turns.length).assertEqual(2);
      book.remove(today.id);
      expect(book.turns[0].question).assertEqual('新话题');
      book.select(first.id);
      expect(book.day).assertEqual('2026-12-19');
    });
    it('allTurnsRemainAvailableButOtherReceiversCannotAppend', 0, () => {
      const book = new ConversationBook();
      book.resume('demo');
      for (let i = 0; i < 52; i++) book.append(new ChatTurn('问题' + i, '回答', i));
      expect(book.turns.length).assertEqual(52);
      expect(book.visible.length).assertEqual(24);
      const id = book.current;
      book.resume('');
      expect(book.turns.length).assertEqual(0);
      book.select(id);
      expect(book.otherModel).assertTrue();
      let rejected = false;
      try { book.append(new ChatTurn('不同服务', '答复', 52)); } catch { rejected = true; }
      expect(rejected).assertTrue();
      book.resume('demo');
      expect(book.turns[0].question).assertEqual('问题0');
    });
    it('archivedExcerptStaysOutOfLaterPrompts', 0, () => {
      const t = new ChatTurn('我想和你分享这一段', '好', 10);
      t.excerpt = '此前分享的片段';
      const payload = journalPayload([t], '继续', '本次分享的片段', true);
      expect(payload.includes('此前分享的片段')).assertFalse();
      expect(payload.includes('本次分享的片段')).assertTrue();
    });
    it('sharingCannotAskForAnAlreadyConfirmedPassage', 0, () => {
      const text = '午饭没找到。后来才看见门边的保温袋。';
      const reply = journalReply('我想和你分享这一段', '好，我听着呢，是哪一段？', text);
      expect(reply.includes('哪一段')).assertFalse();
      expect(reply.includes('保温袋')).assertTrue();
      const answer = '你绕回门口才发现那只保温袋，难怪会觉得好气又好笑。';
      expect(journalReply('刚刚发你了啊', answer, text)).assertEqual(answer);
    });
    it('factRecallChecksTheActualPassageAndRejectsInventedLocations', 0, () => {
      const text = '手机落在宿舍。在门口转了两圈，蓝色保温袋就靠在花盆旁。饭凉了。';
      const answer = journalReply('蓝色保温袋最后在哪里？', '保温袋塞到了床底下。', text);
      expect(answer.includes('花盆')).assertTrue();
      expect(answer.includes('床底')).assertFalse();
      expect(journalReply('还记得手机在哪儿吗', '「手机落在宿舍」', text).includes('宿舍')).assertTrue();
      expect(journalReply('你觉得哪里值得接着写', '从门口写起吧。', text)).assertEqual('从门口写起吧。');
    });
    it('newPassageDoesNotMixOldQuestionsIntoTheNextOne', 0, () => {
      const before = new ChatTurn('旧问题', '旧回答', 1);
      before.excerpt = '上次内容';
      const current = new ChatTurn('新问题', '新回答', 2);
      current.excerpt = '本次内容';
      const next = journalPayload([before, current], '接着说', '本次内容', true);
      expect(next.includes('旧问题')).assertFalse();
      expect(next.includes('新回答')).assertTrue();
      expect(journalPayload([before], '接着说', '本次内容', true).includes('旧回答')).assertFalse();
    });
    it('onlySendsWhitelistedChatFields', 0, () => {
      const raw = chatPayload([new ChatTurn('散步', '去哪儿？', 123456789)], '  湖边  ');
      expect(raw).assertEqual('{"scene":"free_chat","messages":[{"role":"user","content":"散步"},' +
        '{"role":"assistant","content":"去哪儿？"},{"role":"user","content":"湖边"}]}');
    });
    it('onlyLastSixCompleteTurns', 0, () => {
      const turns: ChatTurn[] = [];
      for (let i = 1; i <= 10; i++) turns.push(new ChatTurn('问题' + i, '回答' + i, i));
      const json = JSON.parse(chatPayload(turns, '继续')) as Payload;
      expect(json.messages.length).assertEqual(13);
      expect(json.messages[0].content).assertEqual('问题5');
      expect(json.messages[11].content).assertEqual('回答10');
      expect(json.messages[12].role).assertEqual('user');
    });
    it('boundedContextNeverSplitsTurns', 0, () => {
      const turns = [new ChatTurn('一', '二', 1), new ChatTurn('问'.repeat(600), '答'.repeat(1600), 2)];
      const exact = JSON.parse(chatPayload(turns, '新'.repeat(300))) as Payload;
      expect(exact.messages.length).assertEqual(3);
      const over = JSON.parse(chatPayload(turns, '新'.repeat(301))) as Payload;
      expect(over.messages.length).assertEqual(1);
    });
    it('rejectBlankAndOversized', 0, () => {
      let errors = 0;
      for (const raw of ['   ', '字'.repeat(601)]) {
        try { chatPayload([], raw); } catch { errors++; }
      }
      expect(errors).assertEqual(2);
    });
    it('strictReplyFormat', 0, () => {
      let errors = 0;
      for (const raw of ['not-json', '{}', 'null', '{"reply":123}', '{"reply":" "}',
        '{"reply":"' + '答'.repeat(1601) + '"}']) {
        try { readReply(raw); } catch { errors++; }
      }
      expect(errors).assertEqual(6);
      expect(readReply('{"reply":" 你好 ","uiEffect":"ignored"}')).assertEqual('你好');
    });
    it('distinguishRetryCauses', 0, () => {
      expect(chatFailure(404).includes('更新')).assertTrue();
      expect(chatFailure(429).includes('处理')).assertTrue();
      expect(chatFailure(504).includes('超时')).assertTrue();
      expect(chatFailure(503).includes('模型')).assertTrue();
      expect(chatFailure(502).includes('不完整')).assertTrue();
      expect(chatFailure(0).includes('start-chat')).assertTrue();
    });
    it('journalContextHasSeparateConsentAndFourTurnLimit', 0, () => {
      const turns: ChatTurn[] = [];
      for (let i = 1; i <= 6; i++) turns.push(new ChatTurn('问' + i, '答' + i, i));
      const raw = journalPayload(turns, '接着读', '独立片段', true);
      const external = completionBody('demo', raw, false);
      expect(external.includes('独立片段')).assertTrue();
      expect(external.includes('答6')).assertTrue();
      expect(external.includes('问2')).assertFalse();
      expect(external.includes('问3')).assertTrue();
      expect(completionBody('demo', chatPayload([], '继续'), false).includes('独立片段')).assertFalse();
      let bad = 0;
      try { journalPayload([], '问', '禁止', false); } catch { bad++; }
      try { journalPayload([], '问', '字'.repeat(1201), true); } catch { bad++; }
      try { completionBody('demo', raw.replace('"consent":true', '"consent":false'), false); } catch { bad++; }
      expect(bad).assertEqual(3);
    });
    it('oldBubblesAndNestedRelayTextHideMetadata', 0, () => {
      const mixed = '飘雪啦。\n\x60\x60\x60json\n{"reply":"飘雪啦。","uiEffect":{"type":"snowfall"}}';
      expect(historyReply(mixed)).assertEqual('飘雪啦。');
      expect(historyReply('{"reply":')).assertEqual('这条回复未完整保存。');
      expect(readReply('{"reply":' + JSON.stringify(mixed) + '}')).assertEqual('飘雪啦。');
    });
    it('checkLocalProviderWithoutChat', 0, () => {
      const profile = '{"provider":"ollama","model":"qwen3:4b","installed":true,"busy":false}';
      expect(describeModel(profile).includes('qwen3:4b')).assertTrue();
      expect(describeModel(profile.replace('true', 'false')).includes('尚未安装')).assertTrue();
      let rejected = false;
      try { describeModel(profile.replace('ollama', 'external')); } catch { rejected = true; }
      expect(rejected).assertTrue();
    });
  });
}
