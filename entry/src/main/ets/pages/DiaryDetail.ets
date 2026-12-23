import { Diary, EditorArgs } from '../model/Diary';
import { WritingArgs, WritingSource } from '../model/Writing';
import { weatherKind } from '../model/Sky';
import { DiaryViewModel } from '../viewmodel/DiaryViewModel';
import { skyIcon, IconButton, TopBar } from '../components/Common';
import { clockText, prettyDay } from '../utils/Calendar';
import { Theme } from '../constants/Theme';
import { notice } from '../utils/Notice';
import { DiaryPhoto } from '../components/DiaryPhoto';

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
      message: '关联照片、草稿、这篇日记的对话和回信都会删除，操作无法恢复。',
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: { value: '确认删除', fontColor: Theme.red, action: () => this.remove() }
    });
  }

  private assist(scene: string): void {
    const source = new WritingSource();
    source.body = this.entry.content;
    source.diaryId = this.entry.id;
    source.version = this.entry.updatedAt;
    if (scene === 'tree') this.stack.pushPathByName('tree', source);
    else this.stack.pushPathByName('writing', new WritingArgs(scene, source));
  }

  private forget(): void {
    this.getUIContext().showAlertDialog({
      title: '移除这封回信？', message: '原日记将保留。',
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: { value: '移除', fontColor: Theme.red, action: () => {
        this.vm.saveLetter(this.diaryId, this.entry.updatedAt, '')
          .catch(() => notice(this.getUIContext(), '移除失败，请重试'));
      } }
    });
  }

  @Builder
  letter() {
    Row({ space: 12 }) {
      Button('聊聊这页').fontColor(Theme.accent).fontSize(14).backgroundColor(Theme.mint)
        .onClick(() => this.assist('excerpt'))
      Button(this.entry.letter ? '再写一封' : '晴空回信').fontColor(Theme.ink).fontSize(14)
        .backgroundColor(Theme.sand).onClick(() => this.assist('letter'))
    }.enabled(!this.vm.writing)
    if (this.entry.letter) {
      Column({ space: 14 }) {
        Row({ space: 8 }) {
          Image($r('app.media.weather_sun')).width(25).height(25)
          Text('晴空回信').fontSize(17).fontColor(Theme.ink).fontWeight(FontWeight.Medium)
          Blank()
          Text('移除').fontSize(13).fontColor(Theme.soft).onClick(() => this.forget())
        }.width('100%')
        Text(this.entry.letter).fontColor(Theme.ink).fontSize(16).lineHeight(28).copyOption(CopyOptions.InApp)
        Text(this.entry.letterVersion === this.entry.updatedAt ? 'AI 生成' : 'AI 写给修改前的这一页')
          .fontSize(12).fontColor(Theme.soft)
      }.padding(18).width('100%').alignItems(HorizontalAlign.Start).borderRadius(20).backgroundColor('#FFF8E8')
    }
  }

  build() {
    NavDestination() {
      Column() {
        Row() {
          TopBar({ title: '日记详情', back: () => this.stack.pop() })
          Blank()
          if (this.entry.id > 0) {
            IconButton({ icon: $r('app.media.ic_tree'), label: '树洞', tint: Theme.accent,
              action: () => this.assist('tree') })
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
              DiaryPhoto({ vm: this.vm, diaryId: this.diaryId, version: this.entry.updatedAt })
              if (this.entry.tags.length > 0) {
                Text('#' + this.entry.tags.join('    #')).fontSize(15).lineHeight(24).fontColor(Theme.accent)
              }
              Text('记录于 ' + clockText(this.entry.createdAt) +
                (this.entry.updatedAt > this.entry.createdAt ? '   ·   已编辑' : ''))
                .fontSize(13).fontColor(Theme.faint)
              this.letter()
            }.width('100%').padding(Theme.edge).alignItems(HorizontalAlign.Start)
          }.layoutWeight(1).align(Alignment.Top).scrollBar(BarState.Off)
        }
      }.width('100%').height('100%').backgroundColor(Theme.white)
    }.hideTitleBar(true).onBackPressed(() => this.vm.writing)
  }
}
