import { Theme } from '../constants/Theme';
import { WeatherViewModel } from '../viewmodel/WeatherViewModel';
import { Diary } from '../model/Diary';
import { EmptyJournal, EntryCard, MoodPicker } from '../components/Common';
import { dayKey, prettyDay } from '../utils/Calendar';

const THOUGHTS: string[] = [
  '今天，有没有一刻让你舍不得按下快进？', '留一行字，给明天醒来的自己。',
  '最近一次笑出声，是因为什么？', '记下今天路过的一种颜色。',
  '此刻窗外的天空，像什么？', '今天，谁的哪句话留在了你心里？',
  '如果今天是一张照片，你想留下哪个画面？'
];

@ComponentV2
export struct HomePage {
  @Require @Param weather: WeatherViewModel;
  @Require @Param entries: Diary[];
  @Param today: string = dayKey();
  @Event write: (mood: number) => void = () => {};
  @Event open: (id: number) => void = () => {};
  @Event seeAll: () => void = () => {};
  @Event cities: () => void = () => {};

  private scene(): Resource {
    switch (this.weather.report?.scene) {
      case 'night': return $r('app.media.sky_night');
      case 'nightRain': return $r('app.media.sky_night_rain');
      case 'rain': return $r('app.media.sky_rain');
      case 'cloud': return $r('app.media.sky_cloud');
      default: return $r('app.media.sky_sun');
    }
  }

  private updateLabel(): string {
    const report = this.weather.report;
    if (this.weather.loading) return '更新中…';
    if (!report) return '点击重试';
    if (this.weather.failed || report.time.slice(0, 10) !== this.today) {
      return '缓存 ' + report.time.slice(5, 10) + ' ' + report.time.slice(11);
    }
    return report.time.slice(11) + ' 更新';
  }

  @Builder
  sky() {
    Stack() {
      Image(this.scene()).objectFit(ImageFit.Cover).width('100%').height('100%')
      Column() {
        Row({ space: 4 }) {
          Image($r('app.media.ic_place')).width(17).height(17).colorFilter(Theme.tint(Theme.white))
          Text(this.weather.city.name).fontColor(Theme.white).fontSize(16).fontWeight(FontWeight.Medium)
          Image($r('app.media.ic_right')).width(13).height(13).colorFilter(Theme.tint(Theme.white))
        }.height(38).onClick(() => this.cities()).accessibilityGroup(true).accessibilityText('切换城市')
        Blank()
        if (this.weather.report) {
          Row({ space: 10 }) {
            Text(this.weather.report.temperature + '°').fontSize(53).fontWeight(FontWeight.Medium)
              .fontColor(Theme.white)
            Text(this.weather.report.description).fontColor(Theme.white).fontSize(17).margin({ top: 14 })
          }
          Text(this.weather.report.low + '° / ' + this.weather.report.high + '°    湿度 ' +
            this.weather.report.humidity + '%').fontColor(Theme.white).fontSize(14)
        } else {
          Text(this.weather.loading ? '正在获取天气…' : '暂时无法获取天气')
            .fontSize(19).fontColor(Theme.white).fontWeight(FontWeight.Medium)
          Text(this.weather.loading ? '稍等一下' : '请检查网络后重试').fontSize(13).fontColor(Theme.white)
            .margin({ top: 6 })
        }
        Blank()
        Row() {
          Text('Open-Meteo').fontColor('#DDF4FC').fontSize(11)
          Blank()
          Row({ space: 6 }) {
            if (this.weather.loading) {
              LoadingProgress().width(15).height(15).color(Theme.white)
            } else {
              Image($r('app.media.ic_sync')).width(15).height(15).colorFilter(Theme.tint(Theme.white))
            }
            Text(this.updateLabel()).fontSize(12).fontColor(Theme.white)
          }.height(40).enabled(!this.weather.loading).onClick(() => this.weather.refresh())
          .accessibilityGroup(true).accessibilityText('刷新天气')
        }.width('100%')
      }.width('100%').height('100%').alignItems(HorizontalAlign.Start)
      .padding({ top: 10, bottom: 3, left: 19, right: 16 })
    }.width('100%').height(208).clip(true).borderRadius(Theme.corner)
    .backgroundColor('#3A6A83')
  }

  build() {
    Scroll() {
      Column({ space: 13 }) {
        Row({ space: 10 }) {
          Image($r('app.media.app_icon')).width(36).height(36).borderRadius(12)
          Text('晴空日记').fontSize(24).fontWeight(FontWeight.Bold).fontColor(Theme.ink)
          Blank()
          Text(prettyDay(this.today)).fontSize(13).fontColor(Theme.soft)
        }.width('100%')
        this.sky()
        if (this.weather.failed && this.weather.report) {
          Text('天气更新失败，当前展示上次的记录。点右下角刷新重试。')
            .fontSize(13).fontColor(Theme.soft)
        }
        Column({ space: 10 }) {
          Text('今天心情怎么样？').fontSize(18).fontWeight(FontWeight.Bold).fontColor(Theme.ink)
          MoodPicker({ choose: this.write })
          Divider().color(Theme.line)
          Text(THOUGHTS[Number(this.today.slice(8)) % THOUGHTS.length])
            .fontSize(14).lineHeight(22).fontColor(Theme.soft).margin({ top: 3 })
        }.alignItems(HorizontalAlign.Start).width('100%').padding(15)
        .backgroundColor(Theme.white).borderRadius(Theme.corner)
        Row() {
          Text('最近日记').fontWeight(FontWeight.Bold).fontSize(19).fontColor(Theme.ink)
          Blank()
          Row({ space: 4 }) {
            Text('全部').fontColor(Theme.accent).fontSize(14)
            Image($r('app.media.ic_right')).width(15).height(15).colorFilter(Theme.tint(Theme.accent))
          }.height(36).onClick(() => this.seeAll())
        }.width('100%')
        if (this.entries.length === 0) {
          EmptyJournal({ action: () => this.write(1) })
        } else {
          ForEach(this.entries.slice(0, 3), (entry: Diary) => {
            EntryCard({ entry: entry, open: this.open })
          }, (entry: Diary) => entry.id + '-' + entry.updatedAt)
        }
      }.padding({ left: Theme.edge, right: Theme.edge, top: 20, bottom: 22 }).width('100%')
    }.height('100%').width('100%').align(Alignment.Top).scrollBar(BarState.Off)
  }
}
