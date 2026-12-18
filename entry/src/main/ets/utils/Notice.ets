import { UIContext } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';

export function notice(context: UIContext, message: string): void {
  try {
    context.getPromptAction().showToast({ message: message });
  } catch {
    hilog.warn(0x0000, 'SkyDiary', '无法展示提示');
  }
}
