import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { CITIES, City, Weather, parseWeather } from '../model/Weather';
import { WeatherService, WeatherSource } from '../service/WeatherService';
import { dayKey } from '../utils/Calendar';
import { Landscape, chinaMinute, liveLandscape } from '../model/Landscape';

@ObservedV2
export class WeatherViewModel {
  @Trace city: City = CITIES[0];
  @Trace report: Weather | undefined = undefined;
  @Trace loading: boolean = false;
  @Trace failed: boolean = false;
  @Trace failure: string = '';
  @Trace minute: number = chinaMinute(Date.now());

  @Computed
  get sky(): Landscape {
    return liveLandscape(this.report, this.minute);
  }
  private source: WeatherSource;

  constructor(source: WeatherSource = new WeatherService()) {
    this.source = source;
  }

  close(): void {
    this.generation++;
    this.source.cancel();
    this.loading = false;
  }
  @Trace storageError: boolean = false;
  private prefs?: preferences.Preferences;
  private generation: number = 0;
  private lastRequest: number = 0;

  init(context: common.Context): void {
    try {
      this.prefs = preferences.getPreferencesSync(context, { name: 'sky_preferences' });
      const selected = this.prefs.getSync('city', '') as string;
      this.city = CITIES.find((item: City) => item.name === selected) ?? CITIES[0];
    } catch {
      this.storageError = true;
    }
    this.loadCache();
    this.refresh();
  }

  private loadCache(): void {
    this.report = undefined;
    try {
      const cached = this.prefs?.getSync('weather_' + this.city.name, '') as string;
      if (cached) {
        this.report = parseWeather(cached, this.city.name);
      }
    } catch {
      // 损坏的缓存不影响重新联网请求。
      this.report = undefined;
    }
  }

  private async persist(key: string, value: string): Promise<void> {
    if (!this.prefs) return;
    try {
      this.prefs.putSync(key, value);
      await this.prefs.flush();
    } catch {
      this.storageError = true;
    }
  }

  select(city: City): void {
    if (city.name !== this.city.name) {
      this.city = city;
      this.persist('city', city.name);
      this.loadCache();
    }
    this.refresh();
  }

  resume(): void {
    this.minute = chinaMinute(Date.now());
    const age = Date.now() - this.lastRequest;
    if (!this.loading && this.lastRequest > 0 && (age < 0 || age >= (this.failed ? 60000 : 300000))) {
      this.refresh();
    }
  }

  snapshot(): string {
    const report = this.report;
    if (!report || report.time.slice(0, 10) !== dayKey() || report.description === '天气未知') return '';
    return report.city + '  ' + report.description + '  ' + report.temperature + '°C';
  }

  async refresh(): Promise<void> {
    this.minute = chinaMinute(Date.now());
    const city = this.city;
    const request = ++this.generation;
    this.lastRequest = Date.now();
    this.loading = true;
    this.failed = false;
    this.failure = '';
    try {
      const raw = await this.source.fetch(city);
      // 切换城市时，后到达的旧响应不能覆盖新城市的天气。
      if (request !== this.generation) return;
      this.report = parseWeather(raw, city.name);
      this.persist('weather_' + city.name, raw);
    } catch (err) {
      if (request === this.generation) {
        this.failed = true;
        this.failure = err.message === '天气更新超时' ? '天气更新超时' :
          (err.message === '天气服务繁忙' ? '天气服务繁忙' : '天气更新失败');
        hilog.warn(0x0000, 'SkyDiary', '天气请求未完成');
      }
    } finally {
      if (request === this.generation) this.loading = false;
    }
  }
}
