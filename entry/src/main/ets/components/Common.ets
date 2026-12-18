import { Theme } from '../constants/Theme';
import { Diary, displayTitle } from '../model/Diary';
import { SKIES, weatherKind } from '../model/Sky';
import { clockText } from '../utils/Calendar';

export function skyIcon(kind: string): Resource {
  switch (kind) {
    case '晴': return $r('app.media.weather_sun');
    case '多云': return $r('app.media.weather_part');
    case '阴': return $r('app.media.weather_cloud');
    case '雨': return $r('app.media.weather_rain');
    case '雪': return $r('app.media.weather_snow');
    case '雾': return $r('app.media.weather_fog');
    case '雷雨': return $r('app.media.weather_storm');
    default: return $r('app.media.weather_plain');
  }
}

export function skyTint(kind: string): string {
  switch (kind) {
    case '晴': return '#FAEECD';
    case '多云': return '#E1EFEA';
    case '阴': return '#E3EAF0';
    case '雨': return '#D7E9F6';
    case '雪': return '#E1F1F7';
    case '雾': return '#E5EDE5';
    case '雷雨': return '#E5E3F6';
    default: return '#EEECE4';
  }
}

@ComponentV2
export struct IconButton {
  @Require @Param icon: Resource;
  @Require @Param label: string;
  @Param tint: string = Theme.ink;
  @Event action: () => void = () => {};

  build() {
    Button({ type: ButtonType.Circle }) {
      Image(this.icon).width(22).height(22).colorFilter(Theme.tint(this.tint))
    }.width(44).height(44).backgroundColor(Color.Transparent)
    .accessibilityText(this.label).onClick(() => this.action())
  }
}

@ComponentV2
export struct TopBar {
  @Param title: string = '';
  @Event back: () => void = () => {};
  @Event hold: () => void = () => {};

  build() {
    Row() {
      IconButton({ icon: $r('app.media.ic_back'), label: '返回', action: this.back })
      Text(this.title).fontSize(19).fontWeight(FontWeight.Medium).fontColor(Theme.ink).margin({ left: 4 })
        .gesture(LongPressGesture().onAction(() => this.hold()))
    }
  }
}

@ComponentV2
export struct SkyPicker {
  @Param selected: string = '';
  @Event choose: (kind: string) => void = () => {};

  build() {
    Row({ space: 2 }) {
      ForEach(SKIES, (label: string) => {
        Column({ space: 6 }) {
          Image(skyIcon(label)).width(28).height(28)
          Text(label).fontSize(12).fontColor(Theme.ink)
        }.layoutWeight(1).padding({ top: 9, bottom: 9 }).borderRadius(13)
        .backgroundColor(this.selected === label ? skyTint(label) : Color.Transparent)
        .border({ width: 1, color: this.selected === label ? Theme.accent : Color.Transparent })
        .accessibilityText(label).accessibilityGroup(true).onClick(() => this.choose(label))
      })
    }.width('100%')
  }
}

@ComponentV2
export struct EntryCard {
  @Require @Param entry: Diary;
  @Event open: (id: number) => void = () => {};

  build() {
    Row({ space: 13 }) {
      Column({ space: 2 }) {
        Text(this.entry.date.slice(8)).fontSize(24).fontWeight(FontWeight.Bold).fontColor(Theme.accent)
        Text(Number(this.entry.date.slice(5, 7)) + ' 月').fontSize(12).fontColor(Theme.soft)
      }.width(44)
      Divider().vertical(true).height(50).color(Theme.line)
      Column({ space: 5 }) {
        Text(displayTitle(this.entry)).fontSize(17).fontColor(Theme.ink).fontWeight(FontWeight.Medium)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.entry.title) {
          Text(this.entry.content).fontColor(Theme.soft).fontSize(14)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        Text(clockText(this.entry.createdAt) + (this.entry.weather ? '   ·   ' + this.entry.weather : ''))
          .fontSize(12).fontColor(Theme.faint).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.entry.tags.length > 0) {
          Text('#' + this.entry.tags.join('   #')).fontSize(12).fontColor(Theme.accent)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
      Column({ space: 5 }) {
        Image(skyIcon(weatherKind(this.entry.weather))).width(30).height(30)
          .accessibilityText(weatherKind(this.entry.weather))
        if (this.entry.pinned) {
          Text('置顶').fontSize(11).fontColor(Theme.soft)
        }
      }
    }.width('100%').padding({ left: 12, right: 15, top: 17, bottom: 17 })
    .backgroundColor(Theme.white).borderRadius(18).onClick(() => this.open(this.entry.id))
  }
}

@ComponentV2
export struct EmptyJournal {
  @Param filtered: boolean = false;
  @Event action: () => void = () => {};

  build() {
    Column({ space: 10 }) {
      Image(this.filtered ? $r('app.media.ic_search') : $r('app.media.ic_book'))
        .width(32).height(32).colorFilter(Theme.tint(Theme.accent))
      Text(this.filtered ? '没有找到匹配的日记' : '这里还没有日记')
        .fontSize(16).fontWeight(FontWeight.Medium).fontColor(Theme.ink)
      Button(this.filtered ? '清除筛选' : '写下第一篇').fontSize(14)
        .fontColor(Theme.accent).backgroundColor(Theme.mint).height(40)
        .onClick(() => this.action())
    }.width('100%').padding(21).backgroundColor(Theme.white).borderRadius(Theme.corner)
  }
}
