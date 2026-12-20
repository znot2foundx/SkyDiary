import { skyIcon, TopBar } from '../components/Common';
import { Theme } from '../constants/Theme';
import { weatherKind } from '../model/Sky';
import { ForecastDay, HourForecast, windLabel } from '../model/Weather';
import { prettyDay } from '../utils/Calendar';
import { WeatherViewModel } from '../viewmodel/WeatherViewModel';

@ComponentV2
export struct ForecastPage {
  @Require @Param vm: WeatherViewModel;
  @Require @Param stack: NavPathStack;

  private hourIcon(hour: HourForecast): Resource {
    const time = hour.time.slice(11);
    const daylight = time >= (this.vm.report?.sunrise || '06:00') && time < (this.vm.report?.sunset || '18:00');
    if (!daylight && hour.description === '晴') return $r('app.media.weather_moon');
    if (!daylight && weatherKind(hour.description) === '多云') return $r('app.media.weather_cloud');
    return skyIcon(weatherKind(hour.description));
  }

  build() {
    NavDestination() {
      Column() {
        Row() {
          TopBar({ title: '三日预报', back: () => this.stack.pop() })
          Blank()
          Button(this.vm.city.name + '  ›').fontSize(15).backgroundColor(Theme.mint).fontColor(Theme.accent)
            .onClick(() => this.stack.pushPathByName('cities', 0))
        }.width('100%').padding({ left: 5, right: 18, top: 8, bottom: 8 })
        Scroll() {
          Column({ space: 16 }) {
            if (this.vm.report) {
              Column({ space: 8 }) {
                Text(this.vm.report.temperature + '°  ' + this.vm.report.description).fontSize(35)
                  .fontColor(Theme.ink)
                Text('湿度 ' + this.vm.report.humidity + '%' + (this.vm.report.feels !== undefined ?
                  '   ·   体感 ' + Math.round(this.vm.report.feels) + '°' : '') + (this.vm.report.cover !== undefined ?
                  '   ·   云量 ' + this.vm.report.cover + '%' : '')).fontSize(14).fontColor(Theme.ink)
                if (this.vm.report.wind !== undefined) {
                  Text(windLabel(this.vm.report.wind, this.vm.report.bearing) + (this.vm.report.precipitation !== undefined ?
                    '   ·   降水 ' + this.vm.report.precipitation + ' mm' : '') + ((this.vm.report.snow ?? 0) > 0 ?
                    '   ·   降雪 ' + this.vm.report.snow + ' cm' : '')).fontSize(14).fontColor(Theme.ink)
                }
                if (this.vm.report.sunrise && this.vm.report.sunset) {
                  Text('日出 ' + this.vm.report.sunrise + '   ·   日落 ' + this.vm.report.sunset).fontSize(14).fontColor(Theme.ink)
                }
                Text((this.vm.failed ? '上次缓存  ' : '数据时间  ') + this.vm.report.time.replace('T', ' '))
                  .fontSize(13).fontColor(Theme.soft)
              }.alignItems(HorizontalAlign.Start).padding(20).width('100%').backgroundColor(Theme.mint)
              .borderRadius(Theme.corner)
              if (this.vm.report.hourly.length > 0) {
                Column({ space: 13 }) {
                  Text('未来 6 小时').fontSize(16).fontWeight(FontWeight.Medium).fontColor(Theme.ink)
                  Scroll() {
                    Row({ space: 11 }) {
                      ForEach(this.vm.report.hourly, (hour: HourForecast) => {
                        Column({ space: 6 }) {
                          Text(hour.time.slice(11)).fontSize(12).fontColor(Theme.soft)
                          Image(this.hourIcon(hour)).width(25).height(25)
                          Text(hour.temperature + '°').fontSize(16).fontColor(Theme.ink)
                          Text(hour.description).fontSize(12).fontColor(Theme.soft)
                          Text(hour.chance >= 0 ? hour.chance + '%' : '—').fontSize(12).fontColor(Theme.accent)
                        }.width(50)
                      }, (hour: HourForecast) => JSON.stringify(hour))
                    }
                  }.scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off).width('100%')
                  Text('左右滑动查看  ·  百分比为降水概率').fontSize(12).fontColor(Theme.soft)
                }.width('100%').alignItems(HorizontalAlign.Start).padding(16).backgroundColor(Theme.white).borderRadius(18)
              }
              if (this.vm.report.forecast.length > 0) {
                ForEach(this.vm.report.forecast, (day: ForecastDay) => {
                  Row({ space: 12 }) {
                    Image(skyIcon(weatherKind(day.description))).width(35).height(35)
                    Column({ space: 7 }) {
                      Text(prettyDay(day.date)).fontSize(16).fontWeight(FontWeight.Medium).fontColor(Theme.ink)
                      Text(day.description + (day.rainChance < 0 ? '' : '  ·  降水概率 ' + day.rainChance + '%'))
                        .fontSize(13).fontColor(Theme.soft)
                    }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                    Text(day.low + '° / ' + day.high + '°').fontSize(16).fontColor(Theme.accent)
                  }.width('100%').padding(16).borderRadius(18).backgroundColor(Theme.white)
                }, (day: ForecastDay) => JSON.stringify(day))
              } else if (!this.vm.loading) {
                Text('当前缓存中没有预报，请刷新。').fontColor(Theme.soft).fontSize(14)
              }
            }
            if (this.vm.failed) {
              Text('天气更新失败，请检查网络后重试。').fontColor(Theme.red).fontSize(14)
            }
            Button(this.vm.loading ? '正在更新…' : '刷新天气').fontSize(15).height(42)
              .backgroundColor(Theme.accent).enabled(!this.vm.loading).onClick(() => this.vm.refresh())
            Text('Open-Meteo  ·  北京时间').fontColor(Theme.soft).fontSize(13)
          }.padding(18).width('100%')
        }.align(Alignment.Top).layoutWeight(1).scrollBar(BarState.Off)
      }.width('100%').height('100%').backgroundColor(Theme.paper)
    }.hideTitleBar(true)
  }
}
