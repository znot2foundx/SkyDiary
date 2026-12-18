// Only the local adapter is wired to the application. The HTTPS adapter is for
// a future explicitly authorized provider. No credentials are read at startup.
import { withExamples } from './prompts.mjs';
export const model = process.env.SKY_MODEL?.trim() || 'qwen:4b';

function options(scene) {
  const short = scene === 'free_chat' || scene === 'excerpt';
  return {
    temperature: scene === 'polish' ? 0.25 : (scene === 'draft' ? 0.38 : 0.55),
    maxTokens: short ? 220 : (scene === 'letter' ? 440 : 1750)
  };
}

export async function localModel(messages, signal, scene) {
  const settings = options(scene);
  const result = await fetch('http://127.0.0.1:11434/api/chat', {
    method: 'POST', signal, redirect: 'error',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      model, messages: withExamples(messages, scene), stream: false, keep_alive: '5m',
      options: { num_ctx: 4096, num_predict: settings.maxTokens, temperature: settings.temperature }
    })
  });
  if (!result.ok) throw new Error('model_unavailable');
  const data = await result.json();
  return data.done_reason === 'length' ? '' : data.message?.content;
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
