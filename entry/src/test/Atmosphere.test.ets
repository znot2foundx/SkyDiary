import { describe, expect, it } from '@ohos/hypium';
import { Atmosphere, LIGHT_RAIN, STARRY_SKY, SUNSHINE, RESET } from '../main/ets/model/Atmosphere';
import { readChatResponse, ChatTurn } from '../main/ets/model/Chat';
import { AtmosphereViewModel } from '../main/ets/viewmodel/AtmosphereViewModel';

export default function atmosphereTest() {
  describe('Atmosphere', () => {
    it('onlyFourTypesWithConservativeDefaults', 0, () => {
      for (const type of [SUNSHINE, LIGHT_RAIN, STARRY_SKY, RESET]) {
        const effect = readChatResponse('{"reply":"好","uiEffect":{"type":"' + type + '"}}').uiEffect;
        expect(effect?.type).assertEqual(type);
        expect(effect?.duration).assertEqual(15);
        expect(effect?.intensity).assertEqual(0.7);
      }
    });
    it('keepTextOnUnknownEffectOrInvalidShape', 0, () => {
      for (const bad of ['"rain"', 'null', '[]', '1', '{"type":"snow"}', '{"type":"sunshine","duration":"6"}',
        '{"type":"sunshine","intensity":null}', '{"type":"light_rain","code":"x"}', '{"type":"reset","duration":false}']) {
        const response = readChatResponse('{"reply":" 你好 ","uiEffect":' + bad + '}');
        expect(response.reply).assertEqual('你好');
        expect(response.uiEffect === undefined).assertTrue();
      }
      expect(readChatResponse('{"reply":"旧版本"}').uiEffect === undefined).assertTrue();
    });
    it('clampFiniteNumbers', 0, () => {
      const low = readChatResponse('{"reply":"好","uiEffect":{"type":"sunshine","duration":-5,"intensity":-1}}');
      const high = readChatResponse('{"reply":"好","uiEffect":{"type":"starry_sky","duration":100,"intensity":3}}');
      expect(low.uiEffect?.duration).assertEqual(5);
      expect(low.uiEffect?.intensity).assertEqual(0);
      expect(high.uiEffect?.duration).assertEqual(30);
      expect(high.uiEffect?.intensity).assertEqual(1);
    });
    it('historyHasNoCommandToReplay', 0, () => {
      const response = readChatResponse('{"reply":"好","uiEffect":{"type":"light_rain"}}');
      const turn = new ChatTurn('听雨', response.reply, 1);
      expect(JSON.stringify(turn)).assertEqual('{"question":"听雨","answer":"好","time":1}');
    });
    it('newChoiceWinsOverLateReply', 0, () => {
      const vm = new AtmosphereViewModel();
      const ticket = vm.ticket();
      vm.accept(vm.ticket(), new Atmosphere(SUNSHINE));
      vm.accept(vm.ticket(), new Atmosphere(LIGHT_RAIN));
      vm.accept(ticket, new Atmosphere(STARRY_SKY));
      expect(vm.current?.type).assertEqual(LIGHT_RAIN);
      expect(vm.remaining).assertEqual(15);
      const pending = vm.ticket();
      vm.reset();
      vm.accept(pending, new Atmosphere(SUNSHINE));
      expect(vm.current === undefined).assertTrue();
      expect(vm.remaining).assertEqual(0);
    });
    it('automaticOffAndReducedMotion', 0, () => {
      const vm = new AtmosphereViewModel();
      vm.setAutomatic(false);
      vm.accept(vm.ticket(), new Atmosphere(SUNSHINE));
      expect(vm.current === undefined).assertTrue();
      vm.setReduced(true);
      vm.setAutomatic(true);
      vm.accept(vm.ticket(), new Atmosphere(LIGHT_RAIN));
      expect(vm.current?.type).assertEqual(LIGHT_RAIN);
      expect(vm.reduced).assertTrue();
      vm.reset();
    });
    it('subtleChangesHaveACooldownButExplicitRequestsOverrideIt', 0, () => {
      const vm = new AtmosphereViewModel();
      vm.accept(vm.ticket(), new Atmosphere(SUNSHINE), true, 10);
      expect(vm.current?.type).assertEqual(SUNSHINE);
      vm.reset();
      vm.accept(vm.ticket(), new Atmosphere(STARRY_SKY), true, 55000);
      expect(vm.current === undefined).assertTrue();
      vm.accept(vm.ticket(), new Atmosphere(LIGHT_RAIN), false, 55000);
      expect(vm.current?.type).assertEqual(LIGHT_RAIN);
      vm.reset();
      vm.accept(vm.ticket(), new Atmosphere(STARRY_SKY), true, 120000);
      expect(vm.current?.type).assertEqual(STARRY_SKY);
      vm.reset();
    });
    it('resetAndZeroHaveNoTimer', 0, () => {
      const vm = new AtmosphereViewModel();
      vm.accept(vm.ticket(), new Atmosphere(SUNSHINE, 8));
      expect(vm.remaining).assertEqual(8);
      vm.accept(vm.ticket(), new Atmosphere(RESET));
      expect(vm.current === undefined).assertTrue();
      vm.accept(vm.ticket(), new Atmosphere(STARRY_SKY, 20, 0));
      expect(vm.remaining).assertEqual(0);
    });
  });
}
