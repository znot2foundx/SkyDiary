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

// Match the latest user message, never words in the excerpt or assistant answer.
export function ambientScene(text: string): string {
  if (/没(?:有)?(?:拿到|获奖|得奖|中奖|考上|通过)|终于.{0,6}(熬过|分手|生病|痛苦)|没能|不太开心|不高兴|难受|失去|失落|没考上|遗憾|不快乐|很烦|焦虑|失望/.test(text)) return '';
  if (/不想|不要|不用|不必|不需要|别|保持原样|不换|不变|不改|先听|只听|预报|翻译|写一|造句|明天|如果|希望能|想起|[“「『"？?]|难过|失败|没过|没通过|危险|自杀|崩溃|开心不起来|并不|不开心|压力很大/.test(text)) return '';
  if (/拿到.{0,7}(奖学金|录取|证书|奖状|offer)|获奖|得奖|中奖|考上了|上岸了|毕业啦|终于.{0,12}(过了|通过|做完|完成|考上|成功|结束|拿下)|答辩过了|好消息.{0,8}成功/i.test(text)) return CELEBRATION;
  if (/花开了|樱花.{0,5}(美|开|喜欢)|好浪漫/.test(text)) return BLOSSOM;
  if (/想.{0,7}(静一静|安静|歇一会|放松)|想喘口气|喜欢森林/.test(text)) return FOREST;
  if (/想放空|想吹吹海风|想吹海风/.test(text)) return COAST;
  if (/晚霞.{0,6}(美|喜欢)|夕阳.{0,6}(美|好看)/.test(text)) return SUNSET;
  if (/好开心|好幸福|好温暖|真开心|很开心|松了口气/.test(text)) return SUNSHINE;
  if (/夜深了|静悄悄|晚安|睡不着/.test(text)) return STARRY_SKY;
  return '';
}
