export const SUNSHINE: string = 'sunshine';
export const LIGHT_RAIN: string = 'light_rain';
export const STARRY_SKY: string = 'starry_sky';
export const SNOWFALL: string = 'snowfall';
export const THUNDERSTORM: string = 'thunderstorm';
export const MIST: string = 'mist';
export const BLOSSOM: string = 'blossom';
export const FOREST: string = 'forest';
export const COAST: string = 'coast';
export const CELEBRATION: string = 'celebration';
export const SUNSET: string = 'sunset';
export const FIREFLIES: string = 'fireflies';
export const RAINBOW: string = 'rainbow';
export const LANTERNS: string = 'lanterns';
export const METEORS: string = 'meteors';
export const ACCENTS: string[] = [FIREFLIES, RAINBOW, LANTERNS, METEORS];
export const PLANES: string = 'paper_planes';
export const STARS: string = 'gold_stars';
export const BURSTS: string = 'fireworks';
export const HEARTS: string = 'hearts';
export const BUBBLES: string = 'bubbles';
export const NOTES: string = 'music_notes';
const LIGHTS: string[] = ACCENTS.concat([PLANES, STARS, BURSTS, HEARTS, BUBBLES, NOTES]);
export const RESET: string = 'reset';
export const PREVIEW_SECONDS: number = 15;

export interface EffectSuggestion {
  type: string;
  duration?: number;
  intensity?: number;
  accent?: string;
  warmth?: number;
  density?: number;
  secondary?: string;
  tempo?: number;
}

export class Atmosphere implements EffectSuggestion {
  type: string;
  duration: number;
  intensity: number;
  accent: string;
  warmth: number;
  density: number;
  secondary: string;
  tempo: number;

  constructor(type: string, duration: number = PREVIEW_SECONDS, intensity: number = 0.7,
    accent: string = '', warmth: number = 0, density: number = 0.65, secondary: string = '', tempo: number = 1) {
    this.type = type;
    this.duration = duration;
    this.intensity = intensity;
    this.accent = accent || (ACCENTS.includes(type) ? type : '');
    this.warmth = warmth;
    this.density = density;
    this.secondary = secondary === this.accent ? '' : secondary;
    this.tempo = tempo;
  }
}

// One budget for the entire message viewport, independent of history length.
// Keep large effects like fireworks and rainbows in the sky.
export function foregroundMotifs(effect?: Atmosphere): string[] {
  if (!effect || effect.intensity < 0.32 || effect.density < 0.22) return [];
  const motifs = [effect.accent, effect.secondary].filter((kind: string) =>
    [STARS, HEARTS, NOTES, BUBBLES, FIREFLIES, PLANES].includes(kind));
  if ([BLOSSOM, FOREST, CELEBRATION, SNOWFALL].includes(effect.type)) {
    motifs.push(effect.type);
  }
  if (!motifs.length) return [];
  if (effect.density < 0.4 || effect.intensity < 0.55) return [motifs[0]];
  if (motifs.length === 1 && effect.density >= 0.6 && motifs[0] !== PLANES) motifs.push(motifs[0]);
  return motifs.slice(0, 2);
}

// The relay is not a trust boundary. Never pass a raw model object to ArkUI.
export function validateEffect(input?: EffectSuggestion): Atmosphere | undefined {
  if (!input || typeof input !== 'object' || Array.isArray(input) ||
    Object.keys(input).some((key: string) => !['type', 'duration', 'intensity', 'accent', 'warmth', 'density', 'secondary', 'tempo'].includes(key))) return undefined;
  if (![SUNSHINE, LIGHT_RAIN, STARRY_SKY, SNOWFALL, THUNDERSTORM, MIST, BLOSSOM, FOREST, COAST,
    CELEBRATION, SUNSET, FIREFLIES, RAINBOW, LANTERNS, METEORS, RESET].includes(input.type)) return undefined;
  if (input.accent !== undefined && input.accent !== '' && !LIGHTS.includes(input.accent)) return undefined;
  if (input.secondary !== undefined && input.secondary !== '' && !LIGHTS.includes(input.secondary)) return undefined;
  const tempo = input.tempo === undefined ? 1 : input.tempo;
  if (!Number.isFinite(tempo)) return undefined;
  const warmth = input.warmth === undefined ? 0 : input.warmth;
  const density = input.density === undefined ? 0.65 : input.density;
  if (!Number.isFinite(warmth) || !Number.isFinite(density)) return undefined;
  const seconds = input.duration === undefined ? PREVIEW_SECONDS : input.duration;
  const intensity = input.intensity === undefined ? 0.7 : input.intensity;
  if (!Number.isFinite(seconds) || !Number.isFinite(intensity)) return undefined;
  return new Atmosphere(input.type, Math.min(30, Math.max(5, Math.round(seconds))),
    Math.min(1, Math.max(0, intensity)), input.accent, Math.min(1, Math.max(-1, warmth)),
    Math.min(1, Math.max(0.15, density)), input.secondary, Math.min(1.45, Math.max(0.55, tempo)));
}

