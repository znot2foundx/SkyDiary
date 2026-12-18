import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { Atmosphere, RESET, STARRY_SKY, SUNSHINE, validateEffect } from '../model/Atmosphere';
import { Theme } from '../constants/Theme';

@ObservedV2
export class AtmosphereViewModel {
  @Trace automatic: boolean = true;
  @Trace reduced: boolean = false;
  @Trace storageError: boolean = false;
  @Trace current: Atmosphere | undefined = undefined;
  @Trace remaining: number = 0;
  private prefs?: preferences.Preferences;
  private timer: number = -1;
  private revision: number = 0;
  private quietUntil: number = 0;

  @Computed
  get ink(): string {
    if (!this.current) return Theme.accent;
    if (this.current.type === STARRY_SKY) return '#30365F';
    return this.current.type === SUNSHINE ? '#885435' : '#365E80';
  }

  @Computed
  get paper(): string {
    if (!this.current) return Theme.white;
    if (this.current.type === STARRY_SKY) return '#F3F2FF';
    return this.current.type === SUNSHINE ? '#FFFAEB' : '#F1F8FF';
  }

  init(context: common.Context): void {
    try {
      this.prefs = preferences.getPreferencesSync(context, { name: 'atmosphere_preferences' });
      this.automatic = this.prefs.getSync('automatic', true) === true;
      this.reduced = this.prefs.getSync('reduced', false) === true;
    } catch {
      this.storageError = true;
    }
  }

  private async persist(key: string, value: boolean): Promise<void> {
    if (!this.prefs) return;
    try {
      this.prefs.putSync(key, value);
      await this.prefs.flush();
    } catch {
      this.storageError = true;
    }
  }

  setAutomatic(value: boolean): void {
    this.automatic = value;
    this.reset();
    this.persist('automatic', value);
  }

  setReduced(value: boolean): void {
    this.reduced = value;
    this.persist('reduced', value);
  }

  // A later user action or a hidden page invalidates only the visual part
  // of a pending reply. The chat can still receive its text.
  ticket(): number {
    return this.automatic ? this.revision : -1;
  }

  accept(ticket: number, effect?: Atmosphere, ambient: boolean = false, now: number = Date.now()): Atmosphere | undefined {
    if (!effect || !this.automatic || ticket !== this.revision) return undefined;
    if (ambient && (now < this.quietUntil || this.current || effect.type === RESET)) return undefined;
    const safe = validateEffect(effect);
    if (!safe) return undefined;
    this.quietUntil = now + 60000;
    this.play(safe);
    return this.current;
  }

  dismiss(): void {
    this.quietUntil = Date.now() + 60000;
    this.reset();
  }

  private play(effect: Atmosphere): void {
    this.reset();
    if (effect.type === RESET || effect.intensity === 0) return;
    this.current = effect;
    this.remaining = effect.duration;
    const end = Date.now() + effect.duration * 1000;
    this.timer = setInterval(() => {
      if (this.current !== effect) return;
      // Skip missed ticks under load and never extend a scene if the wall clock moves back.
      this.remaining = Math.min(this.remaining - 1, Math.max(0, Math.ceil((end - Date.now()) / 1000)));
      if (this.remaining === 0) this.finish();
    }, 1000);
  }

  private finish(): void {
    if (this.timer >= 0) clearInterval(this.timer);
    this.timer = -1;
    this.current = undefined;
    this.remaining = 0;
  }

  reset(): void {
    this.revision++;
    this.finish();
  }
}
