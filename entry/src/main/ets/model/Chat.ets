import { Atmosphere, EffectSuggestion, validateEffect } from './Atmosphere';

export const MAX_INPUT: number = 600;
export const MAX_TURNS: number = 40;

export class ChatTurn {
  question: string;
  answer: string;
  time: number;

  constructor(question: string, answer: string, time: number) {
    this.question = question;
    this.answer = answer;
    this.time = time;
  }
}

export interface ChatMessage {
  role: string;
  content: string;
}

export interface ChatRequest {
  scene: string;
  messages: ChatMessage[];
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
export function chatPayload(turns: ChatTurn[], raw: string): string {
  const text = raw.trim();
  if (!text || text.length > MAX_INPUT) throw new Error('请输入 1 至 600 个字');
  const messages: ChatMessage[] = [{ role: 'user', content: text }];
  let total = text.length;
  for (let i = turns.length - 1; i >= Math.max(0, turns.length - 6); i--) {
    const turn = turns[i];
    total += turn.question.length + turn.answer.length;
    if (total > 2500) break;
    messages.unshift({ role: 'user', content: turn.question }, { role: 'assistant', content: turn.answer });
  }
  const request: ChatRequest = { scene: 'free_chat', messages: messages };
  return JSON.stringify(request);
}

export function readReply(raw: string): string {
  return readChatResponse(raw).reply;
}

export function readChatResponse(raw: string): ChatResult {
  const data = JSON.parse(raw) as ChatResponse;
  if (!data || typeof data.reply !== 'string' || data.reply.length > 1600 || !data.reply.trim()) {
    throw new Error('回复内容无效');
  }
  return { reply: data.reply.trim(), uiEffect: validateEffect(data.uiEffect), ambient: data.ambient === true };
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