// Local screen context never goes to the model, including the city and the current weather.
export function sceneForEffect(type: string, live: string): string {
  const night = live.startsWith('night');
  switch (type) {
    case FIREFLIES: return 'sunset';
    case RAINBOW: return 'sun';
    case METEORS:
    case LANTERNS: return 'night';
    case STARRY_SKY: return 'night';
    case SUNSHINE: return 'sun';
    case LIGHT_RAIN: return night ? 'nightRain' : 'rain';
    case SNOWFALL: return night ? 'nightSnow' : 'snow';
    case THUNDERSTORM: return night ? 'nightStorm' : 'storm';
    case MIST: return night ? 'nightFog' : 'fog';
    case BLOSSOM: return 'blossom';
    case FOREST: return 'forest';
    case COAST: return 'coast';
    case CELEBRATION: return 'celebration';
    case SUNSET: return 'sunset';
    default: return live;
  }
}

export function pacing(text: string): string {
  const phrase = text.trim().replace(/^(?:晴空[，, ]*)?(?:请|帮我|可以)?(?:让|把)?(?:动画|画面|背景|纸飞机|金星星|小金星|烟花|爱心|音符|泡泡|气泡|萤火虫|流星|天灯|灯笼|彩带|花瓣|树叶|雨丝|雪花|海浪|它)?(?:飘得|落得|动得|调得|变得|再)?/, '')
    .replace(/(?:吧|呀|吗|呢)?[。！!？?]*$/, '');
  if (/^(?:再|更)?慢(?:一?点儿?|一些)$/.test(phrase)) return 'slower';
  if (/^(?:再|更)?快(?:一?点儿?|一些)$/.test(phrase)) return 'faster';
  if (/^(?:再|多|再多)?(?:留|保持|看|久|停留)(?:一会儿?|一?点|一些|久一点)$/.test(phrase)) return 'longer';
  return '';
}

export function adjustment(text: string): number {
  const phrase = text.trim().replace(/^(?:晴空[，, ]*)?(?:请|可以|能不能|可不可以|帮我)?(?:把)?(?:页面|画面|背景|颜色|氛围|特效|它)?(?:调得|调|变得|变)?/, '')
    .replace(/(?:吧|呀|吗|呢)?[。！!？?]*$/, '');
  if (/^(?:再|稍微|稍|更)?(?:淡|浅|柔和|轻|弱)(?:一?点儿?|一些)$/.test(phrase)) return -1;
  if (/^(?:再|稍微|稍|更)?(?:浓|深|鲜明|明显|强)(?:一?点儿?|一些)$/.test(phrase)) return 1;
  return 0;
}

export function requestedAccent(text: string): string {
  if (quietMessage(text) || /不要|不用|不想|不喜欢|看见|看到|别|明天|想知道|怎么|写|画法|是什么|介绍|电影|昨晚/.test(text)) return '';
  const match = text.match(/(?:想看|想要|看看|看一|陪我看|给我|来|换成|加|放|点亮|撒|飘|画|背景|画面)[^，。！？,!?]{0,14}?(纸飞机|金星星|小金星|烟花|爱心|音符|泡泡|气泡|萤火虫|萤火|流星|天灯|孔明灯|灯笼|彩虹)/);
  if (!match) return '';
  if (match[1] === '音符') return NOTES;
  if (match[1] === '爱心') return HEARTS;
  if (match[1].includes('泡')) return BUBBLES;
  if (match[1] === '纸飞机') return PLANES;
  if (match[1] === '烟花') return BURSTS;
  if (match[1].includes('金星')) return STARS;
  if (match[1].includes('萤')) return FIREFLIES;
  if (match[1].includes('流星')) return METEORS;
  if (match[1].includes('彩虹')) return RAINBOW;
  return LANTERNS;
}

