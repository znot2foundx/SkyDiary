import { AtmosphereViewModel } from '../viewmodel/AtmosphereViewModel';
import { Theme } from '../constants/Theme';
import { ChatService } from '../service/ChatService';
import { WeatherViewModel } from '../viewmodel/WeatherViewModel';
import { ChatViewModel } from '../viewmodel/ChatViewModel';
import { HistoryChoice } from '../components/HistoryChoice';
import { ProfileCard } from '../components/ProfileCard';
import { PersonalViewModel } from '../viewmodel/PersonalViewModel';
import { exportJournal } from '../service/ExportService';
import { Diary } from '../model/Diary';
import { notice } from '../utils/Notice';

@ComponentV2
export struct MyPage {
  @Require @Param weather: WeatherViewModel;
  @Require @Param atmosphere: AtmosphereViewModel;
  @Require @Param chat: ChatViewModel;
  @Require @Param personal: PersonalViewModel;
  @Require @Param entries: Diary[];
  @Local exporting: boolean = false;
  @Event model: () => void = () => {};
  @Event guide: () => void = () => {};
  @Event offline: () => void = () => {};
  @Event cities: () => void = () => {};
  @Local checking: boolean = false;
  @Local profile: string = '检查本地服务不发送日记和聊天。';

  private confirmExport(): void {
    const ui = this.getUIContext();
    const context = ui.getHostContext();
    if (!context || this.exporting || !this.entries.length) return;
    ui.showAlertDialog({
      title: '导出 ' + this.entries.length + ' 篇日记？',
      message: '将生成未加密的 TXT 文件，含日期、天气、标签、标题和正文。不含照片、聊天、回信、草稿或密钥。请妥善选择保存位置。',
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: { value: '选择位置', action: async () => {
        this.exporting = true;
        const message = await exportJournal(context, this.entries);
        this.exporting = false;
        notice(ui, message);
      } }
    });
  }

  private async checkModel(): Promise<void> {
    if (this.checking) return;
    this.checking = true;
    try {
      this.profile = await new ChatService().check();
    } catch {
      this.profile = '连接失败，请检查电脑上的树洞服务。';
    } finally {
      this.checking = false;
    }
  }

