import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { Atmosphere, RESET, STARRY_SKY, SUNSHINE, SNOWFALL, THUNDERSTORM, MIST, validateEffect,
  FIREFLIES, METEORS, LANTERNS, RAINBOW, ACCENTS, requestedAccent, retouch, detailChange, moodEffect,
  FOREST, COAST, CELEBRATION, BLOSSOM, SUNSET, ambientScene, quietMessage, feelingScene, explicitScene, pacing, adjustment } from '../model/Atmosphere';
import { Theme } from '../constants/Theme';
import { stayStill, supportType } from '../model/Support';

@ObservedV2
export class AtmosphereViewModel {
  @Trace automatic: boolean = true;
  @Trace reduced: boolean = false;
  @Trace storageError: boolean = false;
  @Trace current: Atmosphere | undefined = undefined;
  @Trace remaining: number = 0;
  @Trace tempo: number = 1;
  private prefs?: preferences.Preferences;
  private timer: number = -1;
  private revision: number = 0;
  private lastAuto: string = '';
  private lastAutoAt: number = 0;
  private mutedUntil: number = 0;
  private quietUntil: number = 0;
  private recent?: Atmosphere;
  private recentUntil: number = 0;
  private holdForTurn: boolean = false;

  @Computed
  get ink(): string {
    if (!this.current) return Theme.accent;
    if (this.current.type === LANTERNS) return '#874338';
    if (this.current.type === FIREFLIES) return '#76412B';
    if (this.current.type === METEORS) return '#3F4178';
    if (this.current.type === RAINBOW) return '#226768';
    if (this.current.type === FOREST) return '#275D4F';
    if (this.current.type === BLOSSOM) return '#934C66';
    if (this.current.type === SUNSET) return '#8D463F';
    if (this.current.type === CELEBRATION) return '#824566';
    if (this.current.type === COAST) return '#176578';
    if (this.current.type === STARRY_SKY) return '#30365F';
    if (this.current.type === THUNDERSTORM) return '#464171';
    if (this.current.type === SNOWFALL) return '#315B75';
    if (this.current.type === MIST) return '#43695D';
    return this.current.type === SUNSHINE ? '#885435' : '#365E80';
  }