export function detailChange(text: string): string {
  if (quietMessage(text)) return '';
  const accent = requestedAccent(text);
  if ([PLANES, STARS, BURSTS, HEARTS, BUBBLES, NOTES].includes(accent) && !/森林|海边|海岸|星空|樱花|晚霞|雪景|树林|夕阳|暖阳|薄雾/.test(text)) return 'accent';
  const phrase = text.trim().replace(/^(?:晴空[，, ]*)?(?:请|帮我|可以|能不能)?(?:让|把)?(?:背景|色调|光线|画面|颜色|天色|这里|它)?(?:调得|调|变得|变)?/, '')
    .replace(/(?:吧|呀|吗|呢)?[。！!？?]*$/, '');
  if (/^(?:再|更|稍微)?(?:暖|暖和)(?:一?点儿?|一些)$/.test(phrase)) return 'warmer';
  if (/^(?:再|更|稍微)?(?:冷|凉|冷淡)(?:一?点儿?|一些)$/.test(phrase)) return 'cooler';
  if (/^(?:纸飞机|金星星|小金星|烟花|爱心|音符|泡泡|气泡|萤火虫|萤火|流星|天灯|孔明灯|灯笼|粒子|星光|彩带|花瓣|雪花|树叶)?(?:再|更|稍微)?(?:多|密|密集)(?:一?点儿?|一些)$/.test(phrase)) return 'more';
  if (/^(?:纸飞机|金星星|小金星|烟花|爱心|音符|泡泡|气泡|萤火虫|萤火|流星|天灯|孔明灯|灯笼|粒子|星光|彩带|花瓣|雪花|树叶)?(?:再|更|稍微)?(?:少|稀|稀疏)(?:一?点儿?|一些)$/.test(phrase)) return 'less';
  if (/^(?:去掉|收起|关掉|移除)(?:这些|那些)?(?:纸飞机|金星星|小金星|烟花|爱心|音符|泡泡|气泡|萤火虫|萤火|流星|天灯|孔明灯|灯笼|彩虹|点缀)$/.test(phrase)) return 'remove';
  return '';
}

// The device owns the current values, so a standalone edit needs no inference.
// A sentence that also shares a story must still reach the conversation.
export function editReply(text: string): string {
  if (quietMessage(text)) return '';
  const strength = adjustment(text);
  if (strength) return strength < 0 ? '好，颜色再浅一点。' : '好，让颜色再浓一点。';
  const speed = pacing(text);
  if (speed === 'slower') return /泡泡|气泡/.test(text) ? '嗯，让泡泡慢慢往上飘。' : '嗯，慢一点。';
  if (speed === 'faster') return '好，稍微快一点。';
  if (speed === 'longer') return '好，就留在这里。';
  switch (detailChange(text)) {
    case 'warmer': return '添一点暖色。';
    case 'cooler': return '好，把色调调凉一点。';
    case 'more': return '好，再添一些。';
    case 'less': return '嗯，留得稀一点。';
    case 'remove': {
      const target = text.match(/纸飞机|金星星|小金星|烟花|爱心|音符|泡泡|气泡|萤火虫|萤火|流星|天灯|孔明灯|灯笼|彩虹/);
      return target ? '好，' + target[0] + '收起来了。' : '好，点缀收起来了。';
    }
    case 'accent': {
      const target = text.match(/^(?:晴空[，, ]*)?(?:请|帮我|给我)?(?:再)?(?:加|添|放|换成|点亮|撒)(?:上|几|点|一些|几颗|几个|几架|一串|一点)?(纸飞机|金星星|小金星|烟花|爱心|音符|泡泡|气泡)[吧呀。！!]*$/);
      return target ? '好，让' + target[1] + '也来陪你。' : '';
    }
    default: return '';
  }
}

