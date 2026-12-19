import { common } from '@kit.AbilityKit';
import { fileIo as fs, picker } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { Diary } from '../model/Diary';
import { exportText } from '../model/Export';
import { dayKey } from '../utils/Calendar';

export async function exportJournal(context: common.Context, entries: Diary[]): Promise<string> {
  try {
    const options = new picker.DocumentSaveOptions();
    options.newFileNames = ['晴空日记-' + dayKey() + '.txt'];
    const targets = await new picker.DocumentViewPicker(context).save(options);
    if (!targets.length) return '已取消导出';
    const file = await fs.open(targets[0], fs.OpenMode.WRITE_ONLY | fs.OpenMode.TRUNC);
    try {
      const data = new util.TextEncoder().encodeInto(exportText(entries));
      let offset: number = 0;
      while (offset < data.length) {
        const bytes = await fs.write(file.fd, data.buffer.slice(offset));
        if (!bytes) return '写入未完成，请检查剩余空间';
        offset += bytes;
      }
      return '已导出 ' + entries.length + ' 篇日记';
    } finally {
      await fs.close(file);
    }
  } catch {
    return '未完成导出，请检查保存位置或空间';
  }
}
