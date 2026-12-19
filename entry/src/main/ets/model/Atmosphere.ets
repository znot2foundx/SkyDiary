export const SUNSHINE: string = 'sunshine';
export const LIGHT_RAIN: string = 'light_rain';
export const STARRY_SKY: string = 'starry_sky';
export const SNOWFALL: string = 'snowfall';
export const THUNDERSTORM: string = 'thunderstorm';
export const MIST: string = 'mist';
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
  if (![SUNSHINE, LIGHT_RAIN, STARRY_SKY, SNOWFALL, THUNDERSTORM, MIST, RESET].includes(input.type)) return undefined;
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
    default: return live;
  }
}

export function adjustment(text: string): number {
  const phrase = text.trim().replace(/^(?:晴空[，, ]*)?(?:请|可以|能不能|可不可以|帮我)?(?:把)?(?:页面|画面|背景|颜色|氛围|特效|它)?(?:调得|调|变得|变)?/, '')
    .replace(/(?:吧|呀|吗|呢)?[。！!？?]*$/, '');
  if (/^(?:再|稍微|稍|更)?(?:淡|浅|柔和|轻|弱)(?:一?点儿?|一些)$/.test(phrase)) return -1;
  if (/^(?:再|稍微|稍|更)?(?:浓|深|鲜明|明显|强)(?:一?点儿?|一些)$/.test(phrase)) return 1;
  return 0;
}

export function explicitScene(text: string): string {
  if (/雪糕|雪碧|雪梨|堆雪人|天气怎么样|想知道|想问/.test(text)) return '';
  if (/不要|别|不想|不用|不必|不需要|不喜欢|会不会|明天|预报|翻译|复述|造句|写一|写首|想起|[“「『"]/.test(text)) return '';
  if (/恢复原样|恢复默认|换回原来|恢复原来|关闭特效|关掉氛围|跟随天气|换回实况/.test(text)) return RESET;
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