// Preserve the visual choices when tuning the same scene across multiple turns.
export function retouch(source: Atmosphere, action: string, accent: string = '', text: string = ''): Atmosphere {
  const warmth = source.warmth + (action === 'warmer' ? 0.38 : (action === 'cooler' ? -0.38 : 0));
  const density = source.density + (action === 'more' ? 0.25 : (action === 'less' ? -0.25 : 0));
  const next = new Atmosphere(source.type, source.duration, source.intensity,
    accent || source.accent, Math.max(-1, Math.min(1, warmth)), Math.max(0.15, Math.min(1, density)),
    source.secondary, source.tempo);
  if (!source.accent && !accent) next.accent = '';
  if (action === 'remove') {
    const target = requestedAccent('想看' + text);
    if (!target || target === source.accent) next.accent = target ? source.secondary : '';
    if (!target || target === source.accent || target === source.secondary) next.secondary = '';
  } else if (accent && accent !== source.accent) {
    next.secondary = /加|添|再放|再来|点亮/.test(text) ? source.accent : '';
  }
  return next;
}

export function moodEffect(type: string, proposed?: Atmosphere): Atmosphere {
  if (type === CELEBRATION) return new Atmosphere(type, 5, 1, BURSTS);
  if (ACCENTS.includes(type)) {
    const tone = type === METEORS ? -0.28 : (type === RAINBOW ? 0.12 : 0.32);
    return new Atmosphere(type, 20, 0.96, type, tone, 0.7);
  }
  if (proposed && proposed.type === type) {
    return new Atmosphere(type, 16, 0.89, proposed.accent, proposed.warmth, proposed.density);
  }
  return new Atmosphere(type, 16, 0.89);
}

