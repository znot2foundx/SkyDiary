import { darkScene } from '../model/Weather';
import { Theme } from '../constants/Theme';
import { DiaryViewModel } from '../viewmodel/DiaryViewModel';
import { WeatherViewModel } from '../viewmodel/WeatherViewModel';
import { ChatViewModel } from '../viewmodel/ChatViewModel';
import { PersonalViewModel } from '../viewmodel/PersonalViewModel';
import { EditorArgs } from '../model/Diary';
import { JournalFilter } from '../model/Review';
import { TopBar } from '../components/Common';
import { dayKey } from '../utils/Calendar';
import { HomePage } from './HomePage';
import { DiaryList } from './DiaryList';
import { DiaryEditor } from './DiaryEditor';
import { DraftsPage } from './DraftsPage';
import { DiaryDetail } from './DiaryDetail';
import { CityPage } from './CityPage';
import { ForecastPage } from './ForecastPage';
import { TreeHolePage } from './TreeHolePage';
import { WritingPage } from './WritingPage';
import { JournalChatPage } from './JournalChatPage';
import { WritingArgs, WritingSource } from '../model/Writing';
import { ReviewPage } from './ReviewPage';
import { MyPage } from './MyPage';
import { ModelPage } from './ModelPage';
import { OfflinePage } from './OfflinePage';
import { Welcome } from '../components/Welcome';
import { CalendarDrawer } from '../components/CalendarDrawer';
import { KeyboardAvoidMode, window } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';

