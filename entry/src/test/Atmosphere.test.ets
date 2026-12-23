import { describe, expect, it } from '@ohos/hypium';
import { Atmosphere, LIGHT_RAIN, STARRY_SKY, SUNSHINE, RESET, MIST, SNOWFALL, THUNDERSTORM,
  adjustment, sceneForEffect, feelingScene, requestedAccent, detailChange, editReply, foregroundMotifs } from '../main/ets/model/Atmosphere';
import { readChatResponse, ChatTurn } from '../main/ets/model/Chat';
import { AtmosphereViewModel } from '../main/ets/viewmodel/AtmosphereViewModel';

export default function atmosphereTest() {
  describe('Atmosphere', () => {
    it('foregroundSharesTwoSlotsAcrossTheConversationAndKeepsFireworksBehind', 0, () => {
      const effect = new Atmosphere('celebration', 15, 1, 'fireworks', 0, 0.7, 'music_notes');
      expect(foregroundMotifs(effect).join(',')).assertEqual('music_notes,celebration');
      effect.accent = 'hearts';
      expect(foregroundMotifs(effect).join(',')).assertEqual('hearts,music_notes');
      effect.intensity = 0.5;
      expect(foregroundMotifs(effect).join(',')).assertEqual('hearts');
      effect.intensity = 0.25;
      expect(foregroundMotifs(effect).length).assertEqual(0);
      effect.intensity = 1;
      effect.density = 0.15;
      expect(foregroundMotifs(effect).length).assertEqual(0);
    });
    it('foregroundChoosesSmallElementsAndFollowsChangesToTheScene', 0, () => {
      expect(foregroundMotifs(new Atmosphere('blossom', 20, 1, 'fireflies', 0, 0.42)).join(','))
        .assertEqual('fireflies,blossom');
      expect(foregroundMotifs(new Atmosphere('sunshine', 15, 1, 'paper_planes')).length).assertEqual(1);
      expect(foregroundMotifs(new Atmosphere('snowfall')).length).assertEqual(2);
      expect(foregroundMotifs(new Atmosphere('rainbow')).length).assertEqual(0);
      expect(foregroundMotifs().length).assertEqual(0);
    });
    it('twoMotifsCanBeIndividuallyRemovedAndEditedWithoutLosingTheScene', 0, () => {
      const vm = new AtmosphereViewModel();
      const art = new Atmosphere('celebration', 15, 1, 'music_notes', 0.28, 0.78, 'fireworks', 1.25);
      vm.respond(vm.beginTurn('一起开心'), '一起开心', art, true, 1200, 'joy');
      expect(vm.tempo).assertEqual(1.25);
      vm.respond(vm.beginTurn('再淡一点'), '再淡一点');
      expect(vm.current?.secondary).assertEqual('fireworks');
      vm.respond(vm.beginTurn('音符慢一点'), '音符慢一点');
      expect(Math.abs(vm.tempo - 0.85) < 0.001).assertTrue();
      vm.respond(vm.beginTurn('去掉烟花'), '去掉烟花');
      expect(vm.current?.accent).assertEqual('music_notes');
      expect(vm.current?.secondary).assertEqual('');
      vm.respond(vm.beginTurn('加几个爱心'), '加几个爱心');
      expect(vm.current?.accent).assertEqual('hearts');
      expect(vm.current?.secondary).assertEqual('music_notes');
      vm.respond(vm.beginTurn('收起爱心'), '收起爱心');
      expect(vm.current?.accent).assertEqual('music_notes');
      expect(vm.current?.secondary).assertEqual('');
      expect(vm.current?.type).assertEqual('celebration');
      vm.beginTurn('好的');
      expect(vm.current === undefined).assertTrue();
    });
    it('secondaryAndSpeedMustBeValidatedBeforeRendering', 0, () => {
      for (const bad of ['"secondary":"execute"', '"tempo":"slow"', '"tempo":null', '"secondary":{}']) {
        expect(readChatResponse('{"reply":"收到","uiEffect":{"type":"coast",' + bad + '}}').uiEffect === undefined).assertTrue();
      }
      const art = readChatResponse('{"reply":"好","uiEffect":{"type":"sunset","accent":"hearts","secondary":"hearts","tempo":8}}');
      expect(art.uiEffect?.secondary).assertEqual('');
      expect(art.uiEffect?.tempo).assertEqual(1.45);
      expect(editReply('加几个音符').length > 0).assertTrue();
      expect(editReply('给我加几个音符，再聊聊我的歌。')).assertEqual('');
    });
    it('localEditsAreShortAndNeverSwallowAnotherTopic', 0, () => {
      expect(editReply('泡泡慢一点')).assertEqual('嗯，让泡泡慢慢往上飘。');
      expect(editReply('再淡一点').length > 0).assertTrue();
      expect(editReply('爱心少一点').length > 0).assertTrue();
      expect(editReply('今天工作太多了，我打算明天慢一点')).assertEqual('');
      expect(editReply('请翻译“泡泡慢一点”')).assertEqual('');
      expect(editReply('这杯茶再淡一点')).assertEqual('');
    });
    it('messagesHoldAutomaticAndManualArtUntilANewTurnNoCooldownOrStaleAnswers', 0, () => {
      const vm = new AtmosphereViewModel();
      const joy = new Atmosphere('sunset', 8, 1, 'hearts');
      const key = vm.beginTurn('今晚的面太好吃了。');
      vm.respond(key, '今晚的面太好吃了。', joy, true, 1000, 'savor');
      expect(vm.remaining).assertEqual(0);
      expect(vm.current?.accent).assertEqual('hearts');
      const edit = vm.beginTurn('再淡一点');
      vm.respond(edit, '再淡一点');
      expect(vm.current?.accent).assertEqual('hearts');
      expect(vm.current?.intensity).assertEqual(0.78);
      const second = vm.beginTurn('太幸福了。');
      expect(vm.current === undefined).assertTrue();
      vm.respond(second, '太幸福了。', joy, true, 1200, 'savor');
      expect(vm.current?.accent).assertEqual('hearts');
      const before = vm.beginTurn('突然有点慌');
      const fresh = vm.beginTurn('今天是星期几？');
      vm.respond(before, '突然有点慌', new Atmosphere('coast'), true, 1300, 'steady');
      vm.respond(fresh, '今天是星期几？');
      expect(vm.current === undefined).assertTrue();
      vm.respond(vm.beginTurn('想看雪'), '想看雪');
      expect(vm.current?.type).assertEqual('snowfall');
      expect(vm.remaining).assertEqual(0);
      vm.respond(vm.beginTurn('保持原样'), '保持原样');
      expect(vm.current?.type).assertEqual('snowfall');
      vm.respond(vm.beginTurn('想看海边，保持 8 秒'), '想看海边，保持 8 秒');
      expect(vm.remaining).assertEqual(8);
      vm.respond(vm.beginTurn('我到了'), '我到了');
      expect(vm.current === undefined).assertTrue();
      expect(vm.remaining).assertEqual(0);
      vm.reset();
    });
    it('semanticStylesCanFollowConversationButNotOverrideManualChoices', 0, () => {
      const vm = new AtmosphereViewModel();
      const praise = new Atmosphere('sunset', 16, 1, 'gold_stars');
      const encourage = new Atmosphere('sunshine', 19, 0.96, 'paper_planes');
      vm.respond(vm.ticket(), '还差最后一步。', encourage, true, 1000, 'encourage');
      expect(vm.current?.accent).assertEqual('paper_planes');
      vm.respond(vm.ticket(), '做到了。', praise, true, 5000, 'praise');
      expect(vm.current?.accent).assertEqual('gold_stars');
      expect(vm.respond(vm.ticket(), '嗯', praise, true, 9000, 'praise') === undefined).assertTrue();
      vm.respond(vm.ticket(), '带我去海边');
      vm.respond(vm.ticket(), '下次再试一次', encourage, true, 14000, 'encourage');
      expect(vm.current?.type).assertEqual('coast');
      vm.reset();
    });
    it('newAccentsCanBeRetouchedAndRemovedWithoutLosingTheLandscape', 0, () => {
      const vm = new AtmosphereViewModel();
      vm.respond(vm.ticket(), '带我去海边');
      vm.respond(vm.ticket(), '加几架纸飞机');
      expect(vm.current?.accent).assertEqual('paper_planes');
      vm.respond(vm.ticket(), '纸飞机慢一点');
      expect(vm.tempo).assertEqual(0.68);
      vm.respond(vm.ticket(), '纸飞机少一点');
      expect(vm.current?.density).assertEqual(0.4);
      vm.respond(vm.ticket(), '换成金星星');
      expect(vm.current?.accent).assertEqual('gold_stars');
      vm.respond(vm.ticket(), '放烟花');
      expect(vm.current?.accent).assertEqual('fireworks');
      vm.respond(vm.ticket(), '去掉烟花');
      expect(vm.current?.accent).assertEqual('');
      expect(vm.current?.type).assertEqual('coast');
      vm.reset();
    });
    it('atmosphereCanBeProactiveWithoutAnExplicitSceneRequest', 0, () => {
      const vm = new AtmosphereViewModel();
      vm.respond(vm.ticket(), '今天其实挺开心的，但想安安静静地待着', undefined, false, 1000);
      expect(vm.current?.accent).assertEqual('fireflies');
      expect(sceneForEffect(vm.current?.type ?? '', 'rain')).assertEqual('sunset');
      vm.respond(vm.ticket(), '悬着的心终于落地了', undefined, false, 4000);
      expect(vm.current?.accent).assertEqual('rainbow');
      vm.respond(vm.ticket(), '好久没回家了，有点想外婆。', undefined, false, 8000);
      expect(vm.current?.accent).assertEqual('lanterns');
      vm.respond(vm.ticket(), '好期待明天第一次上台', undefined, false, 12000);
      expect(vm.current?.accent).assertEqual('meteors');
      vm.respond(vm.ticket(), '脑子好乱，累到不想说话', undefined, false, 16000);
      expect(vm.current?.type).assertEqual('coast');
      vm.reset();
    });
    it('compoundLightEditsKeepTheCoastAndManualPriority', 0, () => {
      const vm = new AtmosphereViewModel();
      vm.respond(vm.ticket(), '带我去海边，保持25秒');
      vm.respond(vm.ticket(), '加几只萤火虫');
      vm.respond(vm.ticket(), '再少一点');
      vm.respond(vm.ticket(), '色调暖一点');
      vm.respond(vm.ticket(), '再慢一点');
      vm.respond(vm.ticket(), '再淡一点');
      vm.respond(vm.ticket(), '终于松了一口气');
      expect(vm.current?.type).assertEqual('coast');
      expect(vm.current?.accent).assertEqual('fireflies');
      expect(vm.current?.duration).assertEqual(25);
      expect(vm.current?.density).assertEqual(0.4);
      expect(vm.current?.warmth).assertEqual(0.38);
      expect(vm.tempo).assertEqual(0.68);
      vm.respond(vm.ticket(), '去掉萤火虫');
      expect(vm.current?.accent).assertEqual('');
      expect(vm.current?.type).assertEqual('coast');
      vm.respond(vm.ticket(), '换回实况');
      expect(vm.current === undefined).assertTrue();
      vm.reset();
    });
    it('safeLayerParametersAndNoFalsePositives', 0, () => {
      const got = readChatResponse('{"reply":"嗯","uiEffect":{"type":"coast","accent":"lanterns","warmth":9,"density":-1}}');
      expect(got.uiEffect?.warmth).assertEqual(1);
      expect(got.uiEffect?.density).assertEqual(0.15);
      expect(got.uiEffect?.accent).assertEqual('lanterns');
      for (const bad of ['"accent":"script"', '"warmth":"warm"', '"density":null']) {
        expect(readChatResponse('{"reply":"好","uiEffect":{"type":"sunshine",' + bad + '}}').uiEffect === undefined).assertTrue();
      }
      for (const text of ['好想家，但不换背景', '我想念她，先听我说', '如果我好期待明天', '解释流星是什么', '我不想看萤火虫',
        '一杯茶再暖一点', '我昨天看到彩虹了', '翻译“好期待明天”', '我想吃的苹果再多一点']) {
        expect(feelingScene(text) + requestedAccent(text) + detailChange(text)).assertEqual('');
      }
    });
    it('automaticToneChangesCanFollowEachOtherButNeverReplaceUserChoices', 0, () => {
      const vm = new AtmosphereViewModel();
      vm.respond(vm.ticket(), '我终于通过四级考试了！', undefined, false, 1000);
      expect(vm.current?.type).assertEqual('celebration');
      vm.respond(vm.ticket(), '今天有点委屈，可以抱抱我吗？', undefined, false, 6000);
      expect(vm.current?.type).assertEqual('blossom');
      vm.respond(vm.ticket(), '其实还是很失落', undefined, false, 10000);
      expect(vm.current?.type).assertEqual('forest');
      vm.respond(vm.ticket(), '想看雪', undefined, false, 12000);
      vm.respond(vm.ticket(), '好委屈', undefined, false, 16000);
      expect(vm.current?.type).assertEqual('snowfall');
      vm.reset();
    });
    it('knownTypesWithConservativeDefaults', 0, () => {
      for (const type of [SUNSHINE, LIGHT_RAIN, STARRY_SKY, SNOWFALL, THUNDERSTORM, MIST, RESET]) {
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
    it('relativeStrengthUsesLastSceneAndClamps', 0, () => {
      const vm = new AtmosphereViewModel();
      vm.accept(vm.ticket(), new Atmosphere(SNOWFALL, 23));
      const softer = vm.adjust(vm.ticket(), -1);
      expect(softer?.type).assertEqual(SNOWFALL);
      expect(softer?.duration).assertEqual(23);
      expect(softer?.intensity).assertEqual(0.48);
      for (let i = 0; i < 6; i++) vm.adjust(vm.ticket(), -1);
      expect(vm.current?.intensity).assertEqual(0.08);
      for (let i = 0; i < 6; i++) vm.adjust(vm.ticket(), 1);
      expect(vm.current?.intensity).assertEqual(1);
      vm.reset();
    });
    it('relativeCommandsMustBeSpecificAndCannotReviveDismissedScenes', 0, () => {
      expect(adjustment('背景再淡一点')).assertEqual(-1);
      expect(adjustment('可以再浓一点吗？')).assertEqual(1);
      for (const t of ['这杯茶再淡一点', '不要再淡一点', '翻译“再浓一点”', '今天下雪了']) {
        expect(adjustment(t)).assertEqual(0);
      }
      const vm = new AtmosphereViewModel();
      vm.accept(vm.ticket(), new Atmosphere(THUNDERSTORM));
      const old = vm.ticket();
      vm.dismiss();
      expect(vm.adjust(old, -1) === undefined).assertTrue();
      expect(vm.adjust(vm.ticket(), -1)?.type).assertEqual('live');
      vm.setAutomatic(false);
      expect(vm.adjust(vm.ticket(), 1) === undefined).assertTrue();
    });
    it('weatherAndDaylightRemainLocal', 0, () => {
      expect(sceneForEffect(SNOWFALL, 'nightRain')).assertEqual('nightSnow');
      expect(sceneForEffect(THUNDERSTORM, 'sun')).assertEqual('storm');
      expect(sceneForEffect(MIST, 'night')).assertEqual('nightFog');
      expect(sceneForEffect('', 'nightStorm')).assertEqual('nightStorm');
      expect(sceneForEffect(RESET, 'snow')).assertEqual('snow');
    });
    it('composesTempoStrengthAndDurationWithoutChangingWeather', 0, () => {
      const vm = new AtmosphereViewModel();
      vm.respond(vm.ticket(), '带我去海边');
      expect(vm.current?.type).assertEqual('coast');
      vm.respond(vm.ticket(), '再慢一点');
      expect(vm.tempo).assertEqual(0.68);
      vm.respond(vm.ticket(), '再淡一点');
      vm.respond(vm.ticket(), '多留一会儿');
      expect(vm.current?.type).assertEqual('coast');
      expect(vm.current?.duration).assertEqual(25);
      expect(vm.current?.intensity).assertEqual(0.48);
      expect(vm.tempo).assertEqual(0.68);
      vm.respond(vm.ticket(), '来点彩带');
      expect(vm.tempo).assertEqual(1);
      expect(vm.current?.type).assertEqual('celebration');
      vm.reset();
    });
    it('activeCelebrationIsBriefAndRefusalsAreRespected', 0, () => {
      const vm = new AtmosphereViewModel();
      vm.respond(vm.ticket(), '我终于通过四级考试了！', undefined, false, 100);
      expect(vm.current?.duration).assertEqual(5);
      expect(vm.current?.type).assertEqual('celebration');
      vm.reset();
      vm.respond(vm.ticket(), '拿到奖学金了', undefined, false, 200);
      expect(vm.current === undefined).assertTrue();
      for (const t of ['拿到奖学金了，不换背景', '没通过考试', '想起毕业啦', '我不开心']) {
        vm.respond(vm.ticket(), t, undefined, false, 70000);
        expect(vm.current === undefined).assertTrue();
      }
      vm.setAutomatic(false);
      vm.respond(vm.ticket(), '换成樱花');
      expect(vm.current === undefined).assertTrue();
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
