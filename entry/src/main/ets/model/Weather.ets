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
  new City('大连', 38.91, 121.61), new City('沈阳', 41.81, 123.43),
  new City('长春', 43.82, 125.32), new City('齐齐哈尔', 47.35, 123.92),
  new City('牡丹江', 44.55, 129.63), new City('漠河', 52.97, 122.54),
  new City('大庆', 46.59, 125.1), new City('吉林', 43.84, 126.55),
  new City('延吉', 42.89, 129.51), new City('长白山', 42.41, 128.11),
  new City('鞍山', 41.11, 122.99), new City('丹东', 40.13, 124.39),
  new City('呼和浩特', 40.84, 111.75), new City('海拉尔', 49.21, 119.74),
  new City('包头', 40.66, 109.84), new City('乌鲁木齐', 43.83, 87.62),
  new City('阿勒泰', 47.85, 88.14), new City('喀什', 39.47, 75.99),
  new City('伊宁', 43.91, 81.32), new City('拉萨', 29.65, 91.12),
  new City('林芝', 29.65, 94.36), new City('西宁', 36.62, 101.78),
  new City('兰州', 36.06, 103.83), new City('敦煌', 40.14, 94.66),
  new City('银川', 38.49, 106.23), new City('太原', 37.87, 112.55),
  new City('大同', 40.08, 113.3), new City('石家庄', 38.04, 114.51),
  new City('张家口', 40.82, 114.89), new City('秦皇岛', 39.94, 119.6),
  new City('洛阳', 34.62, 112.45), new City('开封', 34.8, 114.31),
  new City('烟台', 37.46, 121.45), new City('威海', 37.51, 122.12),
  new City('潍坊', 36.71, 119.16), new City('徐州', 34.2, 117.28),
  new City('无锡', 31.49, 120.31), new City('扬州', 32.39, 119.41),
  new City('常州', 31.81, 119.97), new City('南通', 31.98, 120.89),
  new City('温州', 27.99, 120.7), new City('绍兴', 30, 120.58),
  new City('嘉兴', 30.75, 120.76), new City('金华', 29.08, 119.65),
  new City('黄山', 29.71, 118.34), new City('芜湖', 31.35, 118.43),
  new City('景德镇', 29.27, 117.18), new City('赣州', 25.83, 114.93),
  new City('宜昌', 30.69, 111.29), new City('襄阳', 32.01, 112.12),
  new City('张家界', 29.12, 110.48), new City('岳阳', 29.36, 113.13),
  new City('贵阳', 26.65, 106.63), new City('遵义', 27.72, 106.93),
  new City('丽江', 26.87, 100.23), new City('大理', 25.61, 100.27),
  new City('西双版纳', 22.01, 100.8), new City('香格里拉', 27.83, 99.7),
  new City('绵阳', 31.47, 104.68), new City('康定', 30.05, 101.96),
  new City('南宁', 22.82, 108.37), new City('桂林', 25.27, 110.29),
  new City('北海', 21.48, 109.12), new City('珠海', 22.27, 113.58),
  new City('佛山', 23.02, 113.12), new City('东莞', 23.02, 113.75),
  new City('汕头', 23.35, 116.68), new City('海口', 20.04, 110.34),
  new City('三亚', 18.25, 109.51), new City('香港', 22.32, 114.17),
  new City('澳门', 22.2, 113.55), new City('台北', 25.03, 121.57),
  new City('高雄', 22.63, 120.3), new City('平潭', 25.5, 119.79)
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
  hourly: HourForecast[] = [];
  sunrise: string = '';
  sunset: string = '';
  feels?: number;
  cover?: number;
  wind?: number;
  bearing?: number;
  snow?: number;
  precipitation?: number;
}

export class HourForecast {
  time: string = '';
  temperature: number = 0;
  description: string = '';
  chance: number = -1;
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
  apparent_temperature?: number;
  cloud_cover?: number;
  wind_speed_10m?: number;
  wind_direction_10m?: number;
  precipitation?: number;
  snowfall?: number;
}

interface HourPayload {
  time?: string[];
  weather_code?: number[];
  temperature_2m?: number[];
  precipitation_probability?: number[];
}

interface DayForecast {
  sunrise?: string[];
  sunset?: string[];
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
  hourly?: HourPayload;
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
  if (code === 71) return '小雪';
  if (code === 73) return '中雪';
  if (code === 75) return '大雪';
  if (code === 77) return '雪粒';
  if (code >= 80 && code <= 82) return '阵雨';
  if (code === 85 || code === 86) return '阵雪';
  if (code === 95 || code === 96 || code === 99) return '雷雨';
  return '天气未知';
}

function finiteReading(value: number | undefined, low: number, high: number): number | undefined {
  return typeof value === 'number' && Number.isFinite(value) && value >= low && value <= high ? value : undefined;
}

function solarTime(rows?: string[]): string {
  if (!Array.isArray(rows) || typeof rows[0] !== 'string' || !/T(?:[01]\d|2[0-3]):[0-5]\d$/.test(rows[0])) return '';
  return rows[0].slice(-5);
}

function readHours(input: HourPayload | undefined, now: string): HourForecast[] {
  const rows: HourForecast[] = [];
  if (!input || !Array.isArray(input.time) || !Array.isArray(input.weather_code) ||
    !Array.isArray(input.temperature_2m)) return rows;
  for (let i = 0; i < input.time.length && rows.length < 6; i++) {
    const time = input.time[i];
    const temp = input.temperature_2m[i];
    const code = input.weather_code[i];
    if (typeof time !== 'string' || !/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$/.test(time) || time <= now ||
      !Number.isFinite(temp) || !Number.isInteger(code)) continue;
    const row = new HourForecast();
    row.time = time;
    row.temperature = Math.round(temp);
    row.description = describeWeather(code);
    row.chance = finiteReading(input.precipitation_probability?.[i], 0, 100) ?? -1;
    rows.push(row);
  }
  return rows;
}

export function windLabel(speed: number, bearing?: number): string {
  const point = bearing === undefined ? '' : ['北', '东北', '东', '东南', '南', '西南', '西', '西北'][Math.round(bearing / 45) % 8];
  return speed < 1 ? '静风' : point + '风 ' + Math.round(speed) + ' km/h';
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
  report.feels = finiteReading(now.apparent_temperature, -100, 90);
  report.cover = finiteReading(now.cloud_cover, 0, 100);
  report.wind = finiteReading(now.wind_speed_10m, 0, 500);
  report.bearing = finiteReading(now.wind_direction_10m, 0, 360);
  report.snow = finiteReading(now.snowfall, 0, 500);
  report.precipitation = finiteReading(now.precipitation, 0, 500);
  if ((report.snow ?? 0) > 0 && !report.description.includes('雪') && report.description !== '雷雨') {
    report.description = report.description.includes('雨') ? '雨夹雪' : '雪';
  }
  report.sunrise = solarTime(daily.sunrise);
  report.sunset = solarTime(daily.sunset);
  report.hourly = readHours(response.hourly, now.time.slice(0, 16));
  report.temperature = Math.round(now.temperature_2m);
  report.low = Math.round(daily.temperature_2m_min[0]);
  report.high = Math.round(daily.temperature_2m_max[0]);
  report.humidity = Math.round(now.relative_humidity_2m);
  report.time = now.time.slice(0, 16);
  report.forecast = readForecast(daily);
  report.scene = weatherScene(report.description, now.is_day === 1);
  return report;
}