  @Computed
  get paper(): string {
    if (!this.current) return Theme.white;
    if (this.current.type === LANTERNS || this.current.type === FIREFLIES) return '#FFF6DF';
    if (this.current.type === METEORS) return '#F4F1FF';
    if (this.current.type === RAINBOW) return '#F1FFF9';
    if (this.current.type === FOREST) return '#F1FCED';
    if (this.current.type === BLOSSOM) return '#FFF4F7';
    if (this.current.type === SUNSET) return '#FFF2E6';
    if (this.current.type === CELEBRATION) return '#FFF8DB';
    if (this.current.type === COAST) return '#EEFCFF';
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

  // A normal send ends the previous canvas immediately. Relative edits use
  // the existing composition. Only an explicit time limit starts a timer.
  beginTurn(text: string): number {
    const keep = /保持原样|(?:背景|画面|氛围)(?:就)?(?:别动|不变|不换|照旧)|(?:不|不用|不要|别)(?:再)?(?:换|改|动)(?:背景|画面|氛围)/.test(text);
    const edit = adjustment(text) !== 0 || !!pacing(text) || !!detailChange(text) ||
      (!!requestedAccent(text) && /加|添|放|点亮|飘|撒/.test(text));
    if (keep || edit) {
      this.revision++;
    } else {
      this.reset();
    }
    this.lastAuto = '';
    this.lastAutoAt = 0;
    this.quietUntil = 0;
    this.mutedUntil = 0;
    this.holdForTurn = !(explicitScene(text) && /\d{1,4}\s*秒/.test(text));
    return this.ticket();
  }

  accept(ticket: number, effect?: Atmosphere, ambient: boolean = false, now: number = Date.now()): Atmosphere | undefined {
    if (!effect || !this.automatic || ticket !== this.revision) return undefined;
    if (ambient && (now < this.quietUntil || this.current || effect.type === RESET)) return undefined;
    const safe = validateEffect(effect);
    if (!safe) return undefined;
    this.quietUntil = now + 60000;
    this.play(safe, now, safe.tempo);
    this.lastAuto = ambient ? safe.type : '';
    if (ambient) this.lastAutoAt = now;
    return this.current;
  }

  // Keep only the most recent visual choice on this screen. This also
  // covers a second message arriving after a short effect has faded away.
  adjust(ticket: number, direction: number, now: number = Date.now()): Atmosphere | undefined {
    if (!this.automatic || ticket !== this.revision || Math.abs(direction) !== 1) return undefined;
    const source = this.current ?? (now < this.recentUntil ? this.recent : undefined);
    const value = (source?.intensity ?? 0.85) + direction * 0.22;
    const next = retouch(source ?? new Atmosphere('live'), '');
    next.intensity = Math.max(0.08, Math.min(1, Math.round(value * 100) / 100));
    this.quietUntil = now + 60000;
    this.play(next, now, source ? this.tempo : 1);
    return next;
  }

  respond(ticket: number, text: string, suggested?: Atmosphere, ambient: boolean = false,
    now: number = Date.now(), support?: string): Atmosphere | undefined {
    if (!this.automatic || ticket !== this.revision) return undefined;
    if (ambient && supportType(support) && !explicitScene(text) && !adjustment(text) && !detailChange(text) && !pacing(text)) {
      if (stayStill(text) || !suggested || support === 'none' || suggested.type === THUNDERSTORM ||
        suggested.type === RESET) return undefined;
      return this.playResponse(ticket, suggested, now, true);
    }
    if (quietMessage(text)) return undefined;
    const direct = explicitScene(text);
    const accent = requestedAccent(text);
    const edit = detailChange(text);
    const previous = this.current ?? (now < this.recentUntil ? this.recent : undefined);
    if (edit || (previous && accent && direct === accent && /加|添|放|点亮|飘|撒/.test(text))) {
      const next = retouch(previous ?? new Atmosphere('live', 15, 0.92), edit, accent, text);
      this.quietUntil = now + 60000;
      this.play(next, now, previous ? this.tempo : 1);
      return next;
    }
    const delta = adjustment(text);
    if (delta) return this.adjust(ticket, delta, now);
    const pace = pacing(text);
    if (pace) {
      const recent = this.current ?? (now < this.recentUntil ? this.recent : undefined);
      const source = recent ?? new Atmosphere('live', 15, 0.9);
      const rate = (recent ? this.tempo : 1) * (pace === 'slower' ? 0.68 : (pace === 'faster' ? 1.45 : 1));
      const next = retouch(source, '');
      if (pace === 'longer') next.duration = Math.min(30, source.duration + 10);
      this.quietUntil = now + 60000;
      this.play(next, now, Math.max(0.4, Math.min(2, rate)));
      return next;
    }
    if (direct || (suggested && !ambient)) {
      const selected = direct && direct !== suggested?.type ? new Atmosphere(direct) : suggested;
      if (direct && selected) {
        const seconds = text.match(/(\d{1,4})\s*秒/);
        if (seconds) selected.duration = Number(seconds[1]);
        if (accent) selected.accent = accent;
      }
      return this.accept(ticket, selected, false, now);
    }
    const cue = ambientScene(text);
    const feeling = feelingScene(text) || (ambient && suggested &&
      ([CELEBRATION, BLOSSOM, FOREST, COAST].includes(suggested.type) || ACCENTS.includes(suggested.type)) ? suggested.type : '');
    if (feeling) {
      return this.playResponse(ticket, moodEffect(feeling, suggested), now, false);
    }
    if (suggested) return this.accept(ticket, suggested, true, now);
    return cue ? this.accept(ticket, new Atmosphere(cue, 15, 0.82), true, now) : undefined;
  }

  private playResponse(ticket: number, effect: Atmosphere, now: number, semantic: boolean): Atmosphere | undefined {
    const safe = validateEffect(effect);
    if (!safe || now < this.mutedUntil || (this.current && !this.lastAuto)) return undefined;
    const key = semantic ? safe.type + '/' + safe.accent + '/' + safe.secondary : safe.type;
    if (this.lastAuto === key && now - this.lastAutoAt < (semantic ? 22000 : 60000)) return undefined;
    if (this.lastAuto && now - this.lastAutoAt < 2500) return undefined;
    this.quietUntil = 0;
    this.finish();
    const applied = this.accept(ticket, safe, true, now);
    if (applied) this.lastAuto = key;
    return applied;
  }

  dismiss(): void {
    this.mutedUntil = Date.now() + 60000;
    this.quietUntil = this.mutedUntil;
    this.reset();
  }

  private play(effect: Atmosphere, now: number, rate: number = 1): void {
    this.revision++;
    this.finish();
    this.recent = undefined;
    this.recentUntil = 0;
    if (effect.type === RESET || effect.intensity === 0) return;
    this.lastAuto = '';
    this.tempo = rate;
    this.current = effect;
    this.recent = effect;
    this.recentUntil = now + 90000;
    if (this.holdForTurn) return;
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
    this.holdForTurn = false;
    this.revision++;
    this.tempo = 1;
    this.recent = undefined;
    this.recentUntil = 0;
    this.finish();
  }
}
