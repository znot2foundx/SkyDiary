import { describe, it, expect } from '@ohos/hypium';
import { describeWeather, parseWeather } from '../main/ets/model/Weather';

function fixture(day: number, code: number): string {
  return '{"current":{"time":"2026-12-18T18:00","temperature_2m":16.7,' +
    '"relative_humidity_2m":93,"weather_code":' + code + ',"is_day":' + day +
    '},"daily":{"temperature_2m_max":[19.6],"temperature_2m_min":[12.9]}}';
}

export default function weatherTest() {
  describe('Weather', () => {
    it('currentAndDaily', 0, () => {
      const result = parseWeather(fixture(0, 3), '福州');
      expect(result.temperature).assertEqual(17);
      expect(result.low).assertEqual(13);
      expect(result.high).assertEqual(20);
      expect(result.time).assertEqual('2026-12-18T18:00');
      expect(result.city).assertEqual('福州');
    });
    it('weatherCodes', 0, () => {
      expect(describeWeather(61)).assertEqual('小雨');
      expect(describeWeather(95)).assertEqual('雷雨');
      expect(describeWeather(45)).assertEqual('雾');
      expect(describeWeather(999)).assertEqual('天气未知');
    });
    it('forecastAndOlderCache', 0, () => {
      const legacy = fixture(1, 3);
      expect(parseWeather(legacy, '福州').forecast.length).assertEqual(0);
      const updated = legacy.replace('"daily":{', '"daily":{"time":["2026-12-18"],"weather_code":[80],' +
        '"precipitation_probability_max":[67],');
      expect(parseWeather(updated, '福州').forecast[0].description).assertEqual('阵雨');
      expect(parseWeather(updated, '福州').forecast[0].rainChance).assertEqual(67);
      expect(parseWeather(updated.replace('[67]', '[null]'), '福州').forecast[0].rainChance).assertEqual(-1);
    });
    it('dayAndNightArtwork', 0, () => {
      expect(parseWeather(fixture(0, 61), '福州').scene).assertEqual('nightRain');
      expect(parseWeather(fixture(1, 0), '泉州').scene).assertEqual('sun');
      expect(parseWeather(fixture(1, 3), '北京').scene).assertEqual('cloud');
      expect(parseWeather(fixture(0, 1), '福州').scene).assertEqual('night');
      expect(parseWeather(fixture(1, 80), '厦门').scene).assertEqual('rain');
    });
    it('rejectBrokenResponse', 0, () => {
      let rejected: number = 0;
      for (const raw of ['{}', 'error', fixture(1, 3).replace('16.7', 'null')]) {
        try {
          parseWeather(raw, '福州');
        } catch {
          rejected++;
        }
      }
      expect(rejected).assertEqual(3);
    });
  });
}