export function explicitScene(text: string): string {
  if (quietMessage(text)) return '';
  if (/不换|不改|不变|保持原样|不调|不动|不切换|不用改|看见|看到了|看到过|昨天去|刚去过/.test(text)) return '';
  if (/雪糕|雪碧|雪梨|堆雪人|天气怎么样|想知道|想问/.test(text)) return '';
  if (/不要|别|不想|不用|不必|不需要|不喜欢|会不会|明天|预报|翻译|复述|造句|写一|写首|想起|[“「『"]/.test(text)) return '';
  if (/恢复原样|恢复默认|换回原来|恢复原来|关闭特效|关掉氛围|跟随天气|换回实况|关掉彩带|停下特效/.test(text)) return RESET;
  const star = requestedAccent(text);
  if (star && ACCENTS.includes(star) && !/森林|海边|海岸|星空|樱花|晚霞|雪景|树林|夕阳|暖阳|薄雾/.test(text)) return star;
  const special = text.match(/(?:看|听|想去|想要|给我|带我|陪我|帮我|一起|来|放|换|加|撒|变成|调成|切到|让这里|背景|页面|画面)[^，。！？,!?]{0,12}?(彩带|彩纸|礼花|庆祝|落樱|樱花|花瓣|花雨|森林|树林|绿叶|落叶|海边|海岸|海浪|海面|大海|看海|晚霞|夕阳|日落|黄昏|暖色|深蓝)/);
  if (special) {
    const name = special[1];
    if (/彩带|彩纸|礼花|庆祝/.test(name)) return CELEBRATION;
    if (/樱|花/.test(name)) return BLOSSOM;
    if (/林|叶/.test(name)) return FOREST;
    if (name.includes('海')) return COAST;
    if (name === '暖色') return SUNSHINE;
    if (name === '深蓝') return STARRY_SKY;
    return SUNSET;
  }
  if (/^(?:我们)?庆祝一下|想看海|去海边吧/.test(text)) return text.includes('海') ? COAST : CELEBRATION;
  const match = text.match(/(?:想看|希望|让我看|陪我看|来点|来一|来场|下场|给我|换|调成|变成|改成|打开|切到|放点|看看|听听|想听|想要|让这里)[^，。！？,!?]{0,14}?(雪花|飘雪|下雪|场雪|雪天|小雪|大雪|看雪|雪景|雪|雷雨|雷暴|闪电|打雷|薄雾|晨雾|雾气|起雾|雾天|星星|星空|星夜|星光|雨声|雨滴|小雨|细雨|下雨|听雨|暖阳|阳光|太阳)/);
  if (!match) return '';
  const word = match[1];
  if (word.includes('雪')) return SNOWFALL;
  if (word.includes('雷') || word === '闪电') return THUNDERSTORM;
  if (word.includes('雾')) return MIST;
  if (word.includes('星')) return STARRY_SKY;
  if (word.includes('雨')) return LIGHT_RAIN;
  return SUNSHINE;
}

// A request to listen or stop always wins. Never turn a loss into confetti.
export function quietMessage(text: string): boolean {
  return /(?:不用|不要|别|不想|不需要|不必|不再|禁止|不)(?:再|给我|帮我)?(?:换|调|变|动|改|放(?!弃)|来|庆祝|安慰|开(?!心)|撒|加|切换|更换|特效|动画)|保持原样|(?:背景|画面|特效|氛围)(?:就)?(?:不变|不换|别动|照旧)|先听|只听|只想说说|只是转述|不要特效|不想看到|不要任何特效|别打扰|只想倾诉|听我说就好|(?:不想|不要|不需要|别)(?:被|你)?(?:抱|哄|安慰|恭喜|祝贺)|(?:不再|并不|没有|没那么|不觉得|不怎么|不是很|不算)(?:失落|委屈|沮丧|难过|失望)|安静听|不要打扰|仅文字|只要文字|预报|翻译|写一|造句|如果|假如|希望能|想起|[“「『"]|危险|自杀|轻生|自残|不想活|去世|过世|离世|丧事|救命/.test(text);
}

export function feelingScene(text: string): string {
  if (quietMessage(text)) return '';
  if (/(?:安慰|抱抱|哄哄|摸摸头)(?:一下)?我|需要.{0,5}(?:安慰|拥抱|抱抱)|想(?:要|被)?.{0,4}(?:抱抱|安慰|抱一下)|想哭|好委屈|有点委屈|撑不住|心里难受/.test(text)) return BLOSSOM;
  if (/失落|沮丧|心情低落|好失望|有点失望|很失望|好难过|有点难过|很难过|空落落|很挫败|有点丧|好丧|泄气|白忙|被拒绝了|落选了|没被选上|榜上无名|没发挥好/.test(text)) return FOREST;
  if (/怎么写|什么意思|哪一|如何|查一下|解释|安静听|只想说说|别打扰|不想要特效|别加特效/.test(text)) return '';
  const happy = /开心|高兴|幸福|欢喜|快乐|好消息|得奖|录取|过了|通过|如愿|上岸|实现了|做到了|毕业|笑起来|嘴角/.test(text);
  const unsure = /没(?:有|能)?(?:过|通过|拿到|考上|成功|被录取)|失败|不开心|开心不起来|不高兴|不快乐|不是很开心|没觉得|没什么|并不|并没有|不太|不怎么|一点也不|一点都不|不想家|不期待|不是我|分手|失去|遗憾|落榜|没能|还没|要是|希望能|假如|希望我|万一|[？?]/.test(text);
  if (!unsure && ((happy && /安安静静|安静|想静静|不想热闹|不想太热闹|不想闹|想一个人|静静地|藏在心里|静静待|低调/.test(text)) ||
    /有人(?:记得|惦记)|被人惦记|被惦记|给我留了.{0,5}(?:灯|饭|座位)|心里一暖|有点小幸福/.test(text))) return 'fireflies';
  if (!unsure && /终于.{0,10}(?:松了|放下|熬过|挺过|结束|放心|可以喘)|松了一口气|如释重负|悬着的心.{0,5}(?:落地|放下)|总算.{0,7}(?:过去了|结束|放心|解决)|雨过天晴|虚惊一场|不用再担心/.test(text)) return 'rainbow';
  if (!unsure && /有点想家|好想家|特别想家|想家了|好想(?:爸|妈|外婆|奶奶|爷爷|外公|他们)|想念|忽然想家|突然想家|想回家了|舍不得大家|有点舍不得|好久没见|好久没回家|有点想(?:爸|妈|外婆|奶奶|爷爷|外公|他们)|好想回家/.test(text)) return 'lanterns';
  if (!unsure && /许了.{0,5}愿|许个愿|新年愿望|期待.{0,7}(?:明天|出发|开始|见面|未来)|终于要出发|想许愿|好期待|对未来.{0,4}期待/.test(text)) return 'meteors';
  if (/脑子.{0,5}(?:停不下|乱成|很乱|好乱)|忙得喘不过气|快要累趴|累到不想|心里堵|快被压垮|想暂时放空|好想放空/.test(text)) return 'coast';
  if (/没(?:有|能)?(?:拿到|获奖|得奖|中奖|考上|通过|过|成功|被录取|入选|被选上)|不是我|只是听说|被骗|分手|过不了|没录取|落榜|没能|不太开心|不高兴|难受|失去|失恋|分手|遗憾|不快乐|很烦|焦虑|失望|难过|失败|崩溃|不开心|开心不起来|并不|可惜|白高兴|压力很大|难熬|病了|痛苦|没考上|差点|要是|等我|万一|明天|还没|希望|[？?]/.test(text)) return '';
  if (/恭喜我|替我高兴|我过啦|我过了[！!。]|我中奖了|我被录取|录取通知书.{0,6}(?:到了|到啦|收到了)|(?:拿到|拿下|获得|收到|得了|获得了).{0,9}(?:奖|录取|证书|第一名|冠军|名次|offer)|获奖|得奖|中奖|考上了|上岸了|进校队了|进校队啦|名单.{0,8}有我(?:的名字)?[！!。]|毕业啦|毕业了|转正了|入选了|被选上了|通过了(?:考试|面试|答辩)|(?:答辩|考试|面试|科三|四级|六级)(?:终于)?(?:通过|过了|过啦)|终于.{0,10}(?:通过|做完|完成|考上|成功|拿下|实现|做到了)|好消息.{0,8}成功|好开心[啊呀啦！!]|特别开心|太开心|开心死了|开心极了|高兴坏了|开心到飞起|太高兴了|好耶/i.test(text)) return CELEBRATION;
  return '';
}

// A quiet request overrides an enthusiastic guess even if a prior turn celebrated.
export function implicitCue(text: string): boolean {
  return !quietMessage(text) && !/解释|怎么写|什么是|什么意思|为什么|请问|[？?]/.test(text) &&
    (/居然|竟然|原来.{0,10}记得|还记得我|一直记得|给我留|特意给|眼睛一热|鼻子.{0,4}酸|真的轮到|终于|总算|忍不住|偷偷笑|心里|心头|一想到|说不上来|好久|好想|真的|心情|一下子|那一刻|分享这一段|陪我读读|等了.{0,6}(?:天|年|周|月|好久)|鼻子一酸|眼眶|有点|睡不着|说不清|我.{0,10}(?:盼|想念|在意|惦记|喜欢|纠结|舍不得|不敢相信|挨过|好累|好烦|想哭|想笑|怅然)/.test(text) ||
      /(?:我|他|她|家里|妈妈|爸爸|朋友|室友|同学|老师|奶奶|外婆).{0,13}(?:悄悄|特地|专门|偷偷|还记得|寄来|留给|送来|等我|拥抱|笑了|哭了|守着|发来|递给|终于|握住|为我|给我|替我|准备了|实现|如愿|约好|搬走了|要走了|说再见|道别|再见面)/.test(text));
}

export function ambientScene(text: string): string {
  const feeling = feelingScene(text);
  if (feeling) return feeling;
  if (quietMessage(text) || /不想|不开心|没通过|没过|失望|难过|不快乐|不高兴|失败|别|[？?]/.test(text)) return '';
  if (/花开了|樱花.{0,5}(美|开|喜欢)|好浪漫/.test(text)) return BLOSSOM;
  if (/想.{0,7}(静一静|安静|歇一会|放松)|想喘口气|喜欢森林/.test(text)) return FOREST;
  if (/想放空|想吹吹海风|想吹海风/.test(text)) return COAST;
  if (/晚霞.{0,6}(美|喜欢)|夕阳.{0,6}(美|好看)/.test(text)) return SUNSET;
  if (/好开心|好幸福|好温暖|真开心|很开心|松了口气/.test(text)) return SUNSHINE;
  if (/夜深了|静悄悄|晚安|睡不着/.test(text)) return STARRY_SKY;
  return '';
}
