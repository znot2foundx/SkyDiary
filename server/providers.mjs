// The relay only uses Ollama. User-configured HTTPS requests go directly
// from the device to the selected provider, never through this process.
import { echoesUser, withExamples } from './prompts.mjs';
import { scenes, sceneInstruction, sceneRequest } from './atmosphere.mjs';
export const model = process.env.SKY_MODEL?.trim() || 'qwen:4b';

export async function modelAvailable() {
  const response = await fetch('http://127.0.0.1:11434/api/tags',
    { signal: AbortSignal.timeout(3000), redirect: 'error' });
  if (!response.ok) return false;
  const tags = await response.json();
  return Array.isArray(tags.models) && tags.models.some(item => item.name === model);
}

function options(scene) {
  const short = scene === 'free_chat' || scene === 'excerpt';
  return {
    temperature: scene === 'polish' ? 0.25 : (scene === 'draft' ? 0.2 : (scene === 'letter' ? 0.15 : 0.55)),
    maxTokens: short ? 220 : (scene === 'letter' ? 440 : 1750)
  };
}

// The installed Qwen3 4B template defaults to long responses. Use the model's
// ChatML format with a constrained JSON reply, escaping reserved delimiters.
export function qwenRequest(messages, scene) {
  const draft = scene === 'draft';
  const letter = scene === 'letter';
  const guide = scene === 'free_chat' ? sceneInstruction(sceneRequest(messages)) : '';
  const instruction = draft ? '请分别把短标题写进 title，第一人称正文写进 reply。不要在正文重复标题。' :
    letter ? '只返回 JSON。reply 里用几句平常话回应来信末句里的心愿或转折，只谈信里已经发生的事。reply 不写祝福。wish 里单独写一句对眼前这件事的祝福。' :
    '只返回一个 JSON 对象，reply 字段是可以直接发给用户的中文正文。';
  const lines = messages.map(({ role, content }) => {
    if (!['user', 'assistant', 'system'].includes(role)) throw new Error('invalid_role');
    // Keep assistant examples in the same format as the constrained answer.
    if (role === 'assistant' && draft) {
      const [title, ...body] = content.split('\n');
      content = JSON.stringify({ title, reply: body.join('\n') });
    } else if (role === 'assistant' && scene === 'polish') {
      content = JSON.stringify({ reply: content });
    }
    const safe = content.replaceAll('<|', '＜|').replaceAll('|>', '|＞');
    const format = role === 'system' ? instruction + guide : '';
    return '<|im_start|>' + role + '\n' + safe + format + '<|im_end|>\n';
  });
  return {
    raw: true,
    prompt: lines.join('') + '<|im_start|>assistant\n<think>\n\n</think>\n\n',
    format: { type: 'object', properties: {
      ...(draft ? { title: { type: 'string' } } : {}),
      ...(guide ? { scene: { type: 'string', enum: [...scenes, 'reset', 'none'] } } : {}),
      reply: { type: 'string' },
      ...(letter ? { wish: { type: 'string' } } : {})
    }, required: draft ? ['title', 'reply'] : (guide ? ['scene', 'reply'] : (letter ? ['reply', 'wish'] : ['reply'])), additionalProperties: false }
  };
}

function letterText(reply, wish) {
  const closing = wish.trim().replace(/([^。！？!?…])$/u, '$1。');
  const body = reply.trim();
  // A small model can copy the closing into both fields with different punctuation.
  const compact = s => s.replace(/[\p{P}\s]/gu, '');
  if (compact(body).endsWith(compact(closing))) return body;
  return body + '\n\n' + closing;
}

export function qwenReply(data, scene) {
  try {
    const result = JSON.parse(data.response);
    const draft = scene === 'draft';
    const letter = scene === 'letter';
    if (letter && (typeof result.wish !== 'string' || !result.wish.trim())) return '';
    const decorated = scene === 'free_chat' && Object.hasOwn(result, 'scene');
    if (Object.keys(result).length !== (draft || decorated || letter ? 2 : 1) ||
        typeof result.reply !== 'string' || !result.reply.trim()) return '';
    if (draft && (typeof result.title !== 'string' || !result.title.trim() ||
        result.title.length > 60 || /[\r\n]/.test(result.title))) return '';
    const text = draft ? result.title.trim() + '\n' + result.reply.trim() :
      (letter ? letterText(result.reply, result.wish) : result.reply);
    if (/<\/?think>|<\|im_|^\s*(?:首先[，,]用户|用户(?:要求|说[：:])|我需要(?:遵守|根据))/im.test(text)) return '';
    return decorated ? { reply: text, uiEffect: { type: result.scene } } : text;
  } catch {
    return '';
  }
}

async function generate(messages, signal, scene) {
  const settings = options(scene);
  if (scene === 'free_chat' && messages[1]?.content.startsWith('【本次日记摘录】')) settings.temperature = 0.2;
  const structured = /^qwen3:4b$/i.test(model);
  const result = await fetch('http://127.0.0.1:11434/api/' + (structured ? 'generate' : 'chat'), {
    method: 'POST', signal, redirect: 'error',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      model, stream: false, keep_alive: '5m',
      ...(structured ? qwenRequest(messages, scene) : { messages }),
      options: { num_ctx: 4096, num_predict: settings.maxTokens,
        repeat_penalty: 1.08, temperature: settings.temperature }
    })
  });
  if (!result.ok) throw new Error('model_unavailable');
  const data = await result.json();
  if (data.done_reason === 'length') return '';
  return structured ? qwenReply(data, scene) : data.message?.content;
}

export async function localModel(messages, signal, scene) {
  // 闲聊仅在有明确对话意图时用短示例，写作材料不混入其它场景。
  const prepared = /^qwen:/i.test(model) || (model === 'qwen3:4b' && ['free_chat', 'draft', 'polish'].includes(scene))
    ? withExamples(messages, scene) : messages;
  const text = await generate(prepared, signal, scene);
  if (scene !== 'free_chat' || messages[1]?.content.startsWith('【本次日记摘录】') ||
      !echoesUser(messages, text?.reply ?? text)) return text;
  // 仅自由聊天近乎逐字复读时再尝试一次，沿用原超时，不重发日记。
  const followup = { role: 'user', content: '朋友说：“' + messages.at(-1).content +
    '”\n给朋友一句贴心的回应，让对方知道你在听。只写回复，尊重对方的要求。' };
  const revised = await generate([...messages.slice(0, -1), followup], signal, scene);
  return echoesUser(messages, revised?.reply ?? revised) ? '' : revised;
}

// The caller must supply a trusted, user-confirmed HTTPS base URL. Never accept
// provider settings from a chat payload. Kept separate from the local runtime.
export function compatibleModel({ baseURL, model, apiKey }, request = fetch) {
  const base = new URL(baseURL);
  if (base.protocol !== 'https:' || base.username || base.password || base.search || base.hash ||
      !model?.trim() || !apiKey?.trim() || /[\r\n]/.test(apiKey)) throw new Error('invalid_provider');
  const endpoint = base.href.replace(/\/+$/, '') + '/chat/completions';
  return async (messages, signal, scene) => {
    const { maxTokens, temperature } = options(scene);
    const result = await request(endpoint, {
      method: 'POST', signal, redirect: 'error',
      headers: { 'Content-Type': 'application/json', Authorization: 'Bearer ' + apiKey.trim() },
      body: JSON.stringify({ model, messages, stream: false, temperature, max_tokens: maxTokens })
    });
    if (!result.ok) throw new Error('provider_unavailable');
    const choice = (await result.json()).choices?.[0];
    return choice?.finish_reason === 'length' ? '' : choice?.message?.content;
  };
}
