import { editReply, explicitScene, RESET, COAST, STARRY_SKY, SNOWFALL, FOREST, SUNSET } from './Atmosphere';
import { ChatResult, semanticReply } from './Chat';
import { conversationalNeed, stayStill } from './Support';
import { dailyPrompt, dayKey } from '../utils/Calendar';

function words(kind: string): string {
  switch (kind) {
    case 'praise': return '每天挪出一点时间，坚持下来很不容易。给今天的自己画颗星吧。';
    case 'celebrate':
    case 'joy':
    case 'play': return '真想把这份开心装进信封。留一句话给未来的你，会写什么？';
    case 'comfort':
    case 'disappointment': return '辛苦了。可以先在这里歇一会儿，不用急着把话说完。';
    case 'tender':
    case 'miss': return '有些想念会在小事里冒出来。如果愿意，可以把那一刻写下来。';
    case 'company': return '我在。可以安静地坐在这里，看一会儿湖面。';
    case 'hope':
    case 'encourage': return '把想做的事写成明天能迈出的一小步吧。';
    case 'relief': return '慢慢呼一口气，把这一刻留给自己。';
    case 'savor': return '让这份小小的满足多停一会儿吧。';
    default: return '离线时我能陪你换一幅风景，或者给一句写作提示。试试说“想看星空”。';
  }
}

// No provider or history input. This page only interprets the current line.
export function offlineReply(raw: string): ChatResult {
  const text = raw.trim();
  const scene = explicitScene(text);
  if (scene === RESET) return { reply: '好，回到今天的湖边。' };
  if (stayStill(text)) return { reply: '好，我在听。就让画面安静一会儿。', support: 'none', ambient: true };
  const edit = editReply(text);
  if (edit) return { reply: edit };
  switch (scene) {
    case COAST: return { reply: '一起去海边吧。试试说“再慢一点”，看海浪轻轻退去。' };
    case STARRY_SKY: return { reply: '抬头看看，湖面也有了一片星空。' };
    case SNOWFALL: return { reply: '让雪花落在湖边，慢慢看一会儿吧。' };
    case FOREST: return { reply: '沿着林间小路，一起走一段吧。' };
    case SUNSET: return { reply: '今天的最后一束光，留在了湖面上。' };
  }
  if (scene) return { reply: '换好啦。还可以说“再淡一点”或“换回实况”。' };
  if (/写日记|写作|怎么写|灵感|写点什么|提示/.test(text)) return { reply: dailyPrompt(dayKey()) };
  if (/^(你好|嗨|早安|晚上好|hello)[呀啊！!。]*$/i.test(text)) return { reply: '你好呀，湖边给你留了一个位置。' };
  const kind = conversationalNeed(text);
  const result: ChatResult = { reply: words(kind ?? ''), support: kind };
  return kind ? (semanticReply(result, text) ?? result) : result;
}
