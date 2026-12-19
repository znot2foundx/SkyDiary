import { describe, expect, it } from '@ohos/hypium';
import { ProviderConfig, completionBody, completionResult, providerFailure, TRIAL_MESSAGE } from '../main/ets/model/Provider';
import { chatPayload } from '../main/ets/model/Chat';
import { writingPayload } from '../main/ets/model/Writing';

function completion(text: string): string {
  return '{"choices":[{"message":{"content":' + JSON.stringify(text) + '},"finish_reason":"stop"}]}';
}

export default function providerTest() {
  describe('Provider', () => {
    it('httpsOnlyAndNoCredentialsInDestination', 0, () => {
      const c = new ProviderConfig('https://example.invalid/v1/', 'moon-1', 'fixture');
      expect(c.label()).assertEqual('example.invalid · moon-1');
      expect(c.baseURL).assertEqual('https://example.invalid/v1');
      let bad = 0;
      for (const url of ['http://example.invalid', 'https://user:pass@example.invalid', 'https://example.invalid?q=x',
        'https://example.invalid#abc', 'https://example.invalid/v1/chat/completions', 'https://127.0.0.1']) {
        try { new ProviderConfig(url, 'm', 'fixture'); } catch { bad++; }
      }
      try { new ProviderConfig(c.baseURL, 'm', 'one\ntwo'); } catch { bad++; }
      expect(bad).assertEqual(7);
    });
    it('trialHasOnlyFixedTextAndWritingHasOnlyConfirmedMaterial', 0, () => {
      const trial = completionBody('demo', chatPayload([], TRIAL_MESSAGE), false);
      expect(trial.includes(TRIAL_MESSAGE)).assertTrue();
      expect(trial.includes('Authorization')).assertFalse();
      const text = completionBody('demo', writingPayload('excerpt', '唯一摘录', '这是什么？', true), true);
      expect(text.includes('唯一摘录')).assertTrue();
      expect(text.includes(TRIAL_MESSAGE)).assertFalse();
      expect(text.includes('uiEffect')).assertFalse();
      let rejected = false;
      try { completionBody('demo', '{"scene":"letter","consent":false}', true); } catch { rejected = true; }
      expect(rejected).assertTrue();
    });
    it('textAndConstrainedVisualSuggestions', 0, () => {
      expect(completionResult(completion('你好'), false, '问候').reply).assertEqual('你好');
      const raw = completion('{"reply":"晚安","uiEffect":{"type":"starry_sky","duration":95}}');
      expect(completionResult(raw, false, '想看看星星').uiEffect?.duration).assertEqual(30);
      expect(completionResult(raw, false, '夜深了').ambient).assertTrue();
      expect(completionResult(raw, false, '不想换背景').uiEffect === undefined).assertTrue();
      expect(completionResult(raw, true, '').uiEffect === undefined).assertTrue();
      expect(completionResult(completion('{"reply":"嗯","uiEffect":{"type":"script"}}'), false, '改页面')
        .uiEffect === undefined).assertTrue();
    });
    it('routineMessagesAndRefusalsCannotTriggerProviderSuggestions', 0, () => {
      const raw = completion('{"reply":"我在","uiEffect":{"type":"starry_sky"}}');
      expect(completionResult(raw, false, '好呀', '要不要一起听雨？').uiEffect?.type).assertEqual('light_rain');
      expect(completionResult(raw, false, '好呀', '一起聊聊吗？').uiEffect === undefined).assertTrue();
      for (const text of ['晚上吃了面', '不要让页面变暗', '我想起了星空', '好难过，睡不着', '不用调背景']) {
        expect(completionResult(raw, false, text).uiEffect === undefined).assertTrue();
      }
    });
    it('incompleteResultsAreRejectedAndErrorsAreReadable', 0, () => {
      let bad = 0;
      for (const raw of ['{}', completion('  '), completion('好').replace('stop', 'length'), completion('答'.repeat(1601))]) {
        try { completionResult(raw, false, '你好'); } catch { bad++; }
      }
      expect(bad).assertEqual(4);
      expect(providerFailure(307).includes('重定向')).assertTrue();
      expect(providerFailure(401).includes('鉴权')).assertTrue();
      expect(providerFailure(429).includes('额度')).assertTrue();
      expect(providerFailure(500).includes('不可用')).assertTrue();
    });
  });
}
