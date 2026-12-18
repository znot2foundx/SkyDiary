import { describe, expect, it } from '@ohos/hypium';
import { ChatTurn, chatFailure, chatPayload, describeModel, readReply } from '../main/ets/model/Chat';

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
