// Compare only real assistant turns in the window, never examples or the diary.
const clean = s => s.normalize('NFKC').toLowerCase().replace(/[\p{P}\p{S}\s]/gu, '');
const questions = s => (s.match(/[^。！？!?；~～\n]+[？?]/gu) ?? [])
  .map(q => clean(q.split(/[，,]/u).at(-1))).filter(q => q.length >= 5);

function similar(a, b) {
  if (a === b) return true;
  const n = Math.min(a.length, b.length);
  if (n < 12 || n / Math.max(a.length, b.length) < 0.68) return false;
  const grams = s => new Set(Array.from({ length: s.length - 2 }, (_, i) => s.slice(i, i + 3)));
  const x = grams(a);
  const y = grams(b);
  let common = 0;
  for (const gram of x) if (y.has(gram)) common++;
  return 2 * common / (x.size + y.size) >= 0.76;
}

const quoting = messages => /再说一遍|再发一遍|重复一遍|原话|复述|逐字|翻译/.test(messages.at(-1)?.content);
const recentReplies = messages => messages.filter(m => m.role === 'assistant').slice(-4);

// A useful answer can have a habitual, verbatim sign-off. Drop just that
// ending without losing the new observation or making another model call.
export function trimRepeatedEnding(messages, result) {
  const text = result?.reply ?? result;
  if (typeof text !== 'string' || result?.uiEffect || quoting(messages)) return result;
  const lines = text.trim().split(/(?<=[。！？!?])\s*/u);
  if (lines.length < 2 || /[？?]$/.test(text.trim())) return result;
  const ending = clean(lines.at(-1));
  if (ending.length < 10 || !recentReplies(messages).some(m => clean(m.content).endsWith(ending))) return result;
  const fresh = lines.slice(0, -1).join('').trim();
  if (clean(fresh).length < 8) return result;
  return typeof result === 'string' ? fresh : { ...result, reply: fresh };
}

export function repeatsAnswer(messages, text) {
  if (typeof text !== 'string' || quoting(messages)) return false;
  const reply = clean(text);
  if (reply.length < 5) return false;
  const asked = questions(text);
  return recentReplies(messages).some(m => {
    const old = clean(m.content);
    return similar(reply, old) || (old.length >= 15 && reply.includes(old)) ||
      questions(m.content).some(q => asked.some(next => similar(next, q)));
  });
}

export const nextTurnGuide = '这是接着上一轮在聊。只回应最后一条消息中新增的细节。如果对方回答了你上次的问题，接住答案，绝不再问一遍。' +
  '上一条回复只是聊天记录，不模仿它的语气和句子。不要复用开头或追问。你是只通过文字聊天的笔友，没有现实生活经历。' +
  '围绕对方刚补充的地点、动作或原委聊两三句，不讲自己的故事，不转向路人或建议。生活小事可以会心一笑，不要一律夸奖。';

// Only local free chat can retry, once within the original abort deadline.
// Leave the old answer out of the retry so the model cannot just copy it.
export function freshTurn(messages) {
  const last = messages.at(-1);
  return [{ role: 'system', content: messages[0].content + nextTurnGuide },
    { role: 'user', content: last.content }];
}
