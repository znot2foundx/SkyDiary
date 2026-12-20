import { createServer } from 'node:http';
import { pathToFileURL } from 'node:url';

import { conversationPrompt, journalPrompt, writingMessages, outputText } from './prompts.mjs';
import { localModel, modelAvailable, model as MODEL } from './providers.mjs';
import { chatEffect, isAmbient, sceneRequest, visualRequest, classifyTurn, supportKinds } from './atmosphere.mjs';

class RequestError extends Error {
  constructor(status, code) {
    super(code);
    this.status = status;
  }
}

function rejectUnless(valid) {
  if (!valid) throw new RequestError(400, 'invalid_chat');
}

// Only complete user/assistant pairs plus one fresh user message are accepted.
// Rebuild the payload rather than passing any client-supplied fields to Ollama.
export function buildMessages(body) {
  const journal = body?.scene === 'journal_chat';
  rejectUnless(body && (journal || body.scene === 'free_chat') && Array.isArray(body.messages));
  const fields = journal ? ['scene', 'messages', 'source', 'consent'] : ['scene', 'messages'];
  rejectUnless(Object.keys(body).every(k => fields.includes(k)));
  if (journal) rejectUnless(body.consent === true && typeof body.source === 'string' &&
    body.source.trim().length > 0 && body.source.length <= 1200);
  rejectUnless(body.messages.length <= (journal ? 9 : 13) && body.messages.length % 2 === 1);
  let total = 0;
  const messages = body.messages.map((turn, index) => {
    const role = index % 2 === 0 ? 'user' : 'assistant';
    rejectUnless(turn && turn.role === role && typeof turn.content === 'string');
    const content = turn.content.trim();
    total += content.length;
    rejectUnless(content.length > 0 && content.length <= (role === 'user' ? 600 : 1600) && total <= (journal ? 1800 : 2500));
    return { role, content };
  });
  const question = sceneRequest(messages);
  if (journal) {
    const material = body.source.trim().replaceAll('【', '［').replaceAll('】', '］');
    return [{ role: 'system', content: journalPrompt(question) },
      { role: 'user', content: '【本次日记摘录】\n' + material + '\n【摘录结束】' }, ...messages];
  }
  return [{ role: 'system', content: conversationPrompt(question) }, ...messages];
}

async function readChat(req) {
  if (req.headers['content-type']?.split(';')[0].trim() !== 'application/json') {
    throw new RequestError(415, 'json_required');
  }
  const chunks = [];
  let size = 0;
  for await (const chunk of req) {
    size += chunk.length;
    if (size > 24576) throw new RequestError(413, 'too_large');
    chunks.push(chunk);
  }
  try {
    return JSON.parse(Buffer.concat(chunks).toString('utf8'));
  } catch {
    throw new RequestError(400, 'bad_json');
  }
}

function send(res, status, payload) {
  if (res.destroyed) return;
  res.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' });
  res.end(JSON.stringify(payload));
}

export function createChatServer(generate = localModel, timeoutMs = 75000, available = modelAvailable) {
  let busy = false;
  const server = createServer(async (req, res) => {
    let running = false;
    let timer;
    const controller = new AbortController();
    res.on('close', () => { if (!res.writableFinished) controller.abort(); });
    try {
      if (req.headers.origin) throw new RequestError(403, 'browser_denied');
      if (req.method === 'GET' && req.url === '/health') {
        return send(res, 200, { service: 'sky-diary', model: MODEL, writingVersion: 3, atmosphereVersion: 6, busy });
      }
      if (req.method === 'GET' && req.url === '/api/status') {
        const installed = await available();
        return send(res, 200, { provider: 'ollama', model: MODEL, installed, busy });
      }
      const writing = req.url === '/api/writing';
      if (req.method !== 'POST' || (!writing && req.url !== '/api/chat')) throw new RequestError(404, 'not_found');
      const input = await readChat(req);
      let messages;
      try {
        messages = writing ? writingMessages(input) : buildMessages(input);
      } catch {
        throw new RequestError(400, 'invalid_request');
      }
      if (busy) throw new RequestError(429, 'busy');
      busy = running = true;
      timer = setTimeout(() => controller.abort(), timeoutMs);
      const result = await generate(messages, controller.signal, writing ? input.scene : 'free_chat');
      if (controller.signal.aborted) throw new RequestError(504, 'timeout');
      const request = writing ? '' : sceneRequest(messages);
      let text = outputText(input.scene, result?.reply ?? result);
      if (!writing && visualRequest(request)) {
        // Some small models append an invented countdown. Only the client
        // knows the effective timer, especially for relative changes.
        text = text.replace(/[，,。！!；\s]+(?:保持|持续|还有)?\s*[0-9零一二两三四五六七八九十百]+\s*秒(?:钟)?[。！!]*$/u, '。');
      }
      if (typeof text !== 'string' || !text.trim() || text.length > 1600) {
        throw new RequestError(502, 'invalid_reply');
      }
      const uiEffect = writing ? undefined : chatEffect(request, result?.uiEffect);
      const ambient = uiEffect && isAmbient(request) ? true : undefined;
      const support = !writing && classifyTurn(request) && supportKinds.includes(result?.support) ? result.support : undefined;
      send(res, 200, { reply: text.trim(), uiEffect, ambient, support });
    } catch (err) {
      if (controller.signal.aborted) send(res, 504, { error: 'timeout' });
      else if (err instanceof RequestError) send(res, err.status, { error: err.message });
      else send(res, 503, { error: 'model_unavailable' });
    } finally {
      if (running) busy = false;
      clearTimeout(timer);
    }
  });
  server.requestTimeout = 15000;
  return server;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  if (/cloud/i.test(MODEL)) throw new Error('Select an installed local model.');
  createChatServer().listen(18763, '127.0.0.1', () => {
    console.log('Sky Diary listening on 127.0.0.1:18763 with ' + MODEL);
  });
}
