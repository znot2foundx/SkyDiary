import { Theme } from '../constants/Theme';
import { DiaryViewModel } from '../viewmodel/DiaryViewModel';
import { WeatherViewModel } from '../viewmodel/WeatherViewModel';
import { EditorArgs } from '../model/Diary';
import { dayKey } from '../utils/Calendar';
import { HomePage } from './HomePage';
import { DiaryList } from './DiaryList';
import { DiaryEditor } from './DiaryEditor';
import { DiaryDetail } from './DiaryDetail';
import { CityPage } from './CityPage';
import { ReviewPage } from './ReviewPage';
import { MyPage } from './MyPage';

@Entry
@ComponentV2
struct Index {
  @Local tab: number = 0;
  @Local today: string = dayKey();
  @Local vm: DiaryViewModel = new DiaryViewModel();
  @Local weather: WeatherViewModel = new WeatherViewModel();
  private stack: NavPathStack = new NavPathStack();

  aboutToAppear(): void {
    const context = this.getUIContext().getHostContext();
    if (context) {
      this.vm.load(context);
      this.weather.init(context);
    }
  }

  onPageShow(): void {
    this.today = dayKey();
    this.weather.resume();
  }

  private write(mood: number = 1): void {
    this.stack.pushPathByName('edit', new EditorArgs(0, mood, this.weather.snapshot()));
  }

  @Builder
  destination(name: string, param: Object) {
    if (name === 'edit') {
      DiaryEditor({ args: param as EditorArgs, vm: this.vm, stack: this.stack })
    } else if (name === 'detail') {
      DiaryDetail({ diaryId: param as number, vm: this.vm, stack: this.stack })
    } else if (name === 'cities') {
      CityPage({ vm: this.weather, stack: this.stack })
    }
  }

  @Builder
  tabItem(index: number, label: string, icon: Resource) {
    Column({ space: 4 }) {
      Image(icon).height(23).width(23).colorFilter(Theme.tint(this.tab === index ? Theme.accent : Theme.faint))
      Text(label).fontSize(12).fontWeight(this.tab === index ? FontWeight.Medium : FontWeight.Regular)
        .fontColor(this.tab === index ? Theme.accent : Theme.faint)
    }.height(60).layoutWeight(1).justifyContent(FlexAlign.Center)
    .accessibilityGroup(true).accessibilityText(label)
    .onClick(() => {
      this.today = dayKey();
      this.tab = index;
      if (index === 0) this.weather.resume();
    })
  }

  @Builder
  bottomBar() {
    Row() {
      this.tabItem(0, '今日', $r('app.media.ic_home'))
      this.tabItem(1, '日记', $r('app.media.ic_book'))
      Button({ type: ButtonType.Circle }) {
        Image($r('app.media.ic_write')).width(24).height(24).colorFilter(Theme.tint(Theme.white))
      }.height(50).width(50).backgroundColor(Theme.accent)
      .accessibilityText('写日记').onClick(() => this.write())
      this.tabItem(2, '心晴', $r('app.media.ic_chart'))
      this.tabItem(3, '我的', $r('app.media.ic_person'))
    }.width('100%').padding({ top: 4, bottom: 4 }).backgroundColor(Theme.white)
    .border({ width: { top: 1 }, color: Theme.line })
  }

  build() {
    Navigation(this.stack) {
      Column() {
        if (this.vm.loading) {
          LoadingProgress().color(Theme.accent).width(36).height(36)
        } else if (this.vm.failed) {
          Text('暂时无法打开本地日记').fontColor(Theme.ink).fontSize(18)
          Button('重新加载').backgroundColor(Theme.accent).margin({ top: 18 })
            .onClick(() => {
              const context = this.getUIContext().getHostContext();
              if (context) this.vm.load(context);
            })
        } else {
          Stack() {
            if (this.tab === 0) {
              HomePage({ weather: this.weather, entries: this.vm.entries, today: this.today,
                write: (mood: number) => this.write(mood),
                open: (id: number) => this.stack.pushPathByName('detail', id),
                cities: () => this.stack.pushPathByName('cities', 0),
                seeAll: () => this.tab = 1 })
            } else if (this.tab === 1) {
              DiaryList({ vm: this.vm, create: () => this.write(),
                open: (id: number) => this.stack.pushPathByName('detail', id) })
            } else if (this.tab === 2) {
              ReviewPage({ entries: this.vm.entries })
            } else {
              MyPage({ weather: this.weather, cities: () => this.stack.pushPathByName('cities', 0) })
            }
          }.width('100%').layoutWeight(1)
          this.bottomBar()
        }
      }.width('100%').height('100%').justifyContent(FlexAlign.Center).backgroundColor(Theme.paper)
    }.hideTitleBar(true).mode(NavigationMode.Stack).navDestination(this.destination)
  }
}
