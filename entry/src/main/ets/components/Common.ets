import { Theme } from '../constants/Theme';
import { MOODS, Diary, displayTitle } from '../model/Diary';
import { clockText } from '../utils/Calendar';

export const FACES: Resource[] = [
  $r('app.media.face_0'), $r('app.media.face_1'), $r('app.media.face_2'),
  $r('app.media.face_3'), $r('app.media.face_4')
];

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

  build() {
    Row() {
      IconButton({ icon: $r('app.media.ic_back'), label: '返回', action: this.back })
      Text(this.title).fontSize(19).fontWeight(FontWeight.Medium).fontColor(Theme.ink).margin({ left: 4 })
    }
  }
}

@ComponentV2
export struct MoodPicker {
  @Param selected: number = -1;
  @Event choose: (mood: number) => void = () => {};

  build() {
    Row({ space: 4 }) {
      ForEach(MOODS, (label: string, index: number) => {
        Column({ space: 6 }) {
          Image(FACES[index]).width(36).height(36)
          Text(label).fontSize(13).fontColor(index === this.selected ? Theme.accent : Theme.soft)
        }.layoutWeight(1).padding({ top: 8, bottom: 8 }).borderRadius(16)
        .backgroundColor(this.selected === index ? Theme.mint : Color.Transparent)
        .accessibilityText(label).accessibilityGroup(true).onClick(() => this.choose(index))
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
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
      Image(FACES[this.entry.mood]).width(30).height(30).accessibilityText(MOODS[this.entry.mood])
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
