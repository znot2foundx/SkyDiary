// Only the local adapter is wired to the application. The HTTPS adapter is for
// a future explicitly authorized provider. No credentials are read at startup.
import { echoesUser, withExamples } from './prompts.mjs';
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
    temperature: scene === 'polish' ? 0.25 : (scene === 'draft' ? 0.38 : 0.55),
    maxTokens: short ? 220 : (scene === 'letter' ? 440 : 1750)
  };
}

async function generate(messages, signal, scene) {
  const settings = options(scene);
  const result = await fetch('http://127.0.0.1:11434/api/chat', {
    method: 'POST', signal, redirect: 'error',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      model, messages, stream: false, keep_alive: '5m',
      ...(/^qwen3/i.test(model) ? { think: false } : {}),
      options: { num_ctx: scene === 'free_chat' ? 4096 : 6144, num_predict: settings.maxTokens,
        repeat_penalty: 1.12, temperature: settings.temperature }
    })
  });
  if (!result.ok) throw new Error('model_unavailable');
  const data = await result.json();
  return data.done_reason === 'length' ? '' : data.message?.content;
}

export async function localModel(messages, signal, scene) {
  // 老版本千问需要格式示例。新版只给任务本身，降低复制示例的概率。
  const prepared = /^qwen:/i.test(model) ? withExamples(messages, scene) : messages;
  const text = await generate(prepared, signal, scene);
  if (scene !== 'free_chat' || !echoesUser(messages, text)) return text;
  // 仅自由聊天近乎逐字复读时再尝试一次，沿用原超时，不重发日记。
  const followup = { role: 'user', content: '朋友说：“' + messages.at(-1).content +
    '”\n给朋友一句贴心的回应，让对方知道你在听。只写回复，尊重对方的要求。' };
  const revised = await generate([...messages.slice(0, -1), followup], signal, scene);
  return echoesUser(messages, revised) ? '' : revised;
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
