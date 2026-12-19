import { ConfigurationConstant, UIAbility } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';

export default class EntryAbility extends UIAbility {
  onCreate(): void {
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT);
    } catch {
      hilog.warn(0x0000, 'SkyDiary', '沿用系统配色');
    }
  }

  async onWindowStageCreate(stage: window.WindowStage): Promise<void> {
    try {
      await stage.getMainWindowSync().setWindowLayoutFullScreen(true);
    } catch {
      hilog.warn(0x0000, 'SkyDiary', '使用系统默认窗口布局');
    }
    try {
      await stage.loadContent('pages/Index');
    } catch (err) {
      hilog.error(0x0000, 'SkyDiary', '无法加载首页 %{public}s', JSON.stringify(err));
    }
  }
}
