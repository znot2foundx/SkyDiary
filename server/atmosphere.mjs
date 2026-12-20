// Only a fresh request or an explicit yes to the immediately preceding
// invitation can select a specific scene. Never replay older instructions.
export const scenes = ['sunshine', 'light_rain', 'starry_sky', 'snowfall', 'thunderstorm', 'mist',
  'blossom', 'forest', 'coast', 'celebration', 'sunset', 'fireflies', 'rainbow', 'lanterns', 'meteors'];

export function sceneRequest(messages) {
  const last = messages.at(-1)?.content ?? '';
  const prior = messages.at(-2);
  if (!/^(?:好|好的|好呀|好啊|好哇|好吧|可以|可以呀|行|行呀|嗯嗯|愿意|想看|想呀)[！!。~～]*$/.test(last) ||
      prior?.role !== 'assistant') return last;
  // Match one invitation, not a choice, quoted sentence or unrelated question.
  const offer = prior.content.trim().match(/(?:^|[。！!，,~～\n])\s*(?:要不要|想不想|想|要|我们|我陪你|一起)(?:我陪你|一起)?(?:去湖边)?(看(?:一看|看)?星星|看星空|听听雨|听雨|看细雨|看雪|看看雪|看雪花|晒晒太阳|晒太阳)(?:吗|么|[，,]?(?:好吗|好不好))?[？?][~～]?$/);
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

export function keepScene(text) {
  return /保持原样|(?:背景|画面|页面|氛围)(?:就)?(?:不变|不换|别动|照旧)|(?:不用|不必|不要|不想|不需要|别|不)(?:再)?(?:更换|改动|改变|切换|调整|换|改|调|动)(?:背景|画面|页面|氛围|特效|了|吧|[，。！？,!?]|$)/.test(text);
}

// A request to listen or stop always wins. Never turn a loss into confetti.
export function quietMessage(text) {
  return /(?:不用|不要|别|不想|不需要|不必|不再|禁止|不)(?:再|给我|帮我)?(?:换|调|变|动|改|放(?!弃)|来|庆祝|安慰|开(?!心)|撒|加|切换|更换|特效|动画)|保持原样|(?:背景|画面|特效|氛围)(?:就)?(?:不变|不换|别动|照旧)|先听|只听|只想说说|只是转述|不要特效|不想看到|不要任何特效|别打扰|只想倾诉|听我说就好|(?:不想|不要|不需要|别)(?:被|你)?(?:抱|哄|安慰|恭喜|祝贺)|(?:不再|并不|没有|没那么|不觉得|不怎么|不是很|不算)(?:失落|委屈|沮丧|难过|失望)|安静听|不要打扰|仅文字|只要文字|预报|翻译|写一|造句|如果|假如|希望能|想起|[“「『"]|危险|自杀|轻生|自残|不想活|去世|过世|离世|丧事|救命/.test(text);
}

export function feelingScene(text) {
  if (quietMessage(text)) return '';
  if (/(?:安慰|抱抱|哄哄|摸摸头)(?:一下)?我|需要.{0,5}(?:安慰|拥抱|抱抱)|想(?:要|被)?.{0,4}(?:抱抱|安慰|抱一下)|想哭|好委屈|有点委屈|撑不住|心里难受/.test(text)) return 'comfort';
  if (/失落|沮丧|心情低落|好失望|有点失望|很失望|好难过|有点难过|很难过|空落落|很挫败|有点丧|好丧|泄气|白忙|被拒绝了|落选了|没被选上|榜上无名|没发挥好/.test(text)) return 'disappointment';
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
  if (/恭喜我|替我高兴|我过啦|我过了[！!。]|我中奖了|我被录取|录取通知书.{0,6}(?:到了|到啦|收到了)|(?:拿到|拿下|获得|收到|得了|获得了).{0,9}(?:奖|录取|证书|第一名|冠军|名次|offer)|获奖|得奖|中奖|考上了|上岸了|进校队了|进校队啦|名单.{0,8}有我(?:的名字)?[！!。]|毕业啦|毕业了|转正了|入选了|被选上了|通过了(?:考试|面试|答辩)|(?:答辩|考试|面试|科三|四级|六级)(?:终于)?(?:通过|过了|过啦)|终于.{0,10}(?:通过|做完|完成|考上|成功|拿下|实现|做到了)|好消息.{0,8}成功|好开心[啊呀啦！!]|特别开心|太开心|开心死了|开心极了|高兴坏了|开心到飞起|太高兴了|好耶/i.test(text)) return 'success';
  return '';
}

const highlights = ['fireflies', 'rainbow', 'lanterns', 'meteors'];
export const supportLabels = Object.freeze({"安慰":"comfort","鼓励":"encourage","表扬":"praise","恭喜":"celebrate","失落":"disappointment","暖意":"tender","释然":"relief","思念":"miss","憧憬":"hope","休息":"rest","普通":"none","满足":"savor","平复":"steady","陪伴":"company","玩笑":"play","专注":"focus"});
export const supportKinds = Object.values(supportLabels);
export const supportGuide = '你擅长阅读中文对话，判断对方此刻最需要的回应。给最后一条消息选择最贴合的回应。事情做得好、默默付出、善意或进步选表扬；得到喜讯、获胜、录取和有了好结果选恭喜；犹豫、不敢开始、缺信心或怕失败选鼓励；受伤、委屈、独自强撑选安慰；努力落空选失落；被惦记选暖意；问题解决松口气选释然；想家选思念；对未来期待选憧憬；需要缓一缓选休息；享受美食、风景等生活里的小快乐选满足，不当成成绩；紧张焦躁需要缓和选平复；孤独想有人在选陪伴；分享好笑的事选玩笑；想集中注意力选专注。问知识、普通生活琐事、纯事实、没把握选普通。你是晴空，给对方回一条贴心的消息。请用三四句自然的口语，接住真实发生的具体事情和转折。对方分享日常小快乐时，和对方一起享受那一刻就好，不给养生、饮食、作息建议，不在结尾加叮嘱。只依据对方的文字，不要擅自想象或续写情节，不增加对方未提及的人、物、动作、感官或回忆，不做心理分析。日记已附上时要直接聊其中的细节，不反问哪一段。';

// A story or a follow-up need not contain any preselected mood words.
// Manual requests and listening-only messages stay outside the gesture classifier.
export function classifyTurn(text) {
  return !!text && !visualRequest(text) && !keepScene(text) &&
    !/先听|只听|听我说就好|只想倾诉|别打扰|只要文字|不要特效|不需要特效|翻译|造句|预报|自杀|自残|轻生|救命|去世|不想活/.test(text);
}
const automatic = ['success', 'comfort', 'disappointment', 'ambient', 'association', 'breathe', ...highlights.map(v => 'auto_' + v)];
function intent(text) {
  if (quietMessage(text) && !/不要特效|别再下雨/.test(text)) return;
  const feeling = feelingScene(text);
  if (feeling && !/换成|帮我换|背景|画面|我想看|我想去|带我去|恢复原样|换回实况/.test(text)) {
    if (highlights.includes(feeling)) return 'auto_' + feeling;
    return feeling === 'coast' ? 'breathe' : feeling;
  }
  if (keepScene(text) || /看见|看到了|昨天去|刚去过/.test(text)) return;
  if (/[“「『"]|写一|写首|造句|翻译|预报|天气怎么样|想知道|想起|想问|明天|会不会|会下|看到过/.test(text)) return;
  if (/(?:不要|别|不用|不想|不必)(?:恢复|关|换回|停)/.test(text)) return;
  if (/恢复原样|跟随天气|换回实况|换回原来|恢复默认|恢复原来|关[掉闭]?(?:背景|氛围|特效|动画)|(?:停止|停掉|取消)(?:下雨|动画|特效|氛围)|别再下雨|不要特效/.test(text)) {
    return 'reset';
  }
  if (/不要|不想|不用|不需要|别给|别换|别让|别下|别开|别放|不喜欢|别动|取消|别再|别来|别改|不改|别看|别切/.test(text)) return;
  if (/^(?:晴空[，, ]*)?(?:请|可以|能不能|可不可以|帮我)?(?:把)?(?:页面|画面|背景|颜色|氛围|特效|它)?(?:调得|调|变得|变)?(?:再|稍微|稍|更)?(?:淡|浅|柔和|轻|弱|浓|深|鲜明|明显|强)(?:一?点儿?|一些)(?:吧|呀|吗|呢)?[。！!？?]*$/.test(text)) return 'adjust';
  if (/^(?:晴空[，, ]*)?(?:请|帮我|可以)?(?:让|把)?(?:动画|画面|背景|彩带|花瓣|树叶|雨丝|雪花|海浪|它)?(?:飘得|落得|动得|调得|变得|再)?(?:再|更|多|再多)?(?:慢|快|留|保持|看|久|停留)(?:一?点儿?|一些|一会儿?|久一点)(?:吧|呀|吗|呢)?[。！!？?]*$/.test(text)) return 'adjust';
  if (/^(?:晴空[，, ]*)?(?:请|帮我|可以|能不能)?(?:让|把)?(?:背景|色调|光线|画面|颜色|天色|这里|它|萤火虫|流星|天灯|灯笼|花瓣|雪花|彩带|粒子)?(?:调得|调|变得|变|飘得)?(?:再|更|稍微)?(?:暖|暖和|冷|凉|多|少|密|稀|稀疏|密集|快|慢)(?:一?点儿?|一些)(?:吧|呀|吗|呢)?[。！!？?]*$/.test(text) ||
    /^(?:收起|去掉|关掉|移除)(?:这些|那些)?(?:萤火虫|天灯|流星|灯笼|彩虹|点缀)/.test(text)) return 'adjust';
  if (/^(?:晴空[，, ]*)?(?:请|可以|帮我|能不能)?(?:加|换成|去掉|收起|移除|放|想看|点亮|撒|让|把)?(?:几架|一些|点|这些|那些)?(?:纸飞机|烟花|小金星|金星星|爱心|泡泡|气泡)(?:再?[快慢多少]一?点)?[。！!？?]*$/.test(text)) return 'adjust';
  const light = text.match(/(?:想看|想要|看看|陪我看|给我|来|换成|加|放|点亮|撒|飘|画|背景|画面)[^，。！？,!?]{0,14}?(萤火虫|萤火|流星|天灯|孔明灯|灯笼|彩虹)/);
  if (light && !/电影|介绍|是什么/.test(text)) {
    if (light[1].includes('萤')) return 'fireflies';
    if (light[1].includes('流星')) return 'meteors';
    if (light[1].includes('彩虹')) return 'rainbow';
    return 'lanterns';
  }
  const special = text.match(/(?:看|听|想去|想要|给我|带我|陪我|帮我|一起|来|放|换|加|撒|变成|调成|切到|让这里|背景|页面|画面)[^，。！？,!?]{0,12}?(彩带|彩纸|礼花|庆祝|落樱|樱花|花瓣|花雨|森林|树林|绿叶|落叶|海边|海岸|海浪|海面|大海|看海|晚霞|夕阳|日落|黄昏)/);
  if (special) {
    const name = special[1];
    if (/彩带|彩纸|礼花|庆祝/.test(name)) return 'celebration';
    if (/樱|花/.test(name)) return 'blossom';
    if (/林|叶/.test(name)) return 'forest';
    if (name.includes('海')) return 'coast';
    return 'sunset';
  }
  if (/^(?:我们)?庆祝一下/.test(text)) return 'celebration';
  if (/想看海|去海边吧/.test(text)) return 'coast';
  if (/关掉彩带|停下特效/.test(text)) return 'reset';
  const weather = /(?:让这里|想看|帮我|换|变成|改成|调成|看看|陪我看|来点|来一|来场|给我|切到|打开|想要|让我看|能不能看|可以看|请下|下一场)[^，。！？,!?]{0,14}?(雷雨|雷暴|闪电|打雷|雪(?!糕|碧|梨|人)|薄雾|晨雾|雾气|起雾|雾天)/.exec(text);
  if (weather) {
    if (weather[1].includes('雪')) return 'snowfall';
    if (weather[1].includes('雾')) return 'mist';
    return 'thunderstorm';
  }
  if (/^下场雪(?:吧|呀|好[吗么])?[。！!？?]*$/.test(text)) return 'snowfall';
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
  if (/怎么办|建议|日记|先听|难过|崩溃|危险|自杀|[？?]|没通过|不开心|失败|没过|如果|开心不起来/.test(text)) return;
  if (/没(?:有)?(?:拿到|获奖|得奖|中奖|考上|通过)|终于.{0,6}(熬过|分手|生病|痛苦)|没能|不太开心|不高兴|难受|失去|失落|没考上|遗憾|不快乐|很烦|焦虑|失望/.test(text)) return;
  if (feeling) return feeling;
  if (/花开了|好浪漫|想放空|想吹海风|晚霞.{0,6}(美|喜欢)/.test(text)) return 'ambient';
  if (/好开心|太开心|开心极了|很幸福|心里暖|好温暖|好幸福|好消息|松了[一口]*气|终于.{0,10}(通过|结束|做完|完成|成功|考上)|如释重负|很安心|很宁静|静悄悄|好安静|睡不着|晚安|夜深了|雨声.{0,8}(安心|舒服|好听|放松)|安静地陪/.test(text)) return 'ambient';
  if (!quietMessage(text) && !/怎么写|什么是|解释|为什么|什么意思|请问/.test(text) &&
    (/居然|竟然|原来.{0,10}记得|还记得我|一直记得|给我留|特意给|眼睛一热|鼻子.{0,4}酸|真的轮到|终于|总算|忍不住|偷偷笑|心里|心头|一想到|说不上来|好久|好想|真的|心情|一下子|那一刻|分享这一段|陪我读读|等了.{0,6}(?:天|年|周|月|好久)|鼻子一酸|眼眶|有点|睡不着|说不清|我.{0,10}(?:盼|想念|在意|惦记|喜欢|纠结|舍不得|不敢相信|挨过|好累|好烦|想哭|想笑|怅然)/.test(text) ||
      /(?:我|他|她|家里|妈妈|爸爸|朋友|室友|同学|老师|奶奶|外婆).{0,13}(?:悄悄|特地|专门|偷偷|还记得|寄来|留给|送来|等我|拥抱|笑了|哭了|守着|发来|递给|终于|握住|为我|给我|替我|准备了|实现|如愿|约好|搬走了|要走了|说再见|道别|再见面)/.test(text))) return 'association';
}

export function isAdjustment(text) {
  return intent(text) === 'adjust';
}

export function isAmbient(text) {
  return automatic.includes(intent(text));
}

export function visualRequest(text) {
  const choice = intent(text);
  return !!choice && !automatic.includes(choice);
}

// Qwen chooses a scene for an open invitation. The host owns all numeric
// defaults, and a clear user choice takes precedence over a model guess.
export function sceneInstruction(text) {
  const choice = intent(text);
  if (!choice) return '';
  if (choice === 'adjust') return '';
  const guide = {
    association: '听出言外之意，结合前几句选择。沉静的喜悦和被惦记选 fireflies，释然选 rainbow，思念选 lanterns，期待选 meteors，压力选 coast，心酸选 blossom，失落选 forest，没有感情色彩选 none。只回应事情，不解释画面。',
    auto_fireflies: '选 fireflies。安静地分享喜悦或暖意，顺着那件小事说一句。不要提背景。',
    auto_lanterns: '选 lanterns。想家的时候，接住对方想念的人或事。不要提背景。',
    auto_meteors: '选 meteors。回应对方的期待，不承诺一定实现。不要提背景。',
    auto_rainbow: '选 rainbow。紧绷过后终于能松口气了，聊聊这份释然。不要提背景。',
    breathe: '选 coast。陪朋友缓一缓，别催促。不要提背景。',
    fireflies: '选 fireflies。萤火虫在湖边亮起来。',
    lanterns: '选 lanterns。暖色天灯缓缓升起。',
    meteors: '选 meteors。流星划过天空。',
    rainbow: '选 rainbow。天空架起一道彩虹。',
    ambient: '先理解最后一句和上下文。真心分享喜悦或释然可选 sunshine，夜深、想安静陪伴可选 starry_sky，明确喜欢雨声时才选 light_rain。没必要就选 none。优先回应对方的话，画面只是背景。不要提到换背景，也不要硬聊风景。',
    choose: '按对方的愿望挑一幅画。温暖选 sunshine，想放松选 forest，放空选 coast，安静夜色选 starry_sky。不合适就选 none。',
    comfort: '选 blossom。朋友想要安慰，轻轻接住那份委屈。别提醒振作，也不用描述花。',
    disappointment: '选 forest。回应期待落空的具体地方，不急着找好处，不描述森林。',
    success: '选 celebration。对方完成了一件事，具体回应这件好消息，不主动介绍特效，不说教。',
    celebration: '选 celebration。用彩带一起庆祝。',
    blossom: '选 blossom。樱花瓣轻轻落下。',
    forest: '选 forest。在微风里看林间落叶。',
    coast: '选 coast。看看海岸和浪花。',
    sunset: '选 sunset。远山映着晚霞。',
    reset: '选 reset。对方想停下来看原来的页面，只要轻松答应就好，不要再描绘风景。',
    snowfall: '选 snowfall。湖边飘起了雪，简单回应想看雪的心愿。',
    thunderstorm: '选 thunderstorm。远处有闪电，湖面有雨，画面没有声音。',
    mist: '选 mist。湖上薄雾慢慢漫开。',
    sunshine: '选 sunshine。陪对方在湖边晒一会儿太阳。',
    light_rain: '选 light_rain。陪对方看湖面上细小的雨点。',
    starry_sky: '选 starry_sky。陪对方看湖边的星星。'
  };
  if (automatic.includes(choice)) {
    return '把画面选择写入 scene。' + guide[choice] +
      '画面联想只放在 scene 中。reply 要像给好朋友发一条消息，用两句自然的中文，接住对方提到的具体内容和心情，约25到50字。' +
      '一句“真好”太敷衍。不要讲场景、不猜故事、不添加物品、食物、地点或动作。没有发生的事不写成已经发生。';
  }
  return '把画面选择写入 scene。' + guide[choice] +
    'reply 用一句平实的口语，尽量在20字内，不用比喻，不写对方的动作。不要念出参数或解释操作，不承诺有声音或改变了现实天气。';
}

export function chatEffect(text, suggested) {
  const choice = intent(text);
  if (!choice || choice === 'adjust') return;
  if (choice === 'comfort' || choice === 'disappointment') {
    return { type: choice === 'comfort' ? 'blossom' : 'forest', duration: 16, intensity: 0.89 };
  }
  if (choice === 'success') return { type: 'celebration', duration: 5, intensity: 1 };
  if (choice.startsWith('auto_')) return { type: choice.slice(5), duration: 20, intensity: 0.96 };
  if (choice === 'breathe') return { type: 'coast', duration: 16, intensity: 0.89 };
  const candidate = normalizeEffect(suggested);
  if (choice === 'association') {
    if (!candidate || ![...highlights, 'forest', 'blossom', 'sunset', 'coast', 'starry_sky', 'sunshine'].includes(candidate.type)) return;
    return { type: candidate.type, duration: 18, intensity: 0.92 };
  }
  if (suggested !== undefined && !candidate && suggested?.type !== 'none') return;
  if (choice === 'ambient' || choice === 'choose') {
    if (['thunderstorm', 'celebration'].includes(candidate?.type) || (candidate?.type === 'snowfall' && !text.includes('雪'))) return;
  }
  if (choice === 'ambient') {
    if (!candidate || candidate.type === 'reset' || (candidate.type === 'light_rain' && !text.includes('雨'))) return;
    return { type: candidate.type, duration: 15, intensity: 0.82 };
  }
  if (choice === 'choose' && (!candidate || candidate.type === 'reset')) return;
  const effect = choice === 'choose' || candidate?.type === choice ? candidate : { type: choice };
  if (/淡一?点|柔和|浅一些|淡一些|小一点/.test(text)) effect.intensity = 0.35;
  if (/浓一些|浓一点|明显一点|更亮|强一点/.test(text)) effect.intensity = 0.95;
  const seconds = text.match(/(\d{1,4})\s*秒/);
  if (seconds) effect.duration = Number(seconds[1]);
  return normalizeEffect(effect);
}
