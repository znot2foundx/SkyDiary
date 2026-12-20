import { Atmosphere, EffectSuggestion, validateEffect } from './Atmosphere';

export const MAX_INPUT: number = 600;
export const MAX_TURNS: number = 40;

export class ChatTurn {
  excerpt?: string;
  question: string;
  answer: string;
  time: number;

  constructor(question: string, answer: string, time: number) {
    this.question = question;
    this.answer = answer;
    this.time = time;
  }
}

// Listening requests take priority even if a model ends an otherwise useful answer with a question.
export function listeningReply(question: string, answer: string): string {
  if (!/先听|只听|听我说就好|别问|不想被问|不用追问/.test(question) || !/[？?]/.test(answer)) return answer;
  const statements = answer.match(/[^。！？!?\n]+[。！!]/g) ?? [];
  return statements.join('').trim() || '好，我在听。你慢慢说。';
}

export interface ChatMessage {
  role: string;
  content: string;
}

export interface ChatRequest {
  scene: string;
  messages: ChatMessage[];
  consent?: boolean;
  source?: string;
}

interface ChatResponse {
  reply: string;
  ambient?: boolean;
  uiEffect?: EffectSuggestion;
}

export interface ChatResult {
  reply: string;
  ambient?: boolean;
  uiEffect?: Atmosphere;
}

interface ModelProfile {
  provider: string;
  model: string;
  installed: boolean;
  busy: boolean;
}

export function describeModel(raw: string): string {
  const data = JSON.parse(raw) as ModelProfile;
  if (!data || data.provider !== 'ollama' || typeof data.model !== 'string' || !data.model.trim() ||
    data.model.length > 90 || typeof data.busy !== 'boolean' || typeof data.installed !== 'boolean') {
    throw new Error('服务信息无效');
  }
  if (!data.installed) return '尚未安装 ' + data.model + '，请在电脑上检查 Ollama。';
  return data.model + (data.busy ? '  ·  正在回复' : '  ·  已连接，模型已安装');
}

// 与日记数据结构彻底分开。仅发送连续、已完成的轮次，不传时间和本地标识。
function recentMessages(turns: ChatTurn[], raw: string, pairs: number, limit: number): ChatMessage[] {
  const text = raw.trim();
  if (!text || text.length > MAX_INPUT) throw new Error('请输入 1 至 600 个字');
  const messages: ChatMessage[] = [{ role: 'user', content: text }];
  let total = text.length;
  for (let i = turns.length - 1; i >= Math.max(0, turns.length - pairs); i--) {
    const turn = turns[i];
    total += turn.question.length + turn.answer.length;
    if (total > limit) break;
    messages.unshift({ role: 'user', content: turn.question }, { role: 'assistant', content: turn.answer });
  }
  return messages;
}

export function chatPayload(turns: ChatTurn[], raw: string): string {
  const request: ChatRequest = { scene: 'free_chat', messages: recentMessages(turns, raw, 6, 2500) };
  return JSON.stringify(request);
}

// A snapshot approved for this conversation is independent of the live editor.
export function journalPayload(turns: ChatTurn[], raw: string, source: string, consent: boolean): string {
  if (!consent || !source.trim() || source.length > 1200) throw new Error('请先确认分享的片段');
  const request: ChatRequest = { scene: 'journal_chat', messages: recentMessages(turns, raw, 4, 1800),
    source: source.trim(), consent: true };
  return JSON.stringify(request);
}

export function readReply(raw: string): string {
  return readChatResponse(raw).reply;
}

export function readChatResponse(raw: string): ChatResult {
  const data = JSON.parse(raw) as ChatResponse;
  if (!data || typeof data.reply !== 'string') {
    throw new Error('回复内容无效');
  }
  // Only the outer, validated local relay response may select a scene.
  return { reply: unpackReply(data.reply).reply, uiEffect: validateEffect(data.uiEffect), ambient: data.ambient === true };
}

interface ModelText extends ChatResponse {
  title?: string;
  content?: string;
}

// Providers can put prose before a fenced object, omit the closing fence or
// even quote the whole envelope inside reply. Never render a protocol fragment.
export function unpackReply(raw: string, writing: boolean = false, depth: number = 0): ChatResult {
  if (depth > 2 || raw.length > 4096) throw new Error('回复内容无效');
  const value = raw.trim().replace(/<think>[\s\S]*?<\/think>/gi, '').trim();
  // A few compatible services serialize the message content twice.
  if (/^"\s*(?:\{|\[|\x60{3})/.test(value)) {
    const decoded = JSON.parse(value) as string;
    return unpackReply(decoded, writing, depth + 1);
  }
  const marker = value.search(/\x60{3}|\{\s*\\?["'“]|\[\s*\{|^(?:\{|\[)|<think>|["'“]?(?:uiEffect|reply|intensity|duration|scene)["'”]?\s*[:：]/i);
  let reply = (marker < 0 ? value : value.slice(0, marker)).trim();
  let effect: Atmosphere | undefined = undefined;
  if (marker >= 0 && !value.slice(marker).startsWith('<think>')) {
    const object = value.indexOf('{', marker);
    const end = value.lastIndexOf('}');
    if (object >= 0 && end > object) {
      try {
        const parsed = JSON.parse(value.slice(object, end + 1)) as ModelText;
        const inner = parsed.reply ?? (writing ? parsed.content : undefined);
        if (typeof inner === 'string' && inner.trim()) {
          const plain = unpackReply(inner, writing, depth + 1).reply;
          const title = writing && typeof parsed.title === 'string' && /^[^{}\n\x60]{1,60}$/.test(parsed.title) ?
            parsed.title.trim() + '\n' : '';
          reply = title + plain;
          if (!writing) effect = validateEffect(parsed.uiEffect);
        } else if (reply && !writing) {
          effect = validateEffect(parsed.uiEffect);
        }
      } catch {
        // A broken suffix can be discarded only if we have readable prose.
      }
    } else if (marker === 0 && /^\x60{3}(?:text|markdown)?\s*\n/i.test(value)) {
      reply = unpackReply(value.replace(/^\x60{3}(?:text|markdown)?\s*\n/i, '').replace(/\x60{3}$/, ''), writing, depth + 1).reply;
    }
  }
  if (!reply || reply.length > 1600 || /^(?:json|[\s\x60{}\[\],:"]+)$/i.test(reply) ||
    /\x60{3}|\{\s*["'“]|["'“]?(?:uiEffect|reply|intensity|duration)["'”]?\s*[:：]/i.test(reply)) {
    throw new Error('回复内容无效');
  }
  return { reply: reply, uiEffect: effect };
}

export function historyReply(text: string): string {
  try {
    return unpackReply(text).reply;
  } catch {
    return '这条回复未完整保存。';
  }
}

export function chatFailure(status: number): string {
  switch (status) {
    case 404: return '请在电脑上运行 stop-chat.ps1，再运行 start-chat.ps1 更新树洞服务。';
    case 429: return '上一条回复还在处理，请稍后重试。';
    case 408:
    case 504: return '等待回复超时，请稍后重试。';
    case 502: return '返回的内容不完整，可以再试一次。';
    case 503: return '模型未就绪，请在电脑上检查 Ollama 和本地模型。';
    case 400:
    case 413: return '内容太长或格式有误，请修改后发送。';
    default: return '没有连上树洞。请在电脑上运行 tools/start-chat.ps1 后重试。';
  }
}
