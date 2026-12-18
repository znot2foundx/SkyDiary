import { Theme } from '../constants/Theme';
import { WeatherViewModel } from '../viewmodel/WeatherViewModel';
import { Diary } from '../model/Diary';
import { prettyDay } from '../utils/Calendar';
import { PaperStack } from '../components/PaperStack';

@ComponentV2
export struct HomePage {
  @Require @Param weather: WeatherViewModel;
  @Require @Param entries: Diary[];
  @Require @Param today: string;
  @Event write: () => void = () => {};
  @Event open: (id: number) => void = () => {};
  @Event seeAll: () => void = () => {};
  @Event tag: (label: string) => void = () => {};
  @Event cities: () => void = () => {};
  @Event calendar: () => void = () => {};
  @Event forecast: () => void = () => {};

  private scene(): Resource {
    switch (this.weather.report?.scene) {
      case 'night': return $r('app.media.sky_night');
      case 'nightRain': return $r('app.media.sky_night_rain');
      case 'rain': return $r('app.media.sky_rain');
      case 'snow': return $r('app.media.sky_snow');
      case 'cloud': return $r('app.media.sky_cloud');
      default: return $r('app.media.sky_sun');
    }
  }

  private updateLabel(): string {
    const report = this.weather.report;
    if (this.weather.loading) return '更新中…';
    if (!report) return '点击重试';
    if (this.weather.failed || report.time.slice(0, 10) !== this.today) {
      return '缓存 ' + report.time.slice(5, 10) + ' ' + report.time.slice(11) + ' · 重试';
    }
    return report.time.slice(11) + ' 更新';
  }

  @Computed
  get ink(): string {
    return this.weather.report?.scene.startsWith('night') ? '#FFFCF1' : '#203D4C';
  }

  @Builder
  temperature() {
    Column({ space: 4 }) {
      Row() {
        Text('晴空日记').fontSize(16).letterSpacing(2).fontWeight(FontWeight.Medium).fontColor(this.ink)
        Blank()
        Row({ space: 4 }) {
          Image($r('app.media.ic_place')).width(16).height(16).colorFilter(Theme.tint(this.ink))
          Text(this.weather.city.name).fontSize(15).fontColor(this.ink)
          Image($r('app.media.ic_right')).width(13).height(13).colorFilter(Theme.tint(this.ink))
        }.height(42).onClick(() => this.cities()).accessibilityGroup(true).accessibilityText('切换城市')
      }.width('100%')
      Text(prettyDay(this.today)).fontSize(15).fontColor(this.ink).margin({ top: 10 })
      if (this.weather.report) {
        Column({ space: 4 }) {
          Row({ space: 7 }) {
            Text(this.weather.report.temperature + '°').fontSize(60).fontWeight(300).fontColor(this.ink)
            Text(this.weather.report.description).fontSize(20).fontColor(this.ink).margin({ top: 18 })
            Image($r('app.media.ic_right')).width(17).height(17).margin({ top: 18 }).colorFilter(Theme.tint(this.ink))
          }
          Text(this.weather.report.low + '° / ' + this.weather.report.high + '°    湿度 ' +
            this.weather.report.humidity + '%').fontColor(this.ink).fontSize(14)
        }.alignItems(HorizontalAlign.Start).onClick(() => this.forecast())
        .accessibilityGroup(true).accessibilityDescription('查看三日预报')
      } else {
        Text(this.weather.loading ? '正在获取天气…' : '暂时无法获取天气')
          .fontSize(22).fontColor(this.ink).margin({ top: 18 })
        if (!this.weather.loading) {
          Text('请检查网络连接').fontSize(14).fontColor(this.ink)
        }
      }
      Row({ space: 6 }) {
        if (this.weather.loading) {
          LoadingProgress().width(14).height(14).color(this.ink)
        } else {
          Image($r('app.media.ic_sync')).width(14).height(14).colorFilter(Theme.tint(this.ink))
        }
        Text(this.updateLabel()).fontSize(12).fontColor(this.ink)
      }.height(36).enabled(!this.weather.loading).onClick(() => this.weather.refresh())
      .accessibilityGroup(true).accessibilityText('刷新天气')
    }.width('100%').alignItems(HorizontalAlign.Start).padding({ left: 24, top: 7, right: 20 })
  }

  @Builder
  pullTab() {
    Column({ space: 3 }) {
      Image($r('app.media.ic_calendar')).width(19).height(19).colorFilter(Theme.tint(Theme.accent))
      Text('日').fontSize(15).fontColor(Theme.ink)
      Text('历').fontSize(15).fontColor(Theme.ink)
      Image($r('app.media.ic_right')).width(12).height(12).colorFilter(Theme.tint(Theme.accent))
    }.width(43).height(105).backgroundColor('#F4FFFFF9').justifyContent(FlexAlign.Center)
    .borderRadius({ topRight: 18, bottomRight: 18 }).shadow({ radius: 11, color: '#302D4B52', offsetX: 2 })
    .onClick(() => this.calendar()).accessibilityGroup(true).accessibilityText('打开日历')
    .gesture(PanGesture({ direction: PanDirection.Right, distance: 14 }).onActionEnd(() => this.calendar()))
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Image(this.scene()).width('100%').height('100%').objectFit(ImageFit.Fill)
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
      this.temperature()
      Column() {
        Blank().height('30%').constraintSize({ minHeight: 227 })
        this.pullTab()
      }.alignItems(HorizontalAlign.Start).width(43).height('100%')
      Column() {
        Blank()
        Row() {
          Blank()
          Row({ space: 6 }) {
            Image($r('app.media.ic_write')).width(17).height(17).colorFilter(Theme.tint(Theme.accent))
            Text('写日记').fontSize(14).fontColor(Theme.ink).fontWeight(FontWeight.Medium)
          }.height(40).padding({ left: 15, right: 15 }).backgroundColor('#F7FFFFFA')
          .borderRadius(20).shadow({ radius: 8, color: '#1830454D', offsetY: 2 })
          .onClick(() => this.write()).accessibilityGroup(true)
        }.width('100%').padding({ right: 19, bottom: 9 })
        Column() {
          PaperStack({ entries: this.entries, today: this.today, weather: this.weather.snapshot(),
            write: this.write, open: this.open, seeAll: this.seeAll, tag: this.tag })
        }.width('100%').height('25%').constraintSize({ minHeight: 174, maxHeight: 228 })
        .padding({ left: 18, right: 18 })
        Row().height(75)
      }.width('100%').height('100%').hitTestBehavior(HitTestMode.Transparent)
    }.width('100%').height('100%')
  }
}
