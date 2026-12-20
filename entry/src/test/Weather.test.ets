import { describe, it, expect } from '@ohos/hypium';
import { CITIES, City, describeWeather, parseWeather } from '../main/ets/model/Weather';
import { WeatherSource } from '../main/ets/service/WeatherService';
import { WeatherViewModel } from '../main/ets/viewmodel/WeatherViewModel';
import { liveLandscape, chinaMinute } from '../main/ets/model/Landscape';

class WeakNetwork implements WeatherSource {
  responses: ((value: string) => void)[] = [];
  cancelled: boolean = false;

  fetch(city: City): Promise<string> {
    return new Promise<string>((resolve) => {
      this.responses.push(resolve);
    });
  }

  cancel(): void {
    this.cancelled = true;
  }
}

function fixture(day: number, code: number): string {
  return '{"current":{"time":"2026-12-18T18:00","temperature_2m":16.7,' +
    '"relative_humidity_2m":93,"weather_code":' + code + ',"is_day":' + day +
    '},"daily":{"temperature_2m_max":[19.6],"temperature_2m_min":[12.9]}}';
}

export default function weatherTest() {
  describe('Weather', () => {
    it('solarClockDoesNotTurnFreezingClearSkiesIntoSnow', 0, () => {
      const data = fixture(1, 0).replace('16.7', '-12').replace('"daily":{',
        '"daily":{"sunrise":["2026-12-18T07:35"],"sunset":["2026-12-18T16:30"],');
      const report = parseWeather(data, '漠河');
      expect(liveLandscape(report, 450).scene).assertEqual('night');
      expect(liveLandscape(report, 460).phase).assertEqual('dawn');
      expect(liveLandscape(report, 720).scene).assertEqual('sun');
      expect(liveLandscape(report, 720).warmth < 0).assertTrue();
      expect(liveLandscape(report, 950).scene).assertEqual('sunset');
      expect(liveLandscape(report, 995).phase).assertEqual('twilight');
      expect(liveLandscape(report, 1150).scene).assertEqual('night');
      expect(chinaMinute(0)).assertEqual(480);
      expect(CITIES.length).assertEqual(104);
      expect(new Set<string>(CITIES.map((c: City) => c.name)).size).assertEqual(CITIES.length);
    });
    it('observedSnowWinsOverCloudsAndWindChangesCloudMotion', 0, () => {
      const raw = fixture(0, 3).replace('"is_day":0', '"is_day":0,"snowfall":0.2,"cloud_cover":85,' +
        '"apparent_temperature":-7,"wind_speed_10m":24,"wind_direction_10m":60');
      const report = parseWeather(raw, '阿勒泰');
      const sky = liveLandscape(report, 1320);
      expect(sky.scene).assertEqual('nightSnow');
      expect(liveLandscape(report, 730).scene).assertEqual('snow');
      expect(sky.reverse).assertTrue();
      expect(sky.drift > 1).assertTrue();
      expect(sky.clouds).assertEqual(0.85);
      expect(report.feels).assertEqual(-7);
      expect(parseWeather(raw.replace('0.2', 'null'), '阿勒泰').scene).assertEqual('nightCloud');
    });
    it('hourlyForecastSkipsEarlierAndInvalidRows', 0, () => {
      const data = fixture(1, 2).replace('"daily":{', '"hourly":{"time":["2026-12-18T18:00",' +
        '"2026-12-18T19:00","2026-12-18T20:00"],"temperature_2m":[11,10,null],"weather_code":[1,75,3],' +
        '"precipitation_probability":[0,87,0]},"daily":{');
      const report = parseWeather(data, '福州');
      expect(report.hourly.length).assertEqual(1);
      expect(report.hourly[0].chance).assertEqual(87);
      expect(report.hourly[0].description).assertEqual('大雪');
      expect(report.scene).assertEqual('cloud');
    });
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
      expect(parseWeather(fixture(1, 3), '北京').scene).assertEqual('overcast');
      expect(parseWeather(fixture(0, 1), '福州').scene).assertEqual('night');
      expect(parseWeather(fixture(1, 80), '厦门').scene).assertEqual('rain');
    });
    it('snowFogAndThunderHaveDifferentDayAndNightScenes', 0, () => {
      for (const code of [95, 96, 99]) {
        expect(parseWeather(fixture(1, code), '厦门').scene).assertEqual('storm');
        expect(parseWeather(fixture(0, code), '厦门').scene).assertEqual('nightStorm');
      }
      for (const code of [71, 73, 75, 77, 85, 86]) {
        expect(parseWeather(fixture(1, code), '北京').scene).assertEqual('snow');
        expect(parseWeather(fixture(0, code), '北京').scene).assertEqual('nightSnow');
      }
      expect(parseWeather(fixture(1, 45), '杭州').scene).assertEqual('fog');
      expect(parseWeather(fixture(0, 48), '杭州').scene).assertEqual('nightFog');
      expect(parseWeather(fixture(0, 3), '杭州').scene).assertEqual('nightCloud');
      expect(parseWeather(fixture(1, 2), '杭州').scene).assertEqual('cloud');
      expect(parseWeather(fixture(0, 999), '杭州').scene).assertEqual('nightCloud');
    });
    it('cacheSurvivesBrokenRefreshAndRecovers', 0, async () => {
      const net = new WeakNetwork();
      const vm = new WeatherViewModel(net);
      vm.report = parseWeather(fixture(1, 71), vm.city.name);
      const broken = vm.refresh();
      net.responses[0]('{"current":');
      await broken;
      expect(vm.failed).assertTrue();
      expect(vm.loading).assertFalse();
      expect(vm.report?.scene).assertEqual('snow');
      const retry = vm.refresh();
      net.responses[1](fixture(1, 95));
      await retry;
      expect(vm.failed).assertFalse();
      expect(vm.report?.scene).assertEqual('storm');
    });
    it('slowResponseAndClosedPageCannotOverwriteNewCity', 0, async () => {
      const net = new WeakNetwork();
      const vm = new WeatherViewModel(net);
      const slow = vm.refresh();
      vm.city = CITIES[1];
      const next = vm.refresh();
      net.responses[1](fixture(1, 0));
      await next;
      net.responses[0](fixture(0, 95));
      await slow;
      expect(vm.report?.city).assertEqual(CITIES[1].name);
      expect(vm.report?.scene).assertEqual('sun');
      const late = vm.refresh();
      vm.close();
      net.responses[2](fixture(0, 45));
      await late;
      expect(net.cancelled).assertTrue();
      expect(vm.report?.scene).assertEqual('sun');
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
