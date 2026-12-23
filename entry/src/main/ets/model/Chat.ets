import { Atmosphere, EffectSuggestion, validateEffect, explicitScene, adjustment, pacing, detailChange } from './Atmosphere';
import { supportType, supportEffect, replySupport, stayStill, conversationalNeed, factual } from './Support';

export const MAX_INPUT: number = 600;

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

export function sharingPassage(text: string): boolean {
  return /分享这(?:一)?段|陪我读读|刚(?:刚|才)?(?:已经)?发(?:给)?你了|刚才那段|就是这(?:一)?段/.test(text);
}

// Restrict extractive answers to literal recall, never advice or open discussion.
export function journalFactQuestion(text: string): boolean {
  return !/你觉得|怎么看|为什么|怎么写|建议|灵感|想象|假如|如果|想聊|你喜欢|感受|不管|无论|我还记得/.test(text) &&
    /[？?吗呢]|还记得|记不记得|告诉我|帮我找|在哪里|在哪儿|什么地方|叫什么|是谁/.test(text) &&
    /还记得|记不记得|在哪里|在哪儿|在哪[个座家条]|什么地方|哪里|哪儿|几[次天圈点本个张岁]|多少钱|多少[次天本个张岁]|叫什么|是哪[个天家位]|是谁|什么颜色/.test(text);
}

