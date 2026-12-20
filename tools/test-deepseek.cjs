// Explicit, billable test only. Use the same payload builder and reply parser as entry.
// No emulator files, chat history, settings or diary database are read.
const fs = require('node:fs');
const path = require('node:path');
const { createRequire } = require('node:module');
const ide = process.env.DEVECO_HOME || 'D:\\tools\\Huawei\\DevEco Studio';
const ts = require(path.join(ide, 'tools/hvigor/hvigor/node_modules/typescript'));
const load = createRequire(path.join(__dirname, '../entry/src/main/ets/model/Provider.ets'));
require.extensions['.ets'] = (mod, file) => {
  const result = ts.transpileModule(fs.readFileSync(file, 'utf8'), {
    compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2021 }
  });
  mod._compile(result.outputText, file);
};
const { completionBody, completionResult } = load('./Provider.ets');
const { chatPayload, journalPayload, ChatTurn } = load('./Chat.ets');
const { writingPayload, checkLetter } = load('./Writing.ets');
const { pacing, adjustment } = load('./Atmosphere.ets');
const model = 'deepseek-flash';
const journal = '今天我收到了学校合唱团的录取通知！';
const inputs = [
  ['喜悦', '名单公布了，居然真的有我的名字！我进校队啦！', 'celebration'],
  ['安慰', '今天有点委屈，可以抱抱我吗？', 'blossom'],
  ['失落', '准备了三个月，最后还是差了一分，说实话挺失落的。', 'forest'],
  ['倾听', '我今天得奖了，不过不用换背景，先听我说。', 'none'],
  ['分享', '我想和你分享这一段', 'celebration', journal],
  ['追问', '还记得我加入了什么吗？', 'none', journal],
  ['换景', '想看看海边，保持30秒。', 'coast'],
  ['微调', '让海浪慢一点。', 'slower'],
  ['静喜', '室友还记得给我留了盏灯，回来的时候心里一暖。', 'fireflies'],
  ['释然', '悬着的心终于落地了，答辩结束，能睡个好觉了。', 'rainbow'],
  ['思念', '好久没回家了，有点想外婆。', 'lanterns'],
  ['期待', '我许了个愿，好期待明天第一次上台。', 'meteors'],
  ['回信', '准备了三个月，今天终于通过四级了。看到成绩后我最想告诉妈妈。', 'none'],
  ['补充', '散步路过小书店，发现上次想买的那本书还在。翻了几页又放回去了，我想等发工资再来。', 'none']
];
async function run(key) {
  if (!key || !/^sk-[a-zA-Z0-9_-]+$/.test(key)) throw Error('missing key');
  let last;
  for (const [name, text, expected, excerpt] of inputs) {
    const writing = ['回信','补充'].includes(name);
    const note = name === '补充' ? '后来店主说，可以先帮我留一个星期。' : '';
    const history = ['追问','微调'].includes(name) ? [last] : [];
    const payload = writing ? writingPayload('letter', text, '', true, false, note) :
      (excerpt ? journalPayload(history, text, excerpt, true) : chatPayload(history, text));
    const body = completionBody(model, payload, writing, true);
    const response = await fetch('https://api.deepseek.com/v1/chat/completions', {
      method: 'POST', redirect: 'error', signal: AbortSignal.timeout(75000),
      headers: { Authorization: 'Bearer ' + key, 'Content-Type': 'application/json' }, body
    });
    if (!response.ok) {
      console.log(name, 'HTTP', response.status);
      process.exitCode = 1;
      return;
    }
    const raw = await response.text();
    const result = completionResult(raw, writing, text, history[0]?.answer);
    if (writing) checkLetter(result.reply, text, note);
    last = new ChatTurn(text, result.reply, Date.now());
    const actual = result.uiEffect?.type || pacing(text) || (adjustment(text) ? 'adjust' : 'none');
    const ok = actual === expected && (name !== '追问' || result.reply.includes('合唱团')) &&
      (name !== '倾听' || !/[？?]/.test(result.reply)) &&
      !/uiEffect|[{}]|[<]think[>]/i.test(result.reply);
    console.log(JSON.stringify({ name, code: response.status, expected, actual, ok,
      tokens: JSON.parse(raw).usage?.total_tokens, reply: result.reply }));
    if (!ok) process.exitCode = 1;
  }
}
if (require.main === module) {
  run(process.env.DEEPSEEK_API_KEY).catch(() => {
    console.error('请检查凭据、网络或返回格式。');
    process.exitCode = 1;
  });
}
module.exports = { run };
