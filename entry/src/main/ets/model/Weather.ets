export class City {
  name: string;
  lat: number;
  lon: number;

  constructor(name: string, lat: number, lon: number) {
    this.name = name;
    this.lat = lat;
    this.lon = lon;
  }
}

export const CITIES: City[] = [
  new City('福州', 26.0753, 119.3061), new City('厦门', 24.48, 118.09),
  new City('泉州', 24.87, 118.68), new City('漳州', 24.51, 117.65),
  new City('宁德', 26.67, 119.55), new City('莆田', 25.45, 119.01),
  new City('龙岩', 25.08, 117.02), new City('南平', 27.33, 118.12),
  new City('三明', 26.26, 117.64), new City('北京', 39.90, 116.41),
  new City('上海', 31.23, 121.47), new City('广州', 23.13, 113.26),
  new City('深圳', 22.54, 114.06), new City('杭州', 30.27, 120.15),
  new City('成都', 30.57, 104.07), new City('重庆', 29.56, 106.55),
  new City('武汉', 30.59, 114.30), new City('南京', 32.06, 118.80),
  new City('长沙', 28.23, 112.94), new City('西安', 34.34, 108.94),
  new City('天津', 39.12, 117.20), new City('郑州', 34.75, 113.62),
  new City('合肥', 31.82, 117.23), new City('哈尔滨', 45.80, 126.53),
  new City('昆明', 25.04, 102.71), new City('南昌', 28.68, 115.86),
  new City('苏州', 31.30, 120.59), new City('青岛', 36.07, 120.38),
  new City('济南', 36.65, 117.12), new City('宁波', 29.87, 121.55),
  new City('大连', 38.91, 121.61), new City('沈阳', 41.81, 123.43)
];

export class Weather {
  city: string = '';
  description: string = '';
  temperature: number = 0;
  low: number = 0;
  high: number = 0;
  humidity: number = 0;
  time: string = '';
  scene: string = 'sun';
  forecast: ForecastDay[] = [];
}

export class ForecastDay {
  date: string = '';
  description: string = '';
  low: number = 0;
  high: number = 0;
  rainChance: number = -1;
}

interface CurrentConditions {
  time: string;
  temperature_2m: number;
  relative_humidity_2m: number;
  weather_code: number;
  is_day: number;
}

interface DayForecast {
  time?: string[];
  weather_code?: number[];
  precipitation_probability_max?: number[];
  temperature_2m_max: number[];
  temperature_2m_min: number[];
}

// The weather report is the source of truth for both the home and chat landscape.
export function weatherScene(description: string, daytime: boolean): string {
  if (description === '雷雨') return daytime ? 'storm' : 'nightStorm';
  if (description.includes('雪')) return daytime ? 'snow' : 'nightSnow';
  if (description.includes('雨')) return daytime ? 'rain' : 'nightRain';
  if (description === '雾') return daytime ? 'fog' : 'nightFog';
  if (description === '晴' || description === '晴间多云') return daytime ? 'sun' : 'night';
  if (!daytime) return 'nightCloud';
  return description === '多云' ? 'cloud' : 'overcast';
}

export function darkScene(scene: string): boolean {
  return scene.startsWith('night') || scene === 'storm';
}

// 旧版 Preferences 只存一天的高低温，缺少预报时保留当前实况。
function readForecast(daily: DayForecast): ForecastDay[] {
  const rows: ForecastDay[] = [];
  const dates = daily.time;
  const codes = daily.weather_code;
  const chances = daily.precipitation_probability_max;
  if (!Array.isArray(dates) || !Array.isArray(codes)) return rows;
  for (let i = 0; i < Math.min(dates.length, 3); i++) {
    const key = dates[i];
    const low = daily.temperature_2m_min[i];
    const high = daily.temperature_2m_max[i];
    if (typeof key !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(key) ||
      !Number.isInteger(codes[i]) || !Number.isFinite(low) || !Number.isFinite(high) || low > high) continue;
    const row = new ForecastDay();
    row.date = key;
    row.description = describeWeather(codes[i]);
    row.low = Math.round(low);
    row.high = Math.round(high);
    if (Array.isArray(chances) && Number.isFinite(chances[i]) && chances[i] >= 0 && chances[i] <= 100) {
      row.rainChance = Math.round(chances[i]);
    }
    rows.push(row);
  }
  return rows;
}

interface WeatherPayload {
  current: CurrentConditions;
  daily: DayForecast;
}

// WMO 天气现象编码。无法识别时不伪造晴天。
export function describeWeather(code: number): string {
  if (code === 0) return '晴';
  if (code === 1) return '晴间多云';
  if (code === 2) return '多云';
  if (code === 3) return '阴';
  if (code === 45 || code === 48) return '雾';
  if (code >= 51 && code <= 57) return '毛毛雨';
  if (code === 61) return '小雨';
  if (code === 63) return '中雨';
  if (code === 65) return '大雨';
  if (code === 66 || code === 67) return '冻雨';
  if (code >= 71 && code <= 77) return '雪';
  if (code >= 80 && code <= 82) return '阵雨';
  if (code === 85 || code === 86) return '阵雪';
  if (code === 95 || code === 96 || code === 99) return '雷雨';
  return '天气未知';
}

export function parseWeather(payload: string, city: string): Weather {
  const response = JSON.parse(payload) as WeatherPayload;
  const now = response.current;
  const daily = response.daily;
  if (!now || !daily || typeof now.time !== 'string' ||
    !/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}/.test(now.time) ||
    !Number.isFinite(now.temperature_2m) || !Number.isFinite(now.relative_humidity_2m) ||
    now.relative_humidity_2m < 0 || now.relative_humidity_2m > 100 ||
    !Number.isInteger(now.weather_code) || (now.is_day !== 0 && now.is_day !== 1) ||
    !Array.isArray(daily.temperature_2m_max) || !Array.isArray(daily.temperature_2m_min) ||
    !Number.isFinite(daily.temperature_2m_max[0]) || !Number.isFinite(daily.temperature_2m_min[0]) ||
    daily.temperature_2m_min[0] > daily.temperature_2m_max[0]) {
    throw new Error('天气数据不完整');
  }
  const report = new Weather();
  report.city = city;
  report.description = describeWeather(now.weather_code);
  report.temperature = Math.round(now.temperature_2m);
  report.low = Math.round(daily.temperature_2m_min[0]);
  report.high = Math.round(daily.temperature_2m_max[0]);
  report.humidity = Math.round(now.relative_humidity_2m);
  report.time = now.time.slice(0, 16);
  report.forecast = readForecast(daily);
  report.scene = weatherScene(report.description, now.is_day === 1);
  return report;
}
