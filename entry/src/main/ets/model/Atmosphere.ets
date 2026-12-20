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
export const RESET: string = 'reset';
export const PREVIEW_SECONDS: number = 15;

export interface EffectSuggestion {
  type: string;
  duration?: number;
  intensity?: number;
}

export class Atmosphere implements EffectSuggestion {
  type: string;
  duration: number;
  intensity: number;

  constructor(type: string, duration: number = PREVIEW_SECONDS, intensity: number = 0.7) {
    this.type = type;
    this.duration = duration;
    this.intensity = intensity;
  }
}

// The relay is not a trust boundary. Never pass a raw model object to ArkUI.
export function validateEffect(input?: EffectSuggestion): Atmosphere | undefined {
  if (!input || typeof input !== 'object' || Array.isArray(input) ||
    Object.keys(input).some((key: string) => !['type', 'duration', 'intensity'].includes(key))) return undefined;
  if (![SUNSHINE, LIGHT_RAIN, STARRY_SKY, SNOWFALL, THUNDERSTORM, MIST, BLOSSOM, FOREST, COAST,
    CELEBRATION, SUNSET, RESET].includes(input.type)) return undefined;
  const seconds = input.duration === undefined ? PREVIEW_SECONDS : input.duration;
  const intensity = input.intensity === undefined ? 0.7 : input.intensity;
  if (!Number.isFinite(seconds) || !Number.isFinite(intensity)) return undefined;
  return new Atmosphere(input.type, Math.min(30, Math.max(5, Math.round(seconds))),
    Math.min(1, Math.max(0, intensity)));
}

// Local screen context never goes to the model, including the city and the current weather.
export function sceneForEffect(type: string, live: string): string {
  const night = live.startsWith('night');
  switch (type) {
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
  const phrase = text.trim().replace(/^(?:晴空[，, ]*)?(?:请|帮我|可以)?(?:让|把)?(?:动画|画面|背景|彩带|花瓣|树叶|雨丝|雪花|海浪|它)?(?:飘得|落得|动得|调得|变得|再)?/, '')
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

export function explicitScene(text: string): string {
  if (/不换|不改|不变|保持原样|不调|不动|不切换|不用改|看见|看到了|看到过|昨天去|刚去过/.test(text)) return '';
  if (/雪糕|雪碧|雪梨|堆雪人|天气怎么样|想知道|想问/.test(text)) return '';
  if (/不要|别|不想|不用|不必|不需要|不喜欢|会不会|明天|预报|翻译|复述|造句|写一|写首|想起|[“「『"]/.test(text)) return '';
  if (/恢复原样|恢复默认|换回原来|恢复原来|关闭特效|关掉氛围|跟随天气|换回实况|关掉彩带|停下特效/.test(text)) return RESET;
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
  return /(?:不用|不要|别|不想|不需要|不必|不再|禁止|不)(?:再|给我|帮我)?(?:换|调|变|动|改|放|来|庆祝|安慰|开|撒|加|切换|更换|特效|动画)|保持原样|(?:背景|画面|特效|氛围)(?:就)?(?:不变|不换|别动|照旧)|先听|只听|听我说就好|(?:不想|不要|不需要|别)(?:被|你)?(?:抱|哄|安慰|恭喜|祝贺)|(?:不再|并不|没有|没那么|不觉得|不怎么|不是很|不算)(?:失落|委屈|沮丧|难过|失望)|安静听|不要打扰|仅文字|只要文字|预报|翻译|写一|造句|如果|假如|希望能|想起|[“「『"]|危险|自杀|轻生|自残|不想活|去世|过世|离世|丧事|救命/.test(text);
}

export function feelingScene(text: string): string {
  if (quietMessage(text)) return '';
  if (/(?:安慰|抱抱|哄哄|摸摸头)(?:一下)?我|需要.{0,5}(?:安慰|拥抱|抱抱)|想(?:要|被)?.{0,4}(?:抱抱|安慰|抱一下)|想哭|好委屈|有点委屈|撑不住|心里难受/.test(text)) return BLOSSOM;
  if (/失落|沮丧|心情低落|好失望|有点失望|很失望|好难过|有点难过|很难过|空落落|很挫败|有点丧|好丧|泄气|白忙|被拒绝了|落选了|没被选上|榜上无名|没发挥好/.test(text)) return FOREST;
  if (/没(?:有|能)?(?:拿到|获奖|得奖|中奖|考上|通过|过|成功|被录取|入选|被选上)|不是我|只是听说|被骗|分手|过不了|没录取|落榜|没能|不太开心|不高兴|难受|失去|失恋|分手|遗憾|不快乐|很烦|焦虑|失望|难过|失败|崩溃|不开心|开心不起来|并不|可惜|白高兴|压力很大|难熬|病了|痛苦|没考上|差点|要是|等我|万一|明天|还没|希望|[？?]/.test(text)) return '';
  if (/恭喜我|替我高兴|我过啦|我过了[！!。]|我中奖了|我被录取|录取通知书.{0,6}(?:到了|到啦|收到了)|(?:拿到|拿下|获得|收到|得了|获得了).{0,9}(?:奖|录取|证书|第一名|冠军|名次|offer)|获奖|得奖|中奖|考上了|上岸了|毕业啦|毕业了|转正了|入选了|被选上了|通过了(?:考试|面试|答辩)|(?:答辩|考试|面试|科三|四级|六级)(?:终于)?(?:通过|过了|过啦)|终于.{0,10}(?:通过|做完|完成|考上|成功|拿下|实现|做到了)|好消息.{0,8}成功|好开心[啊呀啦！!]|特别开心|太开心|开心死了|开心极了|高兴坏了|开心到飞起|太高兴了|好耶/i.test(text)) return CELEBRATION;
  return '';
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
