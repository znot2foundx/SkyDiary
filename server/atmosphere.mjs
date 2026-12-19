// Only a fresh request or an explicit yes to the immediately preceding
// invitation can select a specific scene. Never replay older instructions.
export const scenes = ['sunshine', 'light_rain', 'starry_sky'];

export function sceneRequest(messages) {
  const last = messages.at(-1)?.content ?? '';
  const prior = messages.at(-2);
  if (!/^(?:好|好的|好呀|好啊|好哇|好吧|可以|可以呀|行|行呀|嗯嗯|愿意|想看|想呀)[！!。~～]*$/.test(last) ||
      prior?.role !== 'assistant') return last;
  // Match one invitation, not a choice, quoted sentence or unrelated question.
  const offer = prior.content.match(/(?:^|[。！!，,])\s*(?:要不要|想不想|想|要|我们|我陪你|一起)(?:我陪你|一起)?(?:去湖边)?(看(?:一看|看)?星星|看星空|听听雨|听雨|看细雨|晒晒太阳|晒太阳)(?:吗|么|[，,]?(?:好吗|好不好))?[？?]$/);
  if (!offer || /还是|或者|[“「『"]|明天|下次/.test(prior.content)) return last;
  return '请陪我' + offer[1];
}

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
  if (/[“「『"]|写一|写首|造句|翻译|预报|天气怎么样|想知道|想起|想问|明天|会不会|会下|看到过/.test(text)) return;
  if (/(?:不要|别|不用|不想|不必)(?:恢复|关|换回|停)/.test(text)) return;
  if (/恢复原样|换回原来|恢复默认|恢复原来|关[掉闭]?(?:背景|氛围|特效|动画)|(?:停止|停掉|取消)(?:下雨|动画|特效|氛围)|别再下雨|不要特效/.test(text)) {
    return 'reset';
  }
  if (/不要|不想|不用|不需要|别给|别换|别让|别下|别开|别放|不喜欢|别动|取消|别再|别来|别改|不改|别看|别切/.test(text)) return;
  if (/(?:来|下)一?(?:场|点|会儿)雨(?:吧|吗|呢|$|[，。！？])|(?:换成|切到)雨天/.test(text)) return 'light_rain';
  const direct = /(?:想|希望|让我|陪我|请|能不能|可不可以|可以|来点|来一|给我|换|调成|变成|改成|打开|切到|放点|看看|听听)[^，。！？,!?]{0,14}?(星星|星空|星夜|星光|雨声|雨滴|小雨|细雨|下雨|听雨|暖阳|阳光|太阳)/u.exec(text);
  if (direct) {
    if (direct[1].includes('星')) return 'starry_sky';
    if (direct[1].includes('雨')) return 'light_rain';
    return 'sunshine';
  }
  if (/(?:背景|页面|纸张|画面|界面|这里).{0,8}(?:暖一些|暖一点|暖色|明亮)|暖色调/.test(text)) return 'sunshine';
  if (/(?:背景|页面|纸张|画面|界面|这里).{0,8}(?:暗一点|深蓝|夜色|深色)/.test(text)) return 'starry_sky';
  if (/想.{0,6}(?:安静|静一静|放松|歇一会|暖和|暖一点)|换个?(?:背景|氛围)|给我.{0,5}(?:氛围|背景)|让这里|让画面/.test(text)) return 'choose';
  // A gentle suggestion needs both a conversational cue and a model choice.
  if (/怎么办|建议|日记|先听|难过|崩溃|危险|自杀|[？?]/.test(text)) return;
  if (/好开心|太开心|开心极了|很幸福|心里暖|好温暖|好幸福|好消息|松了[一口]*气|终于.{0,10}(通过|结束|做完|完成|成功|考上)|如释重负|很安心|很宁静|静悄悄|好安静|睡不着|晚安|夜深了|雨声.{0,8}(安心|舒服|好听|放松)|安静地陪/.test(text)) return 'ambient';
}

export function isAmbient(text) {
  return intent(text) === 'ambient';
}

export function visualRequest(text) {
  const choice = intent(text);
  return !!choice && choice !== 'ambient';
}

// Qwen chooses a scene for an open invitation. The host owns all numeric
// defaults, and a clear user choice takes precedence over a model guess.
export function sceneInstruction(text) {
  const choice = intent(text);
  if (!choice) return '';
  const guide = {
    ambient: '先理解最后一句和上下文。真心分享喜悦或释然可选 sunshine，夜深、想安静陪伴可选 starry_sky，明确喜欢雨声时才选 light_rain。没必要就选 none。优先回应对方的话，画面只是背景。不要提到换背景，也不要硬聊风景。',
    choose: '按对方的愿望挑一幅画。温暖选 sunshine，细雨选 light_rain，静谧夜色选 starry_sky。不合适就选 none。',
    reset: '选 reset。对方想停下来看原来的页面，只要轻松答应就好，不要再描绘风景。',
    sunshine: '选 sunshine。陪对方在湖边晒一会儿太阳。',
    light_rain: '选 light_rain。陪对方看湖面上细小的雨点。',
    starry_sky: '选 starry_sky。陪对方看湖边的星星。'
  };
  return '把画面选择写入 scene。' + guide[choice] +
    'reply 用一句平实的口语，尽量在20字内，不用比喻，不写对方的动作。不要念出参数或解释操作，不承诺有声音或改变了现实天气。';
}

export function chatEffect(text, suggested) {
  const choice = intent(text);
  if (!choice) return;
  const candidate = normalizeEffect(suggested);
  if (suggested !== undefined && !candidate && suggested?.type !== 'none') return;
  if (choice === 'ambient') {
    if (!candidate || candidate.type === 'reset' || (candidate.type === 'light_rain' && !text.includes('雨'))) return;
    return { type: candidate.type, duration: 12, intensity: 0.48 };
  }
  if (choice === 'choose' && (!candidate || candidate.type === 'reset')) return;
  const effect = choice === 'choose' || candidate?.type === choice ? candidate : { type: choice };
  if (/淡一?点|柔和|浅一些|淡一些|小一点/.test(text)) effect.intensity = 0.35;
  if (/浓一些|浓一点|明显一点|更亮|强一点/.test(text)) effect.intensity = 0.95;
  const seconds = text.match(/(\d{1,4})\s*秒/);
  if (seconds) effect.duration = Number(seconds[1]);
  return normalizeEffect(effect);
}
