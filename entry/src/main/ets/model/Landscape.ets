import { Weather, weatherScene } from './Weather';

export class Landscape {
  scene: string = 'overcast';
  phase: string = 'day';
  warmth: number = 0;
  clouds: number = 0.4;
  drift: number = 1;
  reverse: boolean = false;
  density: number = 0.65;
}

// Open-Meteo uses Asia/Shanghai for every city in the picker.
export function chinaMinute(now: number): number {
  const clock = new Date(now + 8 * 3600000);
  return clock.getUTCHours() * 60 + clock.getUTCMinutes();
}

function minutes(time: string, fallback: number): number {
  return time ? Number(time.slice(0, 2)) * 60 + Number(time.slice(-2)) : fallback;
}

export function liveLandscape(report: Weather | undefined, minute: number): Landscape {
  const sky = new Landscape();
  const rise = minutes(report?.sunrise ?? '', 360);
  const set = minutes(report?.sunset ?? '', 1080);
  const day = minute >= rise && minute < set;
  sky.phase = !day ? (minute >= set && minute < set + 45 ? 'twilight' : 'night') :
    minute < rise + 75 ? 'dawn' : minute >= set - 75 ? 'dusk' : 'day';
  sky.scene = weatherScene(report?.description ?? '阴', day);
  if (sky.phase === 'dusk' && (sky.scene === 'sun' || sky.scene === 'cloud')) sky.scene = 'sunset';
  if (!report) return sky;
  const temperature = report.feels ?? report.temperature;
  sky.warmth = Math.max(-0.63, Math.min(0.58, (temperature - 18) / 36));
  sky.clouds = (report.cover ?? (report.description === '晴' ? 8 : 60)) / 100;
  sky.drift = 0.68 + Math.min(1.65, (report.wind ?? 8) / 22);
  sky.reverse = report.bearing !== undefined && report.bearing > 0 && report.bearing < 180;
  if (report.description.includes('雪')) {
    sky.density = report.description === '大雪' ? 1 : Math.min(1, 0.48 + (report.snow ?? 0.2) * 1.8);
  } else if (report.description.includes('雨')) {
    sky.density = report.description === '雷雨' ? 1 : Math.min(1, 0.42 + (report.precipitation ?? 0.4) * 0.45);
  }
  return sky;
}
