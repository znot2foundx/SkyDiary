import { Diary, EditorArgs } from '../model/Diary';
import { weatherKind } from '../model/Sky';
import { DiaryViewModel } from '../viewmodel/DiaryViewModel';
import { skyIcon, IconButton, TopBar } from '../components/Common';
import { clockText, prettyDay } from '../utils/Calendar';
import { Theme } from '../constants/Theme';
import { notice } from '../utils/Notice';

@ComponentV2
export struct DiaryDetail {
  @Require @Param vm: DiaryViewModel;
  @Require @Param diaryId: number;
  @Require @Param stack: NavPathStack;

  @Computed
  get entry(): Diary {
    return this.vm.find(this.diaryId) ?? new Diary();
  }

  private async remove(): Promise<void> {
    try {
      await this.vm.remove(this.diaryId);
      this.stack.pop();
    } catch {
      notice(this.getUIContext(), '删除失败，请稍后重试');
    }
  }

  private askRemove(): void {
    this.getUIContext().showAlertDialog({
      title: '删除这篇日记？',
      message: '删除后无法恢复。',
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: { value: '确认删除', fontColor: Theme.red, action: () => this.remove() }
    });
  }

  build() {
    NavDestination() {
      Column() {
        Row() {
          TopBar({ title: '日记详情', back: () => this.stack.pop() })
          Blank()
          if (this.entry.id > 0) {
            IconButton({ icon: $r('app.media.ic_tree'), label: '树洞', tint: Theme.accent,
              action: () => this.stack.pushPathByName('tree', 0) })
            IconButton({ icon: $r('app.media.ic_write'), label: '编辑', tint: Theme.accent,
              action: () => this.stack.pushPathByName('edit', new EditorArgs(this.diaryId)) })
            IconButton({ icon: $r('app.media.ic_trash'), label: '删除', tint: Theme.red,
              action: () => this.askRemove() })
          }
        }.width('100%').padding({ left: 5, right: 10, top: 8, bottom: 8 }).enabled(!this.vm.writing)
        if (this.entry.id > 0) {
          Scroll() {
            Column({ space: 20 }) {
              Row({ space: 14 }) {
                Image(skyIcon(weatherKind(this.entry.weather))).width(46).height(46)
                Column({ space: 6 }) {
                  Text(this.entry.date.slice(0, 4) + '年' + prettyDay(this.entry.date))
                    .fontSize(16).fontWeight(FontWeight.Medium).fontColor(Theme.ink)
                  Text(this.entry.weather || '未记录天气')
                    .fontSize(14).fontColor(Theme.soft)
                }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                if (this.entry.pinned) {
                  Image($r('app.media.ic_ribbon')).width(25).height(36).accessibilityText('置顶')
                }
              }.width('100%')
              Divider().color(Theme.line)
              if (this.entry.title) {
                Text(this.entry.title).fontSize(25).fontWeight(FontWeight.Bold).fontColor(Theme.ink)
                  .copyOption(CopyOptions.InApp)
              }
              Text(this.entry.content).fontSize(17).lineHeight(31).fontColor(Theme.ink)
                .copyOption(CopyOptions.InApp)
              if (this.entry.tags.length > 0) {
                Text('#' + this.entry.tags.join('    #')).fontSize(15).lineHeight(24).fontColor(Theme.accent)
              }
              Text('记录于 ' + clockText(this.entry.createdAt) +
                (this.entry.updatedAt > this.entry.createdAt ? '   ·   已编辑' : ''))
                .fontSize(13).fontColor(Theme.faint)
            }.width('100%').padding(Theme.edge).alignItems(HorizontalAlign.Start)
          }.layoutWeight(1).align(Alignment.Top).scrollBar(BarState.Off)
        }
      }.width('100%').height('100%').backgroundColor(Theme.white)
    }.hideTitleBar(true).onBackPressed(() => this.vm.writing)
  }
}
