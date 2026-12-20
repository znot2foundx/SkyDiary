import { LakeScene } from '../components/AtmosphereLayer';
import { darkScene, windLabel } from '../model/Weather';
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

  @Param visible: boolean = true;
  @Param reduced: boolean = false;
  @Local compact: boolean = false;
  @Local wide: boolean = false;

  private updateLabel(): string {
    const report = this.weather.report;
    if (this.weather.loading) return '更新中…';
    if (!report) return this.weather.failed ? this.weather.failure + ' · 重试' : '点击重试';
    if (this.weather.failed || report.time.slice(0, 10) !== this.today) {
      return (this.weather.failed ? this.weather.failure + ' · ' : '') +
        '缓存 ' + report.time.slice(5, 10) + ' ' + report.time.slice(11) + ' · 重试';
    }
    return report.time.slice(11) + ' 更新';
  }

  @Computed
  get ink(): string {
    return darkScene(this.weather.sky.scene) ? '#FFFCF1' : '#203D4C';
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
      Text(prettyDay(this.today)).fontSize(15).fontColor(this.ink).margin({ top: this.compact ? 0 : 10 })
      if (this.weather.report) {
        Column({ space: 4 }) {
          Row({ space: 7 }) {
            Text(this.weather.report.temperature + '°').fontSize(this.compact ? 40 : 60).fontWeight(300).fontColor(this.ink)
            Text(this.weather.report.description).fontSize(this.compact ? 16 : 20).fontColor(this.ink).margin({ top: this.compact ? 6 : 18 })
            Image($r('app.media.ic_right')).width(17).height(17).margin({ top: 18 }).colorFilter(Theme.tint(this.ink))
          }
          Text(this.weather.report.low + '° / ' + this.weather.report.high + '°    湿度 ' +
            this.weather.report.humidity + '%').fontColor(this.ink).fontSize(14)
          if (!this.compact && this.weather.report.feels !== undefined && this.weather.report.wind !== undefined) {
            Text('体感 ' + Math.round(this.weather.report.feels) + '°    ' +
              windLabel(this.weather.report.wind, this.weather.report.bearing)).fontSize(13).fontColor(this.ink)
          }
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
        Text(this.updateLabel()).fontSize(12).fontColor(this.ink).maxLines(2)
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
      Stack() {
        LakeScene({ scene: this.weather.sky.scene, sky: this.weather.sky, warmth: this.weather.sky.warmth,
          density: this.weather.sky.density, reduced: this.reduced,
          animate: this.visible })
      }.width('100%').height('100%').hitTestBehavior(HitTestMode.None)
        .backgroundColor(this.ink === '#FFFCF1' ? '#374D65' : '#ADC4CF')
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
      Column() {
        this.temperature()
      }.width(this.wide ? '49%' : '100%')
      Column() {
        Blank().height(this.compact ? '0%' : '30%').constraintSize({ minHeight: this.compact ? 183 : 248 })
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
        }.width(this.wide ? '51%' : '100%').height(this.wide ? '55%' : '25%')
        .constraintSize({ minHeight: this.compact ? 152 : 174, maxHeight: 228 }).alignSelf(ItemAlign.End)
        .padding({ left: 18, right: 18 })
        Row().height(75)
      }.width('100%').height('100%').hitTestBehavior(HitTestMode.Transparent)
    }.width('100%').height('100%').onAreaChange((_, area: Area) => {
      this.compact = Number(area.height) < 660;
      this.wide = Number(area.width) > Number(area.height) && Number(area.width) >= 610;
    })
  }
}
