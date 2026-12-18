import { http } from '@kit.NetworkKit';
import { City } from '../model/Weather';

export async function fetchWeather(city: City): Promise<string> {
  const url = 'https://api.open-meteo.com/v1/forecast?latitude=' + city.lat + '&longitude=' + city.lon +
    '&current=temperature_2m,relative_humidity_2m,weather_code,is_day' +
    '&daily=temperature_2m_max,temperature_2m_min,weather_code,precipitation_probability_max' +
    '&timezone=Asia%2FShanghai&forecast_days=3';
  const client = http.createHttp();
  try {
    const response = await client.request(url, {
      method: http.RequestMethod.GET,
      expectDataType: http.HttpDataType.STRING,
      usingCache: false,
      connectTimeout: 6000,
      readTimeout: 8000
    });
    if (response.responseCode !== 200 || typeof response.result !== 'string') {
      throw new Error('天气服务暂时不可用');
    }
    return response.result;
  } catch (err) {
    throw new Error('天气服务请求失败 ' + err.code);
  } finally {
    client.destroy();
  }
}
