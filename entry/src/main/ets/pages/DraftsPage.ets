import { IconButton, TopBar } from '../components/Common';
import { Theme } from '../constants/Theme';
import { EditorArgs } from '../model/Diary';
import { Draft } from '../model/Writing';
import { clockText, dayKey } from '../utils/Calendar';
import { notice } from '../utils/Notice';
import { DiaryViewModel } from '../viewmodel/DiaryViewModel';

@ComponentV2
export struct DraftsPage {
  @Require @Param vm: DiaryViewModel;
  @Require @Param stack: NavPathStack;

  private restore(draft: Draft): void {
    if (draft.diaryId && !this.vm.find(draft.diaryId)) return;
    const args = new EditorArgs(draft.diaryId, draft.date, draft.weather);
    args.seed = draft;
    this.stack.pushPathByName('edit', args);
  }

  private confirm(d: Draft): void {
    this.getUIContext().showAlertDialog({
      title: '放弃这份草稿？', message: d.diaryId ? '已保存的日记不会受影响。' : '草稿和它的选段对话将一起删除。',
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: { value: '放弃', fontColor: Theme.red, action: () => {
        this.vm.changeDraft(d.key).catch(() => notice(this.getUIContext(), '无法清除草稿，请重试'));
      } }
    });
  }

  build() {
    NavDestination() {
      Column() {
        Row() {
          TopBar({ title: '草稿箱', back: () => this.stack.pop() })
        }.width('100%').padding(8)
        List({ space: 14 }) {
          ListItem() {
            Text(this.vm.drafts.length ? '仅在本机加密暂存。轻点草稿接着写。' : '暂时没有未完成的日记。')
              .fontSize(14).fontColor(Theme.soft)
          }
          ForEach(this.vm.drafts, (d: Draft) => {
            ListItem() {
              Row() {
                Column({ space: 9 }) {
                  Text((d.diaryId ? '编辑中   ' : '新日记   ') + d.date)
                    .fontColor(Theme.accent).fontSize(13)
                  Text(d.title || d.content || '未命名草稿').fontColor(Theme.ink).fontSize(17)
                    .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
                  Text('暂存于 ' + dayKey(new Date(d.changed)) + '  ' + clockText(d.changed))
                    .fontColor(Theme.faint).fontSize(12)
                }.alignItems(HorizontalAlign.Start).layoutWeight(1).onClick(() => this.restore(d))
                IconButton({ icon: $r('app.media.ic_trash'), tint: Theme.red,
                  label: '放弃草稿', action: () => this.confirm(d) })
              }.backgroundColor(Theme.white).padding(18).borderRadius(20).width('100%')
            }
          }, (d: Draft) => d.key + '-' + d.changed)
        }.padding({ left: 20, right: 20 }).layoutWeight(1).width('100%')
      }.height('100%').width('100%').backgroundColor(Theme.paper)
    }.hideTitleBar(true)
  }
}
