import { createServer } from 'node:http';
import { pathToFileURL } from 'node:url';

const OLLAMA = 'http://127.0.0.1:11434';
const MODEL = process.env.SKY_MODEL?.trim() || 'qwen:4b';
const SYSTEM = [
  '你是晴空日记里的 AI 陪伴助手「晴空」。只使用本次对话的内容，你看不到用户的日记或设备。',
  '用简体中文像朋友一样自然交流，每次只说一两句。回应对方提到的细节，不复述整段话，不添加未经提及的事实或经历。',
  '当用户分享见闻时，请用一句话表达共鸣，邀请对方讲讲当时的感受。避免科普、说教和反复问好。',
  '如果用户只想倾诉就先倾听，不急着给建议或追问。需要写作灵感时，给一个具体易写的切入点。',
  '不诊断心理疾病，也不声称自己是人或医生。遇到紧迫危险时鼓励立即联系当地急救或身边可信赖的人。'
].join('');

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
  rejectUnless(body && body.scene === 'free_chat' && Array.isArray(body.messages));
  rejectUnless(Object.keys(body).every(k => k === 'scene' || k === 'messages'));
  rejectUnless(body.messages.length <= 13 && body.messages.length % 2 === 1);
  let total = 0;
  const messages = body.messages.map((turn, index) => {
    const role = index % 2 === 0 ? 'user' : 'assistant';
    rejectUnless(turn && turn.role === role && typeof turn.content === 'string');
    const content = turn.content.trim();
    total += content.length;
    rejectUnless(content.length > 0 && content.length <= (role === 'user' ? 600 : 1600) && total <= 2500);
    return { role, content };
  });
  return [{ role: 'system', content: SYSTEM }, ...messages];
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

export async function infer(messages, signal) {
  const result = await fetch(OLLAMA + '/api/chat', {
    method: 'POST', signal, redirect: 'error',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      model: MODEL, messages, stream: false, keep_alive: '5m',
      options: { num_ctx: 4096, num_predict: 260, temperature: 0.55 }
    })
  });
  if (result.status === 404) throw new RequestError(503, 'model_missing');
  if (!result.ok) throw new RequestError(502, 'model_error');
  const data = await result.json();
  return data.message?.content;
}

function send(res, status, payload) {
  if (res.destroyed) return;
  res.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' });
  res.end(JSON.stringify(payload));
}

export function createChatServer(generate = infer, timeoutMs = 75000) {
  let busy = false;
  const server = createServer(async (req, res) => {
    let running = false;
    let timer;
    const controller = new AbortController();
    res.on('close', () => { if (!res.writableFinished) controller.abort(); });
    try {
      if (req.headers.origin) throw new RequestError(403, 'browser_denied');
      if (req.method === 'GET' && req.url === '/health') {
        return send(res, 200, { service: 'sky-diary', model: MODEL, busy });
      }
      if (req.method !== 'POST' || req.url !== '/api/chat') throw new RequestError(404, 'not_found');
      const messages = buildMessages(await readChat(req));
      if (busy) throw new RequestError(429, 'busy');
      busy = running = true;
      timer = setTimeout(() => controller.abort(), timeoutMs);
      const text = await generate(messages, controller.signal);
      if (typeof text !== 'string' || !text.trim() || text.length > 1600) {
        throw new RequestError(502, 'invalid_reply');
      }
      send(res, 200, { reply: text.trim() });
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
