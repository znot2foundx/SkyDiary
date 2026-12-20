import { Atmosphere, BLOSSOM, CELEBRATION, COAST, FOREST, FIREFLIES, LANTERNS, RAINBOW, METEORS,
  SUNSHINE, SUNSET, STARRY_SKY, PLANES, STARS, BURSTS, HEARTS, BUBBLES, MIST, moodEffect, feelingScene } from './Atmosphere';

// The model describes the kind of response, never arbitrary executable UI.
// This value lives only for the incoming turn. It is not part of ChatTurn.
const SUPPORT_TYPES: string[] = ['comfort', 'encourage', 'praise', 'celebrate', 'disappointment', 'tender',
  'relief', 'miss', 'hope', 'rest', 'none', 'savor', 'steady', 'company', 'play', 'focus'];

const SUPPORT_LABELS: string[] = ['安慰', '鼓励', '表扬', '恭喜', '失落', '暖意', '释然', '思念', '憧憬', '休息', '普通',
  '满足', '平复', '陪伴', '玩笑', '专注'];

export function supportType(value?: string): string | undefined {
  if (typeof value !== 'string') return undefined;
  const key = value.trim().toLowerCase();
  const index = SUPPORT_LABELS.indexOf(key);
  if (index >= 0) return SUPPORT_TYPES[index];
  if (key === 'encouragement') return 'encourage';
  if (key === 'congratulations' || key === 'celebration') return 'celebrate';
  if (key === 'recognition' || key === 'affirmation') return 'praise';
  if (key === 'consolation') return 'comfort';
  return SUPPORT_TYPES.includes(key) ? key : undefined;
}

export function stayStill(text: string): boolean {
  return /先听|只听|只想说说|只想倾诉|光听|别打扰|安静听|听我说就好|保持原样|仅文字|只要文字|别问|不要任何特效|不想被安慰|别再安慰|不需要你安慰|(?:不想|不必|不用|不要|不需要|别|禁止|不)(?:再|给我|帮我)?(?:换|改|调|变|动|放(?!弃)|开特效|来特效|撒|切换|更换|加特效|安慰|鼓励|夸|恭喜|庆祝|祝贺|特效|动画)|(?:画面|背景|氛围|页面|特效)(?:就)?(?:不变|不换|照旧|别动)|自杀|自残|轻生|不想活|去世|过世|离世|危险|救命|丧事/.test(text);
}

export function factual(text: string): boolean {
  if (/等于多少|是多少|几乘几|算一下|怎么算|什么时间|多长时间|大概多久|需要多久|天气怎么样|几月几号|星期几|现在几点/.test(text)) return true;
  return /翻译|预报|造句|复述|什么意思|怎么写|讲解|查一下|给.*灵感|[写编]一(?:首|段|篇|个)|^假(?:如|设)|^如果|只是转述|请解释|^(?:你)?还记得.{0,24}(?:吗|什么|多少|谁|哪)|(?:几点|多少钱|叫什么|是什么|是哪个|是哪里|什么地方找到的|在哪(?:里)?|哪天|是谁)[吗呢呀啊？?。]*$/.test(text);
}

// Some compatible providers only produce text. Read the response's intent as a
// fallback, without requiring the person to copy a phrase in a trigger list.
export function replySupport(reply: string): string | undefined {
  if (/不(?:用|必|要|该|想|值得).{0,4}(恭喜|庆祝|安慰|鼓励|夸)/.test(reply)) return undefined;
  if (/^(?:你|这件事你)?做得(?:真|很|太)?(?:好|棒|漂亮)/.test(reply)) return 'praise';
  if (/恭喜|祝贺|(?:替你|为你)(?:感到|真)?高兴|值得(?:好好)?庆祝|真是个好消息/.test(reply)) return 'celebrate';
  if (/抱抱你|给你一个拥抱|替你委屈|真让人心疼|辛苦你了|替你说了累|不用(?:再|一直)?硬撑|不用强撑|可以不用撑|你并不孤单|不必一个人扛|别急着振作|不必勉强自己/.test(reply)) return 'comfort';
  if (/做得(?:真|很|太|可真)?(?:好|棒|漂亮)|真了不起|很了不起|真厉害|值得(?:肯定|赞扬|赞赏|称赞)|为你骄傲|佩服你|你真的很棒|值得(?:好好)?(?:说一声|夸|被看见)|做了该做的|这份.{1,6}很难得|做得不容易/.test(reply)) return 'praise';
  if (/给你加油|我给你打气|替你打气|你可以慢慢来|我相信你|我为你加油|走一小步|可以先试试|先迈出|迈出第一步|别急着否定自己|别怕[，！]|大胆(?:去|试|迈|写|尝试)|勇敢地(?:去|迈|试)|相信自己/.test(reply)) return 'encourage';
  return undefined;
}

