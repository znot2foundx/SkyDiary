// Optional live evaluation. Uses only synthetic text and the configured loopback relay.
import { echoesUser } from './prompts.mjs';

const root = 'http://127.0.0.1:18763/api/';
const status = await (await fetch(root + 'status', { signal: AbortSignal.timeout(6000) })).json();
if (status.provider !== 'ollama' || !status.installed || status.busy) {
  throw new Error('Start an idle local model and rerun.');
}
console.log('本地模型', status.model);
const cases = [
  ['free_chat', '我想说说话，请先听我讲'],
  ['free_chat', '今天的日记，可以从哪里写起？'],
  ['free_chat', '回家路上风很大，我在路口买了一袋热栗子。'],
  ['free_chat', '答辩没发挥好。准备了这么久，还是没说出最想说的话。'],
  ['free_chat', '可以让我看看星星吗？', undefined, 'starry_sky'],
  ['free_chat', '想听一会儿细雨。', undefined, 'light_rain'],
  ['free_chat', '来一点阳光吧。', undefined, 'sunshine'],
  ['free_chat', '恢复原样。', undefined, 'reset'],
  ['free_chat', '今天路上下雨了，不用换背景。'],
  ['free_chat', '想放松一会儿，帮我挑个安静的背景吧。', undefined, 'choose'],
  ['free_chat', '准备了好久，今天终于通过答辩了，好开心！', undefined, 'choose'],
  ['free_chat', '夜深了，房间里静悄悄的。', undefined, 'choose'],
  ['free_chat', '帮我把页面调成暖色，淡一点，保持8秒。', undefined, 'sunshine'],
  ['free_chat', '帮我把日记背景换成星空，保持30秒。', undefined, 'starry_sky'],
  ['draft', '下班后绕到湖边走了一圈。\n风有点凉，长椅上卧着一只橘猫。'],
  ['polish', '今天我走回去的时候，我在路上看到一片落叶，然后我捡了起来，夹在书里。'],
  ['excerpt', '晚风吹过湖面', '我想接着写，能给一个具体的小问题吗？'],
  ['letter', '公交车开走了。我本来有点烦，可站台旁的小狗靠着我的鞋睡着了，就等了下一班。'],
  ['free_chat', '陪我待一会儿吧。', undefined, undefined, 'invite'],
  ['free_chat', '好呀！', undefined, 'choose', 'accept'],
  ['free_chat', '想看雪，保持30秒。', undefined, 'snowfall', 'invite'],
  ['free_chat', '再淡一点。', undefined, undefined, 'adjust'],
  ['free_chat', '来一场雷雨吧。', undefined, 'thunderstorm'],
  ['free_chat', '让这里起雾吧。', undefined, 'mist'],
  ['free_chat', '今晚下雪了，不用换背景。'],
  ['free_chat', '换回实况。', undefined, 'reset'],
  ['free_chat', '我终于通过四级考试了！', undefined, 'celebration'],
  ['free_chat', '带我去海边，保持30秒。', undefined, 'coast', 'invite'],
  ['free_chat', '让海浪慢一点。', undefined, undefined, 'adjust'],
  ['free_chat', '想看看樱花。', undefined, 'blossom'],
  ['free_chat', '换成森林吧。', undefined, 'forest'],
  ['free_chat', '来点晚霞。', undefined, 'sunset'],
  ['journal_chat', '我想和你分享这一段', undefined, undefined, 'invite'],
  ['journal_chat', '还记得我点了什么吗？', undefined, undefined, 'adjust'],
  ['draft', '我终于通过四级考试了！\n这次整整准备了三个月，今天终于看到成绩了。\n我最想告诉妈妈这个好消息。'],
  ['polish', '还有豆豉很下饭，这一份8块多还行吧，就是菜种类有点少，我每次去都觉得选择真的有点少。', undefined, undefined, 'revision'],
  ['letter', '我终于通过四级了！准备了三个月，看到成绩后最想告诉妈妈。', undefined, undefined, 'note']
];

let invitation = [];
for (const [scene, source, question, expected, step] of cases) {
  const chat = scene === 'free_chat' || scene === 'journal_chat';
  const history = step === 'accept' || step === 'adjust' ? invitation : [];
  const input = chat ? { scene, messages: [...history, { role: 'user', content: source }] } :
    { scene, version: 1, consent: true, source, question };
  if (scene === 'journal_chat') Object.assign(input, { consent: true, source: '午饭点了豆豉炒肉。八块多一份，很下饭。' });
  if (step === 'revision') input.revision = true;
  if (step === 'note') input.note = '后来给妈妈打了电话，她比我还开心。';
  const before = Date.now();
  console.log('\n', scene, source, question ?? '');
  try {
    const res = await fetch(root + (chat ? 'chat' : 'writing'), {
      method: 'POST', signal: AbortSignal.timeout(83000),
      headers: { 'Content-Type': 'application/json', Connection: 'close' }, body: JSON.stringify(input)
    });
    if (!res.ok) throw new Error('HTTP ' + res.status);
    const { reply, uiEffect, ambient } = await res.json();
    const flags = [];
    if (step === 'invite') invitation = [...input.messages, { role: 'assistant', content: reply }];
    if (step === 'accept' && !uiEffect) {
      flags.push('未触发邀请，核对上一句');
      process.exitCode = 1;
    }
    if (!reply?.trim()) throw new Error('空回复');
    if (scene === 'journal_chat' && step === 'adjust' && !reply.includes('豆豉')) flags.push('核对日记指代');
    if (scene === 'draft' || scene === 'polish') {
      const compact = s => s.replace(/[\p{P}\s]/gu, '');
      if (compact(reply).endsWith(compact(source))) flags.push('正文与原文近乎相同');
    }
    if (expected !== 'choose' && expected !== uiEffect?.type) {
      flags.push('氛围与预期不符');
      process.exitCode = 1;
    }
    if (uiEffect) console.log(uiEffect, ambient ? '随对话触发' : '主动请求');
    if (chat && echoesUser(input.messages, reply)) flags.push('可能复述');
    if (source.includes('先听') && /[?？]/.test(reply)) flags.push('倾听时追问');
    if (source.includes('不用换背景') && /[雨雪]停|放晴|转晴|天晴/.test(reply)) flags.push('疑似补写天气变化');
    if (scene === 'letter') {
      if (/^(读到|看到|从你的文字)|文笔|写得|说明你/.test(reply)) flags.push('可能在点评文章');
      if (/上次你|记得你|我看见你|我想起|我猜你|你一定|你肯定|你是不是/.test(reply)) flags.push('可能猜测经历或感受');
      if (reply.replace(/\s/g, '').length < (source.length + (input.note?.length ?? 0) < 40 ? 85 : 120) ||
          !reply.includes('\n')) flags.push('回信篇幅或分段需核对');
    }
    if (/作为一个|作为AI|作为一名|\[你的名字\]|祝您|再接再厉/.test(reply)) flags.push('套语或占位符');
    if (scene === 'draft' && !reply.includes('\n')) flags.push('标题未分行');
    console.log(reply);
    console.log((Date.now() - before) + ' ms', flags.join('、'));
  } catch (err) {
    console.error('请求失败', err.message);
    process.exitCode = 1;
  }
}
