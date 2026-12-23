import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { Theme } from '../constants/Theme';

export const PAPER_NAMES: string[] = ['湖雾', '麦芽', '丁香'];
const PAPER_COLORS: string[] = [Theme.paper, '#FBF4E6', '#F0EFF9'];

@ObservedV2
export class PersonalViewModel {
  @Trace nickname: string = '';
  @Trace avatar: number = 0;
  @Trace theme: number = 0;
  @Trace shareWriting: boolean = true;
  @Trace failed: boolean = false;
  @Trace guideDone: boolean = false;
  private prefs?: preferences.Preferences;

  @Computed
  get paper(): string {
    return PAPER_COLORS[this.theme] ?? Theme.paper;
  }

  init(context: common.Context): void {
    try {
      this.prefs = preferences.getPreferencesSync(context, { name: 'sky_personal' });
      this.guideDone = this.prefs.getSync('guideDone', false) === true;
      const name = this.prefs.getSync('nickname', '');
      this.nickname = typeof name === 'string' ? name.slice(0, 16) : '';
      const avatar = this.prefs.getSync('avatar', 0);
      this.avatar = typeof avatar === 'number' && [0, 1, 2, 3].includes(avatar) ? avatar : 0;
      const theme = this.prefs.getSync('theme', 0);
      this.theme = typeof theme === 'number' && PAPER_COLORS[theme] ? theme : 0;
      this.shareWriting = this.prefs.getSync('shareWriting', true) === true;
    } catch {
      this.failed = true;
      this.shareWriting = false;
    }
  }

  async finishGuide(): Promise<void> {
    this.guideDone = true;
    try {
      this.prefs?.putSync('guideDone', true);
      await this.prefs?.flush();
    } catch {
      this.failed = true;
    }
  }

  async update(name: string, avatar: number, theme: number, sharing: boolean): Promise<void> {
    this.nickname = name.trim().slice(0, 16);
    this.avatar = avatar;
    this.theme = theme;
    this.shareWriting = sharing;
    if (!this.prefs) return;
    try {
      this.prefs.putSync('nickname', this.nickname);
      this.prefs.putSync('avatar', avatar);
      this.prefs.putSync('theme', theme);
      this.prefs.putSync('shareWriting', sharing);
      await this.prefs.flush();
      this.failed = false;
    } catch {
      this.failed = true;
    }
  }
}