function recallReply(source: string, answer: string, question: string): string {
  const plain = answer.trim().replace(/^[「“"]|[」”"。！？]+$/g, '');
  if (plain && source.includes(plain) && !/[{}\x60]|uiEffect|"support"/.test(plain)) return answer;
  const quotes = answer.match(/[「“][^」”\n]+[」”]/g) ?? [];
  const grounded = quotes.map((q: string) => q.slice(1, -1)).filter((q: string) =>
    q.length >= 2 && !/[{}\x60]|uiEffect|"support"/.test(q) && source.includes(q));
  if (grounded.length === quotes.length && grounded.length > 0 && !/又|还有|分别|以及/.test(question)) {
    return '你写的是「' + grounded.join('」「') + '」。';
  }
  if (/没(?:有)?(?:写|说|提到)|未提及|不确定|没法确定/.test(answer)) return '这一点，单看你分享的这段还没法确定。';
  // A weaker model may invent a location. Prefer the author's own sentence.
  const fragments = source.split(/[。！？\n]/).map((s: string) => s.trim())
    .filter((s: string) => s.length >= 2 && s.length <= 140 && !/[{}`]|uiEffect|"support"/.test(s));
  const matches = fragments.filter((s: string) => {
    for (let i = 1; i < s.length; i++) {
      const pair = s.slice(i - 1, i + 1);
      if (!/[，。！、\s]/.test(pair) && !/我在|我的|我把|后来|最后|那个|这个|时候|那天/.test(pair) &&
        (question.includes(pair) || answer.includes(pair))) return true;
    }
    return false;
  });
  if (matches.length && matches.length <= 3 && matches.join('').length <= 180) {
    return '这一页里写的是「' + matches.join('。') + '」。';
  }
  return '这一点，单看你分享的这段还没法确定。';
}

// A model can still ask for a passage it just received. Keep a useful response,
// or acknowledge the actual authorized words without requesting another upload.
export function journalReply(question: string, answer: string, source: string): string {
  const text = listeningReply(question, answer);
  if (!source.trim()) return text;
  const missing = /(?:是|想分享|指的|指|发的|分享的)?哪(?:一|个)?段(?:日记|文字|内容)?[呢呀啊吗？?]|(?:发|贴|分享|复制|传)(?:出来|过来|给我|一下)(?:看看|吧|呀|好吗|吗|[。？?])|(?:没(?:有)?|还没|无法|看不|没能)(?:收到|看(?:到|见)|读到|到)(?:你|这|那|具体|日记|分享|摘录|原文|内容)/;
  if (journalFactQuestion(question)) return recallReply(source, text, question);
  if (!missing.test(text)) {
    if (!sharingPassage(question)) return text;
    const grounded = (text.match(/[^。！？!?\n]+[。！？!?]?/g) ?? []).filter((line: string) =>
      !/这说明你|说明你|猜你|我觉得你一定|你肯定|你一定|你大概|大概没|下次记得|下回出门|下次出门/.test(line)).join('').trim();
    return grounded.length >= 22 ? grounded : text;
  }
  const useful = (text.match(/[^。！？!?\n]+[。！？!?]?/g) ?? []).filter((line: string) => !missing.test(line)).join('').trim();
  if (useful.length >= 22) return useful;
  const lines = source.replace(/[\r\n]+/g, '。').split(/[。！？]+/).map((s: string) => s.trim())
    .filter((s: string) => s.length > 0 && !/[{}\x60]|uiEffect|"support"/.test(s));
  if (!lines.length) return '你刚刚分享的片段已经在这里了。我们就接着这一段聊。';
  const last = lines[lines.length - 1];
  const end = last.length > 38 ? '…' + last.slice(-36) : last;
  const first = lines[0].length > 32 ? lines[0].slice(0, 31) + '…' : lines[0];
  return lines.length > 1 ? '我读到了。开头你写「' + first + '」，读到最后的「' + end +
    '」，我又回头看了一遍前面那句。你慢慢说，我在听。' : '我读到了，你写的是「' + end + '」。这句话我会记在这段对话里，你慢慢说。';
}

interface ChatResponse {
  reply: string;
  support?: string;
  ambient?: boolean;
  uiEffect?: EffectSuggestion;
}

export interface ChatResult {
  reply: string;
  support?: string;
  ambient?: boolean;
  uiEffect?: Atmosphere;
}

// Local and external models share the same decision path. Keep literal UI
// commands and confirmations on the existing direct-control path.
export function semanticReply(result: ChatResult, latest: string, source: string = ''): ChatResult | undefined {
  if (explicitScene(latest) || adjustment(latest) || pacing(latest) || detailChange(latest) ||
    /^(?:好|好的|好呀|好啊|好哇|好吧|可以|可以呀|行|行呀|嗯嗯|愿意|想看|想呀)[！!。~～]*$/.test(latest) ||
    /(?:换|改|调|恢复|关闭|关掉|切换).{0,6}(?:背景|画面|特效|氛围|页面|实况)/.test(latest)) return undefined;
  const selected = supportType(result.support);
  if (factual(latest)) return { reply: result.reply, support: 'none', ambient: true };
  const passage = sharingPassage(latest) ? source : '';
  const kind = conversationalNeed(passage || latest, selected) ?? replySupport(result.reply);
  if (kind === 'comfort' && /这下可好|活该|笑死我了/.test(result.reply)) {
    result.reply = '在我这里，你不用勉强自己笑，也不用急着把事情都讲清楚。你想说的时候我就听着，想先歇一会儿也好。';
  }
  if (source && journalFactQuestion(latest)) return { reply: result.reply, support: 'none', ambient: true };
  if (stayStill(latest) || (passage && stayStill(passage))) return { reply: result.reply, support: 'none', ambient: true };
  if (!kind) return undefined;
  const effect = supportEffect(kind, latest, selected === kind ? result.uiEffect : undefined, passage);
  return { reply: result.reply, support: effect ? kind : 'none', ambient: true, uiEffect: effect };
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

// The relay can try again locally. Never silently resubmit an excerpt or
// spend a second request on an external service.
export function ensureFreshReply(turns: ChatTurn[], question: string, answer: string): void {
  if (/再说一遍|再发一遍|重复一遍|原话|复述|逐字|翻译/.test(question) || journalFactQuestion(question) ||
    adjustment(question) || pacing(question) || detailChange(question) || explicitScene(question)) return;
  const plain = answer.replace(/[\s，。！？、；：~～,.!?]/g, '');
  if (plain.length < 12) return;
  const repeated = turns.slice(-4).some((row: ChatTurn) =>
    row.question !== question && row.answer.replace(/[\s，。！？、；：~～,.!?]/g, '') === plain);
  if (repeated) throw new Error('晴空重复了之前的回答，这条消息已保留，可以重试。');
}

// A snapshot approved for this conversation is independent of the live editor.
export function journalPayload(turns: ChatTurn[], raw: string, source: string, consent: boolean): string {
  if (!consent || !source.trim() || source.length > 1200) throw new Error('请先确认分享的片段');
  // Keep the visible thread intact. Exclude questions about a different passage
  // when the author confirms a new selection in the same thread.
  let start = 0;
  for (let i = turns.length - 1; i >= 0; i--) {
    if (turns[i].excerpt) {
      start = turns[i].excerpt === source.trim() ? i : turns.length;
      break;
    }
  }
  const request: ChatRequest = { scene: 'journal_chat', messages: recentMessages(turns.slice(start), raw, 4, 1800),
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
  return { reply: unpackReply(data.reply).reply, uiEffect: validateEffect(data.uiEffect),
    support: supportType(data.support), ambient: data.ambient === true };
}

interface ModelText extends ChatResponse {
  回应方式?: string;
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
  const marker = value.search(/\x60{3}|\{\s*\\?["'“]|\[\s*\{|^(?:\{|\[)|<think>|["'“]?(?:uiEffect|support|回应方式|reply|intensity|duration|accent|secondary|tempo|density|warmth|scene)["'”]?\s*[:：]/i);
  let reply = (marker < 0 ? value : value.slice(0, marker)).trim();
  let effect: Atmosphere | undefined = undefined;
  let support: string | undefined = undefined;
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
          if (!writing) support = supportType(parsed.support ?? parsed.回应方式);
        } else if (reply && !writing) {
          effect = validateEffect(parsed.uiEffect);
          support = supportType(parsed.support ?? parsed.回应方式);
        }
      } catch {
        // A broken suffix can be discarded only if we have readable prose.
      }
    } else if (marker === 0 && /^\x60{3}(?:text|markdown)?\s*\n/i.test(value)) {
      reply = unpackReply(value.replace(/^\x60{3}(?:text|markdown)?\s*\n/i, '').replace(/\x60{3}$/, ''), writing, depth + 1).reply;
    }
  }
  if (!reply || reply.length > 1600 || /^(?:json|[\s\x60{}\[\],:"]+)$/i.test(reply) ||
    /\x60{3}|\{\s*["'“]|["'“]?(?:uiEffect|support|回应方式|reply|intensity|duration|accent|secondary|tempo|density|warmth)["'”]?\s*[:：]/i.test(reply)) {
    throw new Error('回复内容无效');
  }
  return { reply: reply, uiEffect: effect, support: support };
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
    default: return '未连接本地模型。可在电脑运行 tools/start-chat.ps1，或在“我的”中配置外部模型。';
  }
}