  build() {
    Scroll() {
      Column({ space: 18 }) {
        Text('我的').fontSize(26).fontWeight(FontWeight.Bold).fontColor(Theme.ink)
        ProfileCard({ vm: this.personal })
        Row({ space: 12 }) {
          Image($r('app.media.ic_place')).width(22).height(22).colorFilter(Theme.tint(Theme.accent))
          Text('天气城市').fontSize(16).fontColor(Theme.ink)
          Blank()
          Text(this.weather.city.name).fontSize(15).fontColor(Theme.soft)
          Image($r('app.media.ic_right')).height(17).width(17).colorFilter(Theme.tint(Theme.soft))
        }.width('100%').padding(18).borderRadius(18).backgroundColor(Theme.white)
        .onClick(() => this.cities())
        if (this.weather.storageError) {
          Text('天气偏好暂时无法保存，请检查设备存储空间。').fontSize(14).fontColor(Theme.red)
        }
        Column({ space: 9 }) {
          Row({ space: 10 }) {
            Image($r('app.media.ic_tree')).width(23).height(23).colorFilter(Theme.tint(Theme.accent))
            Text('树洞模型').fontSize(17).fontWeight(FontWeight.Medium).fontColor(Theme.ink)
            Blank()
            Button(this.checking ? '检查中…' : '检查本地').height(34).fontSize(14).fontColor(Theme.accent)
              .backgroundColor(Theme.mint).enabled(!this.checking).onClick(() => this.checkModel())
          }.width('100%')
          Text(this.profile).fontColor(Theme.soft).fontSize(14).lineHeight(22)
          if (this.chat.modelWarning) {
            Text(this.chat.modelWarning).fontColor(Theme.red).fontSize(13)
          }
          Divider().color(Theme.line)
          Row() {
            Text('试聊与 API 配置').fontSize(15).fontColor(Theme.ink)
            Text(this.chat.receiver || '本地 Ollama').layoutWeight(1).fontSize(13).textAlign(TextAlign.End)
              .fontColor(Theme.soft).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
            Image($r('app.media.ic_right')).height(16).width(16).margin({ left: 5 })
          }.height(36).width('100%').onClick(() => this.model())
          Row({ space: 10 }) {
            Button('离线体验').fontSize(14).height(38).fontColor(Theme.accent)
              .backgroundColor(Theme.mint).onClick(() => this.offline())
            Button('使用引导').fontSize(14).height(38).fontColor(Theme.accent)
              .backgroundColor(Theme.paper).onClick(() => this.guide())
          }.width('100%')
        }.width('100%').alignItems(HorizontalAlign.Start).padding(18).borderRadius(Theme.corner)
        .backgroundColor(Theme.white)
        Column({ space: 10 }) {
          Row({ space: 10 }) {
            Image($r('app.media.ic_starry')).width(23).height(23)
            Text('晴空与树洞').fontSize(17).fontWeight(FontWeight.Medium).fontColor(Theme.ink)
          }
          HistoryChoice({ chat: this.chat, full: true })
          if (this.chat.warning) {
            Text(this.chat.warning).fontColor(Theme.red).fontSize(13)
          }
          Divider().color(Theme.line)
          Row() {
            Text('允许 AI 切换氛围').fontSize(15).fontColor(Theme.ink)
            Blank()
            Toggle({ type: ToggleType.Switch, isOn: this.atmosphere.automatic })
              .selectedColor(Theme.accent).accessibilityText('允许 AI 切换氛围')
              .onChange((value: boolean) => this.atmosphere.setAutomatic(value))
          }.width('100%')
          Text('画面会陪你到发出下一条消息。可以接着说“再淡一点”，也可以长按标题恢复实况。')
            .fontColor(Theme.soft).fontSize(14).lineHeight(22)
          Divider().color(Theme.line)
          Row() {
            Text('减少动态效果').fontSize(15).fontColor(Theme.ink)
            Blank()
            Toggle({ type: ToggleType.Switch, isOn: this.atmosphere.reduced })
              .selectedColor(Theme.accent).accessibilityText('减少动态效果')
              .onChange((value: boolean) => this.atmosphere.setReduced(value))
          }.width('100%')
          Text('开启后今日和树洞保留静态插画，停用飘雪、雨丝和光效。临时湖景不改变日记里的天气。')
            .fontColor(Theme.soft).fontSize(14).lineHeight(22)
          if (this.atmosphere.storageError) {
            Text('氛围偏好暂时无法保存。').fontSize(14).fontColor(Theme.red)
          }
        }.padding(18).width('100%').alignItems(HorizontalAlign.Start)
        .backgroundColor(Theme.white).borderRadius(Theme.corner)
        Column({ space: 14 }) {
          Row({ space: 10 }) {
            Image($r('app.media.ic_lock')).width(20).height(20).colorFilter(Theme.tint(Theme.accent))
            Text('数据与隐私').fontSize(17).fontWeight(FontWeight.Medium).fontColor(Theme.ink)
          }
          Row() {
            Text('允许确认后分享日记').fontSize(15).fontColor(Theme.ink)
            Blank()
            Toggle({ type: ToggleType.Switch, isOn: this.personal.shareWriting })
              .selectedColor(Theme.accent).accessibilityText('允许确认后分享日记')
              .onChange((value: boolean) => this.personal.update(this.personal.nickname, this.personal.avatar,
                this.personal.theme, value))
          }.width('100%')
          Text('关闭后禁止发送日记摘录、润色和回信请求。自由聊天与聊天整理成稿仍可用。')
            .fontColor(Theme.soft).fontSize(14).lineHeight(22)
          Button(this.exporting ? '正在导出…' : '导出日记为 TXT').fontSize(14).height(38)
            .fontColor(Theme.accent).backgroundColor(Theme.mint).enabled(!this.exporting && this.entries.length > 0)
            .onClick(() => this.confirmExport())
          Text('日记保存在这台设备的加密数据库中。清除应用数据或卸载应用会删除本地日记。')
            .fontColor(Theme.soft).fontSize(14).lineHeight(24)
          Divider().color(Theme.line)
          Text('天气由 Open-Meteo 提供。请求仅携带所选城市的公共坐标和天气参数，不读取设备定位，也不发送日记。')
            .fontColor(Theme.soft).fontSize(14).lineHeight(24)
          Text('open-meteo.com  ·  CC BY 4.0').fontColor(Theme.accent).fontSize(13)
          Divider().color(Theme.line)
          Text('树洞按天分组，每次只发送当前窗口最近最多 6 轮。外部服务需主动启用，可能另行保留数据。')
            .fontColor(Theme.soft).fontSize(14).lineHeight(24)
          Text('选段及问答随日记加密保存在本机，可在目录删除。每次发送已确认的片段和当前窗口最近最多 4 轮。离开后需重新授权。')
            .fontColor(Theme.soft).fontSize(14).lineHeight(24)
        }.padding(19).width('100%').backgroundColor(Theme.white).borderRadius(Theme.corner)
        .alignItems(HorizontalAlign.Start)
        Text('晴空日记  ·  1.0.0').fontColor(Theme.faint).fontSize(12).alignSelf(ItemAlign.Center)
      }.width('100%').padding(Theme.edge).alignItems(HorizontalAlign.Start)
    }.width('100%').height('100%').align(Alignment.Top).scrollBar(BarState.Off)
  }
}
