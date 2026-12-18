// Only the latest chat message can invite a change. Conversation history and
// quoted writing material are never interpreted as commands.
export const scenes = ['sunshine', 'light_rain', 'starry_sky'];

export function normalizeEffect(value) {
  if (!value || typeof value !== 'object' || Array.isArray(value) ||
      Object.keys(value).some(k => !['type', 'duration', 'intensity'].includes(k))) return;
  const { type, duration = 15, intensity = 0.7 } = value;
  if (!Number.isFinite(duration) || !Number.isFinite(intensity)) return;
  if (type === 'reset') return { type };
  if (!scenes.includes(type)) return;
  return { type, duration: Math.max(5, Math.min(30, Math.round(duration))),
    intensity: Math.max(0, Math.min(1, intensity)) };
}

function intent(text) {
  if (/不要恢复|别恢复|不用恢复|不想恢复/.test(text)) return;
  if (/恢复原样|换回原来|恢复默认|关掉?(?:背景|氛围|特效|动画)|停(?:止|掉)(?:下雨|动画|特效)|别再下雨/.test(text)) {
    return 'reset';
  }
  if (/不要|不想|不用|不需要|别给|别换|别让|别下|别开|别放|不喜欢|别动|取消|别再|别来|别改|不改|别看|别切/.test(text)) return;
  if (/[“「『]|写一|写首|造句|翻译|预报|天气怎么样|想知道|想起|想问|明天|会不会|会下|看到过/.test(text)) return;
  const direct = /(?:想|希望|让我|陪我|请|能不能|可不可以|可以|来点|来一|给我|换|调成|打开|切到|放点|下点|下场|看看|听听).{0,14}?(星星|星空|星夜|星光|雨声|雨滴|小雨|细雨|下雨|听雨|暖阳|阳光|太阳)/u.exec(text);
  if (direct) {
    if (direct[1].includes('星')) return 'starry_sky';
    if (direct[1].includes('雨')) return 'light_rain';
    return 'sunshine';
  }
  if (/想.{0,6}(?:安静|静一静|放松|歇一会|暖和|暖一点)|换个?(?:背景|氛围)|给我.{0,5}(?:氛围|背景)|让这里|让画面/.test(text)) return 'choose';
}

// Qwen chooses a scene for an open invitation. The host owns all numeric
// defaults, and a clear user choice takes precedence over a model guess.
export function sceneInstruction(text) {
  const choice = intent(text);
  if (!choice) return '';
  const guide = choice === 'choose'
    ? '按对方此刻的愿望挑选一个短暂画面。温暖选 sunshine，细雨选 light_rain，静谧夜色选 starry_sky。不合适就选 none。'
    : '对方想要的画面是 ' + choice + '。reset 表示恢复原样。';
  return '把画面选择写入 scene。' + guide +
    '画面是湖边的小木屋，暖阳、细雨或星光。reply 用一句简短的口语陪对方一起看。不要念出字段、参数或解释操作，不承诺有声音或改变了现实天气。';
}

export function chatEffect(text, suggested) {
  const choice = intent(text);
  if (!choice) return;
  const candidate = normalizeEffect(suggested);
  if (choice === 'choose') return candidate?.type !== 'reset' ? candidate : undefined;
  const effect = candidate?.type === choice ? candidate : { type: choice };
  const seconds = text.match(/(\d{1,4})\s*秒/);
  if (seconds) effect.duration = Number(seconds[1]);
  return normalizeEffect(effect);
}