// Some small models label every pleasant experience praise. Distinguish
// savouring a small pleasure from recognition for something accomplished.
export function conversationalNeed(text: string, selected?: string): string | undefined {
  if (stayStill(text) || factual(text)) return undefined;
  if (!/不想|不再|不需要|不用|别|翻译|假如|如果/.test(text)) {
    if (/想平静下来|想先缓一缓|需要平复|想先稳住|紧张得手心|心慌得/.test(text)) return 'steady';
    if (/需要专注|想专心|想集中注意力/.test(text)) return 'focus';
  }
  if (!selected || ['praise', 'celebrate', 'tender', 'steady', 'none'].includes(selected)) {
    if (!/没吃到|不好吃|没胃口|一点也不|不满足|不开心|难过|失败|紧张|心慌|害怕|好慌|平静|焦虑|担心|获奖|比赛|冠军|第一名|成功了|终于做成/.test(text) &&
      /(?:吃|喝|尝|闻|味道|好香|美味|好喝|好吃).{0,42}(?:满足|幸福|太美好|真美好|太香|好好吃|好吃|绝了|值了|治愈)|太好吃|真好吃|好吃到|好吃得|人间美味/.test(text)) return 'savor';
  }
  if (selected && selected !== 'none') return selected;
  if (/心跳.{0,5}好快|心慌|紧张到|紧张得|喘不过气|想缓一缓|脑袋嗡嗡/.test(text)) return 'steady';
  if (/空荡荡的|好孤单|好孤独|孤零零|没人说话|想找个人说说话|有点寂寞/.test(text)) return 'company';
  if (/笑到肚子疼|笑得停不下来|笑出了声|太好笑了|笑死我了/.test(text)) return 'play';
  if (/静下心来(?:学|写|读)/.test(text)) return 'focus';
  return undefined;
}

// Positive decisions don't require a matching word in the user's message.
// Suppress risky/conflicting choices, especially a celebration after a setback.
export function supportEffect(kind: string, text: string, suggested?: Atmosphere, passage: string = ''): Atmosphere | undefined {
  if (stayStill(text) || factual(text) || (passage && stayStill(passage))) return undefined;
  const context = passage || text;
  const cue = feelingScene(context);
  const quietJoy = cue === FIREFLIES || /不想热闹|低调|安安静静|想静静|静静待/.test(context);
  const failed = /没(?:有|能)?(?:过|通过|拿到|入选|选上|考上|成功|被录取|收到)|失败|落榜|落选|差一点|差点|还没成功|不是我|只是听说|并没有赢|没赢|没成|只差一分|没有我|白高兴|不开心|难过|难受|落空|遗憾|失望|沮丧|不值得庆祝|没考上/.test(context);
  if (kind === 'celebrate' && (failed || cue === BLOSSOM || cue === FOREST)) {
    return cue === FOREST || cue === BLOSSOM ? moodEffect(cue) : undefined;
  }
  if (kind === 'celebrate' && /还没出|还在等|还在盼|但愿|要是|万一|希望能|假如|如果/.test(context)) return undefined;
  if ((kind === 'celebrate' || kind === 'praise') && quietJoy) return moodEffect(FIREFLIES);
  // Keep a compatible composition chosen by the model. Only gentle scenes
  // can accompany an automatic gesture. Thunder and reset need a direct request.
  switch (kind) {
    case 'comfort': return new Atmosphere(BLOSSOM, 20, 0.91, FIREFLIES, 0.21, 0.42);
    case 'encourage': return new Atmosphere(suggested?.type === COAST ? COAST : SUNSHINE, 19, 0.97, PLANES, 0.36, 0.63);
    case 'praise': return new Atmosphere(suggested?.type === STARRY_SKY ? STARRY_SKY : SUNSET, 16, 1, STARS, 0.19, 0.75);
    case 'celebrate': return new Atmosphere(CELEBRATION, 8, 1, BURSTS, 0.08, 0.84);
    case 'disappointment': return new Atmosphere(FOREST, 20, 0.9, FIREFLIES, -0.08, 0.36);
    case 'tender': return moodEffect(FIREFLIES);
    case 'relief': return moodEffect(RAINBOW);
    case 'miss': return moodEffect(LANTERNS);
    case 'hope': return moodEffect(METEORS);
    case 'rest': return new Atmosphere(COAST, 20, 0.86, '', -0.21, 0.38);
    case 'savor': return new Atmosphere(SUNSET, 20, 0.96, HEARTS, 0.35, 0.56);
    case 'steady': return new Atmosphere(COAST, 20, 0.81, BUBBLES, -0.28, 0.34);
    case 'company': return new Atmosphere(STARRY_SKY, 20, 0.93, FIREFLIES, 0.22, 0.48);
    case 'play': return new Atmosphere(SUNSHINE, 20, 0.98, BUBBLES, 0.18, 0.95);
    case 'focus': return new Atmosphere(MIST, 20, 0.77, '', -0.1, 0.18);
    default: return undefined;
  }
}
