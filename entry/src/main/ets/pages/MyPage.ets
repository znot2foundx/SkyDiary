import { AtmosphereViewModel } from '../viewmodel/AtmosphereViewModel';
import { Theme } from '../constants/Theme';
import { ChatService } from '../service/ChatService';
import { WeatherViewModel } from '../viewmodel/WeatherViewModel';

@ComponentV2
export struct MyPage {
  @Require @Param weather: WeatherViewModel;
  @Require @Param atmosphere: AtmosphereViewModel;
  @Event cities: () => void = () => {};
  @Local checking: boolean = false;
  @Local profile: string = '使用相连电脑上的 Ollama。检查连接只核对服务与模型，不发送聊天或日记。';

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
        Row({ space: 14 }) {
          Image($r('app.media.app_icon')).width(54).height(54).borderRadius(17)
          Column({ space: 4 }) {
            Text('晴空日记').fontSize(20).fontWeight(FontWeight.Bold).fontColor(Theme.ink)
            Text('把天气和故事留在同一页。').fontSize(14).fontColor(Theme.soft)
          }.alignItems(HorizontalAlign.Start)
        }.padding({ top: 14, bottom: 14 })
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
            Button(this.checking ? '检查中…' : '检查连接').height(34).fontSize(14).fontColor(Theme.accent)
              .backgroundColor(Theme.mint).enabled(!this.checking).onClick(() => this.checkModel())
          }.width('100%')
          Text(this.profile).fontColor(Theme.soft).fontSize(14).lineHeight(22)
        }.width('100%').alignItems(HorizontalAlign.Start).padding(18).borderRadius(Theme.corner)
        .backgroundColor(Theme.white)
        Column({ space: 10 }) {
          Row({ space: 10 }) {
            Image($r('app.media.ic_starry')).width(23).height(23)
            Text('短暂氛围').fontSize(17).fontWeight(FontWeight.Medium).fontColor(Theme.ink)
          }
          Row() {
            Text('允许 AI 切换氛围').fontSize(15).fontColor(Theme.ink)
            Blank()
            Toggle({ type: ToggleType.Switch, isOn: this.atmosphere.automatic })
              .selectedColor(Theme.accent).accessibilityText('允许 AI 切换氛围')
              .onChange((value: boolean) => this.atmosphere.setAutomatic(value))
          }.width('100%')
          Text('在树洞里试试说“想看看星星”。关闭后仍可手动预览，画面不会改变日记里的天气。')
            .fontColor(Theme.soft).fontSize(14).lineHeight(22)
          Divider().color(Theme.line)
          Row() {
            Text('减少动态效果').fontSize(15).fontColor(Theme.ink)
            Blank()
            Toggle({ type: ToggleType.Switch, isOn: this.atmosphere.reduced })
              .selectedColor(Theme.accent).accessibilityText('减少动态效果')
              .onChange((value: boolean) => this.atmosphere.setReduced(value))
          }.width('100%')
          Text('只显示静态底色。氛围默认持续 15 秒，离开页面就恢复。')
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
          Text('日记保存在这台设备的加密数据库中。清除应用数据或卸载应用会删除本地日记。')
            .fontColor(Theme.soft).fontSize(14).lineHeight(24)
          Divider().color(Theme.line)
          Text('天气由 Open-Meteo 提供。请求仅携带所选城市的公共坐标和天气参数，不读取设备定位，也不发送日记。')
            .fontColor(Theme.soft).fontSize(14).lineHeight(24)
          Text('open-meteo.com  ·  CC BY 4.0').fontColor(Theme.accent).fontSize(13)
          Divider().color(Theme.line)
          Text('树洞将输入和最近最多 6 轮聊天交给相连电脑上的本地 AI。默认临时聊天，也可开启加密保存。')
            .fontColor(Theme.soft).fontSize(14).lineHeight(24)
          Text('选段问答、润色、草稿整理与回信，每次只发送你确认的内容，不进入聊天记录。编辑中的草稿在本机加密暂存，可在日记页的草稿箱移除。')
            .fontColor(Theme.soft).fontSize(14).lineHeight(24)
        }.padding(19).width('100%').backgroundColor(Theme.white).borderRadius(Theme.corner)
        .alignItems(HorizontalAlign.Start)
      }.width('100%').padding(Theme.edge).alignItems(HorizontalAlign.Start)
    }.width('100%').height('100%').align(Alignment.Top).scrollBar(BarState.Off)
  }
}
