import { Theme } from '../constants/Theme';
import { LIGHT_RAIN, STARRY_SKY, SUNSHINE } from '../model/Atmosphere';
import { AtmosphereViewModel } from '../viewmodel/AtmosphereViewModel';

@ComponentV2
export struct AtmosphereBar {
  @Require @Param vm: AtmosphereViewModel;

  @Builder
  option(type: string, label: string, icon: Resource, tint: string) {
    Row({ space: 4 }) {
      Image(icon).width(19).height(19)
      Text(label).fontSize(13).fontColor(Theme.ink)
        .fontWeight(this.vm.current?.type === type ? FontWeight.Bold : FontWeight.Regular)
    }.height(36).layoutWeight(1).justifyContent(FlexAlign.Center).borderRadius(18)
    .backgroundColor(this.vm.current?.type === type ? tint : Color.Transparent)
    .accessibilityGroup(true).accessibilityText('预览' + label + '氛围')
    .onClick(() => this.vm.preview(type))
  }

  build() {
    Row({ space: 2 }) {
      this.option(SUNSHINE, '暖阳', $r('app.media.weather_sun'), '#FFE5A4')
      this.option(LIGHT_RAIN, '细雨', $r('app.media.weather_rain'), '#C7E1F5')
      this.option(STARRY_SKY, '星夜', $r('app.media.ic_starry'), '#DDD9F6')
      Divider().vertical(true).height(18).color('#B1C6CE')
      if (this.vm.current) {
        Text('恢复 · ' + this.vm.remaining + 's').fontSize(13).fontColor(Theme.accent)
          .width(84).height(36).textAlign(TextAlign.Center)
          .accessibilityText('恢复原样，剩余' + this.vm.remaining + '秒')
          .onClick(() => this.vm.reset())
      } else {
        Text(this.vm.automatic ? '短暂氛围' : '仅手动').fontSize(12).fontColor(Theme.soft)
          .width(84).textAlign(TextAlign.Center)
      }
    }.height(42).padding(3).margin({ left: 16, right: 16, bottom: 10 })
    .backgroundColor('#E8FFFFFF').borderRadius(22)
  }
}
