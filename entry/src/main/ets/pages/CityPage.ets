import { Theme } from '../constants/Theme';
import { CITIES, City } from '../model/Weather';
import { WeatherViewModel } from '../viewmodel/WeatherViewModel';
import { TopBar } from '../components/Common';

@ComponentV2
export struct CityPage {
  @Require @Param vm: WeatherViewModel;
  @Require @Param stack: NavPathStack;
  @Local query: string = '';

  @Computed
  get cities(): City[] {
    return CITIES.filter((city: City) => city.name.includes(this.query.trim().replace(/市$/, '')));
  }

  build() {
    NavDestination() {
      Column({ space: 14 }) {
        Row() {
          TopBar({ title: '天气城市', back: () => this.stack.pop() })
        }.width('100%')
        Search({ value: this.query, placeholder: '搜索 ' + CITIES.length + ' 座城市' }).height(46)
          .backgroundColor(Theme.white).onChange((value: string) => this.query = value)
        Text('当前城市  ·  ' + this.vm.city.name + '      仅使用城市中心坐标')
          .fontSize(13).fontColor(Theme.soft)
        if (this.cities.length > 0) {
          Grid() {
            ForEach(this.cities, (city: City) => {
              GridItem() {
                Button(city.name, { type: ButtonType.Normal }).height(52).borderRadius(15)
                  .width('100%').fontSize(16).fontWeight(FontWeight.Regular)
                  .backgroundColor(this.vm.city.name === city.name ? Theme.accent : Theme.white)
                  .fontColor(this.vm.city.name === city.name ? Theme.white : Theme.ink)
                  .onClick(() => {
                    this.vm.select(city);
                    this.stack.pop();
                  })
              }
            }, (city: City) => city.name)
          }.width('100%').columnsTemplate('1fr 1fr 1fr').rowsGap(10).columnsGap(10)
          .layoutWeight(1).scrollBar(BarState.Auto)
        } else {
          Text('暂未收录这座城市，试试附近城市。').fontSize(15).fontColor(Theme.soft)
        }
      }.width('100%').height('100%').padding({ left: 17, right: 17, top: 8, bottom: 16 })
      .alignItems(HorizontalAlign.Start).backgroundColor(Theme.paper)
    }.hideTitleBar(true)
  }
}
