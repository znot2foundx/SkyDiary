import { describe, it, expect } from '@ohos/hypium';
import { offlineReply } from '../main/ets/model/Offline';
import { COAST, STARRY_SKY, SNOWFALL } from '../main/ets/model/Atmosphere';
import { AtmosphereViewModel } from '../main/ets/viewmodel/AtmosphereViewModel';

function send(vm: AtmosphereViewModel, text: string): void {
  const result = offlineReply(text);
  vm.respond(vm.beginTurn(text), text, result.uiEffect, result.ambient, Date.now(), result.support);
}

export default function offlineTest() {
  describe('Offline', () => {
    it('sceneSpeedIntensityReset', 0, () => {
      const vm = new AtmosphereViewModel();
      send(vm, '带我去海边');
      expect(vm.current?.type).assertEqual(COAST);
      const intensity = vm.current?.intensity ?? 0;
      send(vm, '再慢一点');
      expect(vm.tempo < 1).assertTrue();
      send(vm, '再淡一点');
      expect((vm.current?.intensity ?? 1) < intensity).assertTrue();
      send(vm, '换回实况');
      expect(!vm.current).assertTrue();
    });
    it('sampleScenesAndPraise', 0, () => {
      const vm = new AtmosphereViewModel();
      send(vm, '想看星空');
      expect(vm.current?.type).assertEqual(STARRY_SKY);
      send(vm, '想看雪');
      expect(vm.current?.type).assertEqual(SNOWFALL);
      send(vm, '我坚持练字六十天了');
      expect(!!vm.current).assertTrue();
      const original = vm.current;
      send(vm, '只听我说，别换画面');
      expect(vm.current === original).assertTrue();
    });
    it('localPromptsAndFallback', 0, () => {
      expect(offlineReply('你好').reply.includes('你好')).assertTrue();
      expect(offlineReply('给我写作灵感').reply.endsWith('？')).assertTrue();
      expect(offlineReply('12345').reply.includes('离线')).assertTrue();
    });
  });
}
