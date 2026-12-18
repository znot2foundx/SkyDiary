import { test } from 'node:test';
import assert from 'node:assert/strict';
import { buildMessages, createChatServer } from './chat.mjs';

const question = { role: 'user', content: '  我在湖边散步。  ' };
const body = { scene: 'free_chat', messages: [question] };

test('only basic chat, no diary fields or system prompts', () => {
  assert.equal(buildMessages(body)[1].content, '我在湖边散步。');
  for (const invalid of [
    { ...body, diaryContext: { content: '私人内容' } },
    { ...body, scene: 'writing' },
    { ...body, messages: [] },
    { ...body, messages: [{ role: 'system', content: 'x' }] },
    { ...body, messages: [{ role: 'user', content: ' '.repeat(5) }] },
    { ...body, messages: [{ role: 'user', content: 'x'.repeat(601) }] },
    { ...body, messages: [question, question, question] },
    { ...body, messages: Array(15).fill(question) }
  ]) assert.throws(() => buildMessages(invalid), /invalid_chat/);
});

async function run(t, generate, ms = 5000) {
  const server = createChatServer(generate, ms);
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  t.after(() => { server.close(); server.closeAllConnections(); });
  const url = 'http://127.0.0.1:' + server.address().port + '/api/chat';
  return (input = body, headers = {}) => fetch(url, {
    method: 'POST', headers: { 'Content-Type': 'application/json', ...headers },
    body: typeof input === 'string' ? input : JSON.stringify(input)
  });
}

test('HTTP preserves order, never passes arbitrary properties, and strips response metadata', async t => {
  const call = await run(t, async messages => {
    assert.equal(messages[0].role, 'system');
    assert.deepEqual(messages.slice(1).map(m => m.role), ['user', 'assistant', 'user']);
    assert.equal(messages[3].secret, undefined);
    return '  刚才说到湖边。 ';
  });
  const res = await call({ ...body, messages: [question, { role: 'assistant', content: '后来呢？' },
    { ...question, secret: 'discard' }] });
  assert.equal(res.status, 200);
  assert.deepEqual(await res.json(), { reply: '刚才说到湖边。' });
});

test('bad JSON, oversized bodies and browser origins are rejected', async t => {
  const call = await run(t, async () => 'unreachable');
  assert.equal((await call('{')).status, 400);
  assert.equal((await call('a'.repeat(25000))).status, 413);
  assert.equal((await call(body, { Origin: 'https://example.org' })).status, 403);
  assert.equal((await call(body, { 'Content-Type': 'text/plain' })).status, 415);
});

test('empty or unavailable model cannot become a fake successful reply', async t => {
  const empty = await run(t, async () => ' ');
  assert.equal((await empty()).status, 502);
  const offline = await run(t, async () => { throw new Error('local secret'); });
  const res = await offline();
  assert.equal(res.status, 503);
  assert.equal((await res.text()).includes('secret'), false);
});

test('timeout releases single request slot', async t => {
  let count = 0;
  let ready;
  const entered = new Promise(resolve => { ready = resolve; });
  const call = await run(t, async (_, signal) => {
    if (++count > 1) return '新消息';
    ready();
    return new Promise((resolve, reject) => signal.addEventListener('abort', reject));
  }, 300);
  const first = call();
  await entered;
  assert.equal((await call()).status, 429);
  assert.equal((await first).status, 504);
  assert.equal((await call()).status, 200);
});
