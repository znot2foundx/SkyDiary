import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { Atmosphere, RESET, STARRY_SKY, SUNSHINE, SNOWFALL, THUNDERSTORM, MIST, validateEffect } from '../model/Atmosphere';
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
  private recent?: Atmosphere;
  private recentUntil: number = 0;

  @Computed
  get ink(): string {
    if (!this.current) return Theme.accent;
    if (this.current.type === STARRY_SKY) return '#30365F';
    if (this.current.type === THUNDERSTORM) return '#464171';
    if (this.current.type === SNOWFALL) return '#315B75';
    if (this.current.type === MIST) return '#43695D';
    return this.current.type === SUNSHINE ? '#885435' : '#365E80';
  }

  @Computed
  get paper(): string {
    if (!this.current) return Theme.white;
    if (this.current.type === STARRY_SKY || this.current.type === THUNDERSTORM) return '#F3F2FF';
    if (this.current.type === SNOWFALL) return '#F3FBFF';
    if (this.current.type === MIST) return '#EFFAF0';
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
    this.play(safe, now);
    return this.current;
  }

  // Keep only the most recent visual choice on this screen. This also
  // covers a second message arriving after a short effect has faded away.
  adjust(ticket: number, direction: number, now: number = Date.now()): Atmosphere | undefined {
    if (!this.automatic || ticket !== this.revision || Math.abs(direction) !== 1) return undefined;
    const source = this.current ?? (now < this.recentUntil ? this.recent : undefined);
    const value = (source?.intensity ?? 0.85) + direction * 0.22;
    const next = new Atmosphere(source?.type ?? 'live', source?.duration ?? 15,
      Math.max(0.08, Math.min(1, Math.round(value * 100) / 100)));
    this.quietUntil = now + 60000;
    this.play(next, now);
    return next;
  }

  dismiss(): void {
    this.quietUntil = Date.now() + 60000;
    this.reset();
  }

  private play(effect: Atmosphere, now: number): void {
    this.reset();
    if (effect.type === RESET || effect.intensity === 0) return;
    this.current = effect;
    this.recent = effect;
    this.recentUntil = now + 90000;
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
    this.recent = undefined;
    this.recentUntil = 0;
    this.finish();
  }
}