@Entry
@ComponentV2
struct Index {
  @Local tab: number = 0;
  @Local showCalendar: boolean = false;
  @Local guide: boolean = false;
  @Local starting: boolean = true;
  private disposed: boolean = false;
  @Local active: boolean = true;
  @Local rootVisible: boolean = true;
  @Local today: string = dayKey();
  @Local vm: DiaryViewModel = new DiaryViewModel();
  @Local weather: WeatherViewModel = new WeatherViewModel();
  @Local chat: ChatViewModel = new ChatViewModel();
  @Local personal: PersonalViewModel = new PersonalViewModel();
  private stack: NavPathStack = new NavPathStack();
  private clockId: number = -1;
  @Local insetTop: number = 0;
  @Local insetBottom: number = 0;
  @Local insetLeft: number = 0;
  @Local insetRight: number = 0;
  private main?: window.Window;
  private observeInsets = (): void => {
    if (!this.main) return;
    const ui = this.getUIContext();
    const status = this.main.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM);
    const cut = this.main.getWindowAvoidArea(window.AvoidAreaType.TYPE_CUTOUT);
    const nav = this.main.getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR);
    this.insetTop = ui.px2vp(Math.max(status.topRect.height, cut.topRect.height));
    this.insetBottom = ui.px2vp(Math.max(nav.bottomRect.height, status.bottomRect.height, cut.bottomRect.height));
    this.insetLeft = ui.px2vp(Math.max(nav.leftRect.width, status.leftRect.width, cut.leftRect.width));
    this.insetRight = ui.px2vp(Math.max(nav.rightRect.width, status.rightRect.width, cut.rightRect.width));
  };

  @Computed
  get skyEdge(): string {
    if (this.guide || !this.rootVisible || this.tab !== 0 || this.vm.loading || this.vm.failed) return this.personal.paper;
    switch (this.weather.sky.scene) {
      case 'night': return '#374F6B';
      case 'nightCloud': return '#36496A';
      case 'nightRain': return '#354961';
      case 'nightStorm': return '#182841';
      case 'nightSnow': return '#394C74';
      case 'nightFog': return '#3A4E67';
      case 'storm': return '#404E73';
      case 'rain': return '#91ACBD';
      case 'sunset': return '#EFB68A';
      case 'sun': return '#9EBED5';
      case 'snow': return '#A4BFD0';
      case 'fog': return '#A4B9BC';
      case 'cloud': return '#AEC6D0';
      default: return '#A6BECA';
    }
  }

  async aboutToAppear(): Promise<void> {
    this.getUIContext().setKeyboardAvoidMode(KeyboardAvoidMode.RESIZE);
    const context = this.getUIContext().getHostContext();
    if (context) {
      this.weather.init(context);
      this.personal.init(context);
      await Promise.all([this.vm.load(context), this.chat.init(context)]);
      if (this.disposed) return;
      if (!this.personal.guideDone && !this.vm.failed) {
        if (this.vm.entries.length || this.vm.drafts.length || this.chat.savedLabel || this.chat.book.threads.length ||
          this.personal.nickname) this.personal.finishGuide();
        else this.guide = true;
      }
    }
    this.starting = false;
  }

  onPageShow(): void {
    this.active = true;
    this.today = dayKey();
    this.weather.resume();
    this.updateStatus();
    this.stopClock();
    this.clockId = setInterval(() => {
      const now = dayKey();
      if (now !== this.today) {
        this.today = now;
        this.weather.refresh();
      } else {
        this.weather.resume();
      }
    }, 60000);
  }

  private stopClock(): void {
    if (this.clockId >= 0) clearInterval(this.clockId);
    this.clockId = -1;
  }

  onPageHide(): void {
    this.active = false;
    this.stopClock();
    this.chat.atmosphere.reset();
  }

  aboutToDisappear(): void {
    this.disposed = true;
    this.stopClock();
    this.chat.stop();
    this.weather.close();
    this.main?.off('avoidAreaChange', this.observeInsets);
    this.main = undefined;
  }

  @Monitor('tab', 'guide', 'rootVisible', 'weather.report', 'weather.minute', 'vm.loading', 'vm.failed')
  private async updateStatus(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (!context) return;
    try {
      const mainWindow = await window.getLastWindow(context);
      if (this.disposed) return;
      if (!this.main) {
        this.main = mainWindow;
        this.observeInsets();
        mainWindow.on('avoidAreaChange', this.observeInsets);
      }
      const dark = !this.guide && this.rootVisible && this.tab === 0 && !this.vm.loading && !this.vm.failed &&
        darkScene(this.weather.sky.scene);
      await mainWindow.setWindowSystemBarProperties({ statusBarContentColor: dark ? '#FFFFFF' : '#203A49' });
    } catch {
      hilog.warn(0x0000, 'SkyDiary', '保留系统状态栏颜色');
    }
  }

  onBackPress(): boolean {
    if (this.guide) {
      this.finishGuide('');
      return true;
    }
    if (this.showCalendar && this.stack.size() === 0) {
      this.setCalendar(false);
      return true;
    }
    return false;
  }

  private finishGuide(destination: string): void {
    if (!this.guide) return;
    this.guide = false;
    this.personal.finishGuide();
    this.tab = 0;
    if (destination === 'edit') this.write();
    else if (destination === 'offline') this.stack.pushPathByName('offline', 0);
  }

  private setCalendar(visible: boolean): void {
    this.today = dayKey();
    this.getUIContext().animateTo({ duration: 280, curve: Curve.EaseOut }, () => {
      this.showCalendar = visible;
    });
  }

  private write(date: string = dayKey()): void {
    this.stack.pushPathByName('edit', new EditorArgs(0, date, this.weather.snapshot()));
  }

  @Builder
  destination(name: string, param: Object) {
    if (name === 'edit') {
      DiaryEditor({ args: param as EditorArgs, vm: this.vm, stack: this.stack, atmosphere: this.chat.atmosphere, active: this.active,
        paper: this.personal.paper, live: this.weather.sky })
    } else if (name === 'filtered') {
      NavDestination() {
        Column() {
          Row() {
            TopBar({ title: '日记回看', back: () => this.stack.pop() })
          }.width('100%').padding(8)
          Column() {
            DiaryList({ vm: this.vm, initial: param as JournalFilter, nested: true,
              create: () => this.write((param as JournalFilter).date || dayKey()),
              open: (id: number) => this.stack.pushPathByName('detail', id) })
          }.layoutWeight(1)
        }.width('100%').height('100%').backgroundColor(this.personal.paper)
      }.hideTitleBar(true)
    } else if (name === 'detail') {
      DiaryDetail({ diaryId: param as number, vm: this.vm, stack: this.stack })
    } else if (name === 'drafts') {
      DraftsPage({ vm: this.vm, stack: this.stack })
    } else if (name === 'cities') {
      CityPage({ vm: this.weather, stack: this.stack })
    } else if (name === 'forecast') {
      ForecastPage({ vm: this.weather, stack: this.stack })
    } else if (name === 'tree') {
      TreeHolePage({ vm: this.chat, today: this.today, stack: this.stack, source: param as WritingSource,
        live: this.weather.sky, active: this.active })
    } else if (name === 'offline') {
      OfflinePage({ stack: this.stack, live: this.weather.sky, active: this.active, reduced: this.chat.atmosphere.reduced })
    } else if (name === 'model') {
      ModelPage({ chat: this.chat, stack: this.stack })
    } else if (name === 'writing') {
      if ((param as WritingArgs).scene === 'excerpt') {
        JournalChatPage({ source: (param as WritingArgs).source, diary: this.vm, chat: this.chat, stack: this.stack,
          active: this.active, live: this.weather.sky, sharing: this.personal.shareWriting })
      } else {
        WritingPage({ args: param as WritingArgs, diary: this.vm, chat: this.chat, stack: this.stack,
          sharing: this.personal.shareWriting, weather: this.weather.snapshot() })
      }
    }
  }

  @Builder
  tabItem(index: number, label: string, icon: Resource) {
    Column({ space: 4 }) {
      Image(icon).height(23).width(23).colorFilter(Theme.tint(this.tab === index ? Theme.accent : Theme.faint))
      Text(label).fontSize(12).fontWeight(this.tab === index ? FontWeight.Medium : FontWeight.Regular)
        .fontColor(this.tab === index ? Theme.accent : Theme.faint)
    }.height(54).layoutWeight(1).justifyContent(FlexAlign.Center)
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
      Column({ space: 2 }) {
        Row() {
          Image($r('app.media.ic_tree')).width(25).height(25).colorFilter(Theme.tint(Theme.white))
        }.width(49).height(31).justifyContent(FlexAlign.Center).backgroundColor(Theme.accent).borderRadius(18)
        Text('树洞').fontSize(12).fontWeight(FontWeight.Medium).fontColor(Theme.accent)
      }.height(54).layoutWeight(1).justifyContent(FlexAlign.Center)
      .accessibilityGroup(true).accessibilityText('树洞')
      .onClick(() => this.stack.pushPathByName('tree', new WritingSource()))
      this.tabItem(2, '足迹', $r('app.media.ic_chart'))
      this.tabItem(3, '我的', $r('app.media.ic_person'))
    }.width('100%').padding({ top: 5, bottom: 4, left: 8, right: 8 }).backgroundColor('#F9FAFCFC')
    .borderRadius({ topLeft: 23, topRight: 23 })
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
  }

  @Builder
  content() {
    Navigation(this.stack) {
      Column() {
        if (this.starting || this.vm.loading) {
          LoadingProgress().color(Theme.accent).width(36).height(36)
        } else if (this.guide) {
          Welcome({ hasEntries: this.vm.entries.length > 0, choose: (destination: string) => this.finishGuide(destination) })
        } else if (this.vm.failed) {
          Text('暂时无法打开本地日记').fontColor(Theme.ink).fontSize(18)
          Button('重新加载').backgroundColor(Theme.accent).margin({ top: 18 })
            .onClick(() => {
              const context = this.getUIContext().getHostContext();
              if (context) this.vm.load(context);
            })
        } else {
          Stack({ alignContent: Alignment.Bottom }) {
            if (this.tab === 0) {
              HomePage({ weather: this.weather, visible: this.active && this.rootVisible && !this.showCalendar,
                reduced: this.chat.atmosphere.reduced, entries: this.vm.entries, today: this.today,
                write: () => this.write(), calendar: () => this.setCalendar(true),
                open: (id: number) => this.stack.pushPathByName('detail', id),
                cities: () => this.stack.pushPathByName('cities', 0),
                forecast: () => this.stack.pushPathByName('forecast', 0),
                tag: (label: string) => this.stack.pushPathByName('filtered', new JournalFilter(label)),
                seeAll: () => this.tab = 1 })
            } else {
              Column() {
                if (this.tab === 1) {
                  DiaryList({ vm: this.vm, create: () => this.write(),
                    drafts: () => this.stack.pushPathByName('drafts', 0),
                    open: (id: number) => this.stack.pushPathByName('detail', id) })
                } else if (this.tab === 2) {
                  ReviewPage({ entries: this.vm.entries, today: this.today, write: (date: string) => this.write(date),
                    tag: (label: string) => this.stack.pushPathByName('filtered', new JournalFilter(label)),
                    date: (date: string) => this.stack.pushPathByName('filtered', new JournalFilter('', date)) })
                } else {
                  MyPage({ weather: this.weather, atmosphere: this.chat.atmosphere, chat: this.chat,
                    personal: this.personal, entries: this.vm.entries,
                    model: () => this.stack.pushPathByName('model', 0),
                    guide: () => this.guide = true,
                    offline: () => this.stack.pushPathByName('offline', 0),
                    cities: () => this.stack.pushPathByName('cities', 0) })
                }
              }.width('100%').height('100%').padding({ bottom: 64 })
            }
            this.bottomBar()
            if (this.showCalendar) {
              Stack({ alignContent: Alignment.Start }) {
                Row().height('100%').width('100%').backgroundColor('#63253A48')
                  .onClick(() => this.setCalendar(false)).transition(TransitionEffect.OPACITY)
                CalendarDrawer({ entries: this.vm.entries, today: this.today, close: () => this.setCalendar(false),
                  write: (date: string) => this.write(date), open: (id: number) => this.stack.pushPathByName('detail', id) })
              }.width('100%').height('100%')
            }
          }.width('100%').height('100%')
        }
      }.width('100%').height('100%').justifyContent(FlexAlign.Center).backgroundColor(this.personal.paper)
    }.hideTitleBar(true).mode(NavigationMode.Stack).navDestination(this.destination)
    .onNavBarStateChange((visible: boolean) => this.rootVisible = visible)
  }

  build() {
    Column() {
      Row().height(this.insetTop).width('100%').backgroundColor(this.skyEdge)
      Column() {
        this.content()
      }.width('100%').layoutWeight(1)
      Row().height(this.insetBottom).width('100%').backgroundColor('#F4F8F8')
    }.width('100%').height('100%').padding({ left: this.insetLeft, right: this.insetRight })
    .backgroundColor(this.personal.paper)
  }
}
