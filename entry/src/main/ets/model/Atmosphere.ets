export const SUNSHINE: string = 'sunshine';
export const LIGHT_RAIN: string = 'light_rain';
export const STARRY_SKY: string = 'starry_sky';
export const RESET: string = 'reset';
export const PREVIEW_SECONDS: number = 15;

export interface EffectSuggestion {
  type: string;
  duration?: number;
  intensity?: number;
}

export class Atmosphere implements EffectSuggestion {
  type: string;
  duration: number;
  intensity: number;

  constructor(type: string, duration: number = PREVIEW_SECONDS, intensity: number = 0.7) {
    this.type = type;
    this.duration = duration;
    this.intensity = intensity;
  }
}

// The relay is not a trust boundary. Never pass a raw model object to ArkUI.
export function validateEffect(input?: EffectSuggestion): Atmosphere | undefined {
  if (!input || typeof input !== 'object' || Array.isArray(input) ||
    Object.keys(input).some((key: string) => !['type', 'duration', 'intensity'].includes(key))) return undefined;
  if (![SUNSHINE, LIGHT_RAIN, STARRY_SKY, RESET].includes(input.type)) return undefined;
  const seconds = input.duration === undefined ? PREVIEW_SECONDS : input.duration;
  const intensity = input.intensity === undefined ? 0.7 : input.intensity;
  if (!Number.isFinite(seconds) || !Number.isFinite(intensity)) return undefined;
  return new Atmosphere(input.type, Math.min(30, Math.max(5, Math.round(seconds))),
    Math.min(1, Math.max(0, intensity)));
}
