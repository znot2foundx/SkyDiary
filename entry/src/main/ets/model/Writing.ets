import { ChatTurn } from './Chat';
import { dateFromKey, dayKey } from '../utils/Calendar';
import { adjustment, detailChange, explicitScene, pacing } from './Atmosphere';

export const MAX_SOURCE: number = 1200;
export const MAX_LETTER_NOTE: number = 300;
export const MAX_QUESTION: number = 300;
export const MAX_BODY: number = 10000;

export class Draft {
  // Undefined preserves the saved photo, an empty string explicitly removes it.
  photo?: string;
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

// A corrupt record must never redirect an edit to another entry or load a remote image.
export function readDraft(raw: string, slot: string, owner: number): Draft | undefined {
  try {
    const row = JSON.parse(raw) as Draft;
    if (!row || !slot || row.key !== slot || row.diaryId !== owner || !Number.isInteger(owner) || owner < 0 ||
      typeof row.title !== 'string' || typeof row.content !== 'string' || typeof row.weather !== 'string' ||
      typeof row.tags !== 'string' || typeof row.pinned !== 'boolean' || !Number.isFinite(row.changed) ||
      typeof row.date !== 'string' || dayKey(dateFromKey(row.date)) !== row.date) return undefined;
    if (row.photo !== undefined && (typeof row.photo !== 'string' || row.photo.length > 1200030 ||
      (row.photo !== '' && !row.photo.startsWith('data:image/jpeg;base64,')))) return undefined;
    return row;
  } catch {
    return undefined;
  }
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

// These checks flag visible differences for the author. They cannot establish
// semantic equivalence or infer that an event actually happened.
export function reviewChange(original: string, output: string): string {
  const concerns: string[] = [];
  const mentionsPlan = /想(?:要|去|把|告诉|跟|给|说|和|做|买|试|让|带|见|分享|看|找|要去)|打算|计划|准备去|希望|想先/;
  const negation = /没(?:有|能|来得及|去|想|见|说|做|吃|过|考|拿|买|通过)|还没|未能|不曾|并不|不想|不太|不能|不喜欢/;
  if (mentionsPlan.test(original) && !mentionsPlan.test(output)) concerns.push('打算做的事是否写成了已发生');
  if (negation.test(original) !== negation.test(output)) concerns.push('否定语气是否改变');
  const amounts = /(?:\d+(?:\.\d+)?|[零一二三四五六七八九十百千万两]+)(?:个?月|小时|分钟|年|岁|块|元|天|周|次|份|级|点|号|公里|米|人)(?:多|左右)?|\d+(?:\.\d+)?/g;
  const before: string[] = original.match(amounts) ?? [];
  const after: string[] = output.match(amounts) ?? [];
  if (before.some((n: string) => !after.includes(n)) || after.some((n: string) => !before.includes(n))) {
    concerns.push('时间、数量或价格');
  }
  return concerns.length ? '请对照原文核对' + concerns.join('、') + '。' : '';
}

export function fromSelection(turns: ChatTurn[], chosen: number[]): string {
  return turns.filter((turn: ChatTurn, index: number) => chosen.includes(index))
    .map((turn: ChatTurn) => turn.question).join('\n');
}

// Suggest a selection only. The original rows remain editable and the user
// must still preview and confirm before any writing request is made.
export function storyRows(turns: ChatTurn[]): number[] {
  const rows: number[] = [];
  let used = 0;
  for (let i = turns.length - 1; i >= 0; i--) {
    const text = turns[i].question.trim();
    if (adjustment(text) || detailChange(text) || pacing(text) || explicitScene(text) ||
      /^(?:嗯+|好[呀的啊]?|行|可以|谢谢|你好|我想说说话，请先听我讲|想和你分享今天的一件小事|今天的日记，可以从哪里写起)[。！!？?]*$/.test(text)) continue;
    const length = text.length + (rows.length ? 1 : 0);
    if (used + length > MAX_SOURCE) break;
    rows.unshift(i);
    used += length;
  }
  return rows;
}

export class WritingSource {
  draftKey: string = '';
  // 截取留在页面内。此对象（包含编辑器回调）绝不可直接序列化到请求中。
  body: string = '';
  selection: string = '';
  diaryId: number = 0;
  version: number = 0;
  editorIndex: number = -1;
  insert?: (text: string) => boolean;
  write?: (expected: string, revised: string) => boolean;
  replace?: (original: string, revised: string) => boolean;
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
  note?: string;
  revision?: boolean;
}

// Never silently resend private material or pad a short response with stock text.
export function checkLetter(text: string, source: string, note: string): string {
  const cleaned = text.trim().replace(/\n+\s*[—\-]*\s*晴空[。！]?\s*$/, '').trim()
    .replace(/[^。！？\n]*(?:我们(?:第一次|上次)(?:聊天|见面)|还记得你上次|上次你跟我说|我仿佛看见你|我猜你一定)[^。！？\n]*[。！？]?/g, '')
    .replace(/\n{3,}/g, '\n\n').trim();
  const minimum = (source.trim().length + note.trim().length < 40) ? 85 : 120;
  if (cleaned.replace(/\s/g, '').length < minimum) {
    throw new Error('这次的回信太短，已保留你的文字。可以再试一次。');
  }
  return cleaned;
}

// 只有预览页的本次发送按钮可以建立请求。授权不会存入草稿或会话。
export function writingPayload(scene: string, source: string, question: string, approved: boolean, revision: boolean = false,
  note: string = ''): string {
  if (!approved || !['polish', 'letter', 'excerpt', 'draft'].includes(scene)) {
    throw new Error('请确认本次分享');
  }
  if (!source.trim() || source.length > MAX_SOURCE) throw new Error('请选取 1 至 1200 字');
  const payload: WritingRequest = { version: 1, scene: scene, consent: true, source: source.trim() };
  if (revision && (scene === 'draft' || scene === 'polish')) payload.revision = true;
  if (scene === 'letter') {
    if (note.length > MAX_LETTER_NOTE) throw new Error('补充内容请控制在 300 字以内');
    if (note.trim()) payload.note = note.trim();
  }
  if (scene === 'excerpt') {
    if (!question.trim() || question.length > MAX_QUESTION) throw new Error('请写下想聊的问题');
    payload.question = question.trim();
  }
  return JSON.stringify(payload);
}
