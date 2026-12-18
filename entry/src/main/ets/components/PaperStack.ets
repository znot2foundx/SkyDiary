import { Theme } from '../constants/Theme';
import { Diary, coverEntries, displayTitle } from '../model/Diary';
import { weatherKind } from '../model/Sky';
import { clockText, dailyPrompt, prettyDay } from '../utils/Calendar';
import { skyIcon, skyTint } from './Common';

@ComponentV2
export struct PaperStack {
  @Require @Param entries: Diary[];
  @Require @Param today: string;
  @Param weather: string = '';
  @Event open: (id: number) => void = () => {};
  @Event write: () => void = () => {};
  @Event seeAll: () => void = () => {};
  @Event tag: (label: string) => void = () => {};
  @Local page: number = 0;

  @Computed
  get covers(): Diary[] {
    return coverEntries(this.entries);
  }

  @Computed
  get front(): Diary {
    return this.covers[this.page] ?? this.covers[0] ?? new Diary();
  }

  private turn(): void {
    if (this.covers.length < 2) return;
    this.getUIContext().animateTo({ duration: 250, curve: Curve.EaseOut }, () => {
      this.page = this.page === 0 ? 1 : 0;
    });
  }

  @Builder
  bookmarks() {
    Row({ space: 6 }) {
      Text((this.front.date || this.today).slice(5).replace('-', ' / ')).fontSize(12).fontColor(Theme.ink)
        .height(33).padding({ left: 12, right: 12, bottom: 4 })
        .backgroundColor(Theme.mint).borderRadius({ topLeft: 12, topRight: 12 })
      Row({ space: 4 }) {
        Image(skyIcon(weatherKind(this.front.id ? this.front.weather : this.weather))).width(19).height(19)
        Text(weatherKind(this.front.id ? this.front.weather : this.weather)).fontSize(12).fontColor(Theme.ink)
      }.height(33).padding({ left: 10, right: 11, bottom: 4 })
      .backgroundColor(skyTint(weatherKind(this.front.id ? this.front.weather : this.weather)))
      .borderRadius({ topLeft: 12, topRight: 12 })
      if (this.front.tags.length > 0) {
        Text('#' + this.front.tags[0]).fontSize(12).fontColor(Theme.ink)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).constraintSize({ maxWidth: '38%' })
          .height(33).padding({ left: 10, right: 10, bottom: 4 })
          .backgroundColor('#F5DCCF').borderRadius({ topLeft: 12, topRight: 12 })
          .accessibilityDescription('查看相同标签的日记').onClick(() => this.tag(this.front.tags[0]))
      }
    }.width('100%').padding({ left: 16, right: 12 }).onClick(() => this.activate())
  }

  private activate(): void {
    if (this.front.id > 0) this.open(this.front.id);
    else this.write();
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column().width('94%').height('82%').backgroundColor('#DFEBEB').borderRadius(19)
        .rotate({ angle: this.page ? 1.4 : -1.4 })
      Column() {
        this.bookmarks()
        Stack({ alignContent: Alignment.TopEnd }) {
          Column() {
            Column({ space: 5 }) {
              Row() {
                Text(this.front.id ? (this.front.pinned ? '置顶日记' : '最近日记') : prettyDay(this.today))
                  .fontSize(12).fontColor(Theme.soft)
                if (this.front.id > 0) {
                  Text('   ·   ' + clockText(this.front.createdAt)).fontColor(Theme.soft).fontSize(12)
                }
              }.width('100%')
              Text(this.front.id ? displayTitle(this.front) : '写下今天的故事')
                .fontWeight(FontWeight.Medium).fontSize(21).maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis }).fontColor(Theme.ink).width('91%')
              Text(this.front.id ? (this.front.title ? this.front.content : this.front.content.split('\n').slice(1).join(' ')) :
                dailyPrompt(this.today)).fontSize(14).fontColor(Theme.soft)
                .maxLines(2).lineHeight(22).textOverflow({ overflow: TextOverflow.Ellipsis })
                .width('100%').layoutWeight(1).align(Alignment.TopStart)
            }.width('100%').layoutWeight(1).alignItems(HorizontalAlign.Start)
            .padding({ left: 19, top: 13, right: 17 }).onClick(() => this.activate())
            Row() {
              if (this.covers.length > 1) {
                Row({ space: 5 }) {
                  ForEach([0, 1], (i: number) => {
                    Row().width(this.page === i ? 17 : 6).height(6).borderRadius(4)
                      .backgroundColor(this.page === i ? Theme.accent : '#CBDDE0')
                  })
                }.height(37).width(58).onClick(() => this.turn()).accessibilityText('切换日记')
              }
              Blank()
              Row({ space: 5 }) {
                Text(this.front.id ? '全部日记' : '开始写').fontSize(13).fontColor(Theme.accent)
                Image($r('app.media.ic_right')).width(14).height(14).colorFilter(Theme.tint(Theme.accent))
              }.height(37).onClick(() => {
                if (this.front.id) this.seeAll();
                else this.write();
              })
            }.width('100%').padding({ left: 20, right: 17 })
          }.height('100%').width('100%')
          if (this.front.pinned) {
            Image($r('app.media.ic_ribbon')).width(23).height(35).margin({ right: 23 }).hitTestBehavior(HitTestMode.None)
          }
        }.layoutWeight(1).width('100%').borderRadius(19).backgroundColor(Theme.white)
        .shadow({ radius: 12, color: '#20304454', offsetY: 3 }).margin({ top: -5 })
      }.width('100%').height('100%').padding({ bottom: 9 })
      .gesture(PanGesture({ direction: PanDirection.Horizontal, distance: 24 }).onActionEnd(() => this.turn()))
    }.width('100%').height('100%')
  }
}
