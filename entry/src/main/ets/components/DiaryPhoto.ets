import { Theme } from '../constants/Theme';
import { DiaryViewModel } from '../viewmodel/DiaryViewModel';
import { pickPhoto } from '../service/PhotoService';
import { notice } from '../utils/Notice';

@ComponentV2
export struct DiaryPhoto {
  @Require @Param vm: DiaryViewModel;
  @Require @Param diaryId: number;
  @Require @Param version: number;
  @Param editable: boolean = false;
  @Param pending: string | undefined = undefined;
  @Event change: (value: string | undefined) => void = () => {};
  @Event busy: (value: boolean) => void = () => {};
  @Local saved: string = '';
  @Local loading: boolean = false;
  @Local failed: boolean = false;
  @Local expanded: boolean = false;
  @Local selecting: boolean = false;
  private revision: number = 0;

  @Computed
  get preview(): string {
    return this.pending ?? this.saved;
  }

  aboutToAppear(): void {
    this.load();
  }

  aboutToDisappear(): void {
    this.revision++;
  }

  @Monitor('version')
  private async load(): Promise<void> {
    if (!this.diaryId) return;
    const token = ++this.revision;
    this.loading = true;
    this.failed = false;
    try {
      const photo = await this.vm.photo(this.diaryId);
      if (token === this.revision) this.saved = photo;
    } catch {
      if (token === this.revision) this.failed = true;
    } finally {
      if (token === this.revision) this.loading = false;
    }
  }

  private async select(): Promise<void> {
    if (this.selecting || this.loading || this.vm.writing) return;
    const token = this.revision;
    this.getUIContext().getFocusController().clearFocus();
    this.selecting = true;
    this.busy(true);
    try {
      const value = await pickPhoto();
      if (value && token === this.revision) this.change(value);
    } catch {
      if (token === this.revision) notice(this.getUIContext(), '未能添加，请换一张较小的照片。');
    } finally {
      if (token === this.revision) {
        this.busy(false);
        this.selecting = false;
      }
    }
  }

  build() {
    if (this.failed) {
      Button('照片读取失败，点此重试').fontSize(14).backgroundColor(Theme.mint)
        .fontColor(Theme.accent).onClick(() => this.load())
    } else {
      if (this.preview) {
        Image(this.preview).width('100%').height(this.expanded ? 420 : 172).borderRadius(16)
          .objectFit(this.expanded ? ImageFit.Contain : ImageFit.Cover)
          .margin({ top: 10 }).backgroundColor(Theme.paper)
          .accessibilityText(this.expanded ? '收起照片' : '查看完整照片')
          .onClick(() => this.expanded = !this.expanded)
      }
      if (this.editable) {
        Row({ space: 10 }) {
          Button(this.selecting ? '处理中…' : (this.preview ? '更换照片' : '添加照片'))
            .fontSize(13).height(32).fontColor(Theme.accent).backgroundColor(Theme.mint).onClick(() => this.select())
          if (this.preview) {
            Text('移除').fontSize(14).height(38).fontColor(Theme.red)
              .onClick(() => { this.expanded = false; this.change(this.saved ? '' : undefined); })
          } else if (this.pending === '' && this.saved) {
            Text('撤销移除').height(38).fontSize(14).fontColor(Theme.accent).onClick(() => this.change(undefined))
          }
          Blank()
          Text('仅存本机').fontSize(12).fontColor(Theme.soft)
        }.width('100%').height(44).enabled(!this.selecting && !this.loading)
      }
    }
  }
}
