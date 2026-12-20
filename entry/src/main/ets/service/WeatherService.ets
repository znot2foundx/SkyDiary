import { http } from '@kit.NetworkKit';
import { City } from '../model/Weather';

export interface WeatherSource {
  fetch(city: City): Promise<string>;
  cancel(): void;
}

export class WeatherService implements WeatherSource {
  private active?: http.HttpRequest;

  cancel(): void {
    const client = this.active;
    this.active = undefined;
    client?.destroy();
  }

  async fetch(city: City): Promise<string> {
    this.cancel();
    const url = 'https://api.open-meteo.com/v1/forecast?latitude=' + city.lat + '&longitude=' + city.lon +
      '&current=temperature_2m,relative_humidity_2m,weather_code,is_day,apparent_temperature,cloud_cover,' +
      'wind_speed_10m,wind_direction_10m,precipitation,snowfall' +
      '&daily=temperature_2m_max,temperature_2m_min,weather_code,precipitation_probability_max,sunrise,sunset' +
      '&hourly=temperature_2m,weather_code,precipitation_probability' +
      '&timezone=Asia%2FShanghai&forecast_days=3';
    const client = http.createHttp();
    this.active = client;
    try {
      const response = await client.request(url, {
        method: http.RequestMethod.GET,
        expectDataType: http.HttpDataType.STRING,
        usingCache: false,
        connectTimeout: 6000,
        readTimeout: 8000
      });
      if (response.responseCode === 429) throw new Error('天气服务繁忙');
      if (response.responseCode !== 200 || typeof response.result !== 'string') {
        throw new Error('天气服务暂时不可用');
      }
      return response.result;
    } catch (err) {
      if (err.code === 2300028) throw new Error('天气更新超时');
      if (err.message === '天气服务繁忙') throw new Error('天气服务繁忙');
      throw new Error('天气更新失败');
    } finally {
      if (this.active === client) this.cancel();
    }
  }
}
