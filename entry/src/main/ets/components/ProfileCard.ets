import { PersonalViewModel, PAPER_NAMES } from '../viewmodel/PersonalViewModel';
import { Theme } from '../constants/Theme';

@ComponentV2
export struct ProfileCard {
  @Require @Param vm: PersonalViewModel;
  @Local editing: boolean = false;
  @Local nickname: string = '';
  @Local avatar: number = 0;
  @Local theme: number = 0;
  private icons: Resource[] = [$r('app.media.app_icon'), $r('app.media.weather_sun'),
    $r('app.media.weather_rain'), $r('app.media.ic_starry')];

  build() {
    Column({ space: 12 }) {
      Row({ space: 14 }) {
        Image(this.icons[this.vm.avatar]).width(50).height(50).borderRadius(17)
        Column({ space: 5 }) {
          Text(this.vm.nickname || '晴空日记').fontSize(20).fontWeight(FontWeight.Medium).fontColor(Theme.ink)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(PAPER_NAMES[this.vm.theme] + '纸色  ·  仅保存在本机').fontSize(13).fontColor(Theme.soft)
        }.alignItems(HorizontalAlign.Start).layoutWeight(1)
        Image($r('app.media.ic_write')).width(21).height(21).colorFilter(Theme.tint(Theme.accent))
      }.width('100%').accessibilityGroup(true).accessibilityDescription('编辑昵称、头像和纸色')
      .onClick(() => {
        this.nickname = this.vm.nickname;
        this.avatar = this.vm.avatar;
        this.theme = this.vm.theme;
        this.editing = !this.editing;
      })
      if (this.editing) {
        TextInput({ text: this.nickname, placeholder: '昵称（选填）' }).maxLength(16).height(44)
          .fontSize(15).backgroundColor(Theme.paper).onChange((value: string) => this.nickname = value)
        Row({ space: 14 }) {
          ForEach(this.icons, (icon: Resource, i: number) => {
            Image(icon).height(44).width(44).padding(6).borderRadius(14)
              .border({ color: this.avatar === i ? Theme.accent : Theme.line, width: 1.5 })
              .accessibilityText(['晴空','太阳','雨滴','月亮'][i]).onClick(() => this.avatar = i)
          }, (icon: Resource, i: number) => i.toString())
        }
        Row({ space: 6 }) {
          ForEach(PAPER_NAMES, (label: string, i: number) => {
            Text(label).layoutWeight(1).textAlign(TextAlign.Center).height(35).fontColor(Theme.ink).fontSize(14)
              .backgroundColor([Theme.paper, '#FBF4E6', '#F0EFF9'][i]).borderRadius(15)
              .border({ width: 1, color: this.theme === i ? Theme.accent : Color.Transparent })
              .onClick(() => this.theme = i)
          })
        }.width('100%')
        Button('保存资料').height(36).fontSize(14).backgroundColor(Theme.accent).onClick(() => {
          this.vm.update(this.nickname, this.avatar, this.theme, this.vm.shareWriting);
          this.editing = false;
        })
      }
      if (this.vm.failed) {
        Text('个人设置暂时无法保存，请检查设备存储。').fontColor(Theme.red).fontSize(13)
      }
    }.width('100%').padding(16).borderRadius(Theme.corner).backgroundColor(Theme.white)
  }
}
