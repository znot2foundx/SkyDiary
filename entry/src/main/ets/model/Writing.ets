import { ChatTurn } from './Chat';

export const MAX_SOURCE: number = 1200;
export const MAX_QUESTION: number = 300;
export const MAX_BODY: number = 10000;

export class Draft {
  key: string = '';
  diaryId: number = 0;
  date: string = '';
  title: string = '';
  content: string = '';
  tags: string = '';
  pinned: boolean = false;
  weather: string = '';
  changed: number = 0;
}

export function draftFromText(raw: string): Draft {
  const draft = new Draft();
  const body = raw.trim();
  const line = body.indexOf('\n');
  if (line > 0 && line <= 60 && body.slice(line + 1).trim()) {
    draft.title = body.slice(0, line).trim();
    draft.content = body.slice(line + 1).trim();
  } else {
    draft.title = body.split(/[，。！？、\n]/)[0].slice(0, 14) || '今天的一页';
    draft.content = body;
  }
  return draft;
}

export function appendText(original: string, extra: string): string {
  const text = (original ? original + '\n\n' : '') + extra.trim();
  if (!extra.trim() || text.length > MAX_BODY) throw new Error('正文最多 10000 字，请先精简内容');
  return text;
}

export function fromSelection(turns: ChatTurn[], chosen: number[]): string {
  return turns.filter((turn: ChatTurn, index: number) => chosen.includes(index))
    .map((turn: ChatTurn) => turn.question).join('\n');
}

export class WritingSource {
  // 截取留在页面内。此对象（包含编辑器回调）绝不可直接序列化到请求中。
  body: string = '';
  selection: string = '';
  diaryId: number = 0;
  version: number = 0;
  editorIndex: number = -1;
  insert?: (text: string) => boolean;
}

export class WritingArgs {
  scene: string;
  source: WritingSource;
  turns: ChatTurn[];

  constructor(scene: string, source: WritingSource, turns: ChatTurn[] = []) {
    this.scene = scene;
    this.source = source;
    this.turns = turns;
  }
}

export interface WritingRequest {
  version: number;
  scene: string;
  consent: boolean;
  source: string;
  question?: string;
}

// 只有预览页的本次发送按钮可以建立请求。授权不会存入草稿或会话。
export function writingPayload(scene: string, source: string, question: string, approved: boolean): string {
  if (!approved || !['polish', 'letter', 'excerpt', 'draft'].includes(scene)) {
    throw new Error('请确认本次分享');
  }
  if (!source.trim() || source.length > MAX_SOURCE) throw new Error('请选取 1 至 1200 字');
  const payload: WritingRequest = { version: 1, scene: scene, consent: true, source: source.trim() };
  if (scene === 'excerpt') {
    if (!question.trim() || question.length > MAX_QUESTION) throw new Error('请写下想聊的问题');
    payload.question = question.trim();
  }
  return JSON.stringify(payload);
}
