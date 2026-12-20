// Two identical tiles slide by one viewport. Positions at the seam match,
// including the clouds whose tips straddle a tile edge.
@ComponentV2
struct CloudBand {
  @Require @Param scene: string;
  @Require @Param near: boolean;
  @Require @Param cover: number;
  @Require @Param period: number;
  @Require @Param reverse: boolean;
  @Local moving: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  private paint(): void {
    const c = this.ctx;
    const w = c.width / 2;
    const h = c.height;
    if (w <= 0 || h <= 0) return;
    c.clearRect(0, 0, w * 2, h);
    const dark = this.scene.startsWith('night') || this.scene === 'storm';
    const warm = ['sunset', 'blossom', 'celebration'].includes(this.scene);
    const count = 2 + Math.round(this.cover * 3);
    for (let i = 0; i < count; i++) {
      const r = w * (this.near ? 0.18 : 0.115) * (0.65 + this.cover * 0.45 + (i * 7 % 5) * 0.08);
      const y = h * (this.near ? 0.54 + (i * 43 % 79) / 243 : 0.17 + (i * 31 % 69) / 228);
      const height = r * (0.16 + (i * 5 % 3) * 0.047);
      const wash = c.createLinearGradient(0, y - height, 0, y + height * 0.25);
      wash.addColorStop(0, dark ? '#FFB7C8EB' : warm ? '#FFFDE5BF' : '#FFFFFDF5');
      wash.addColorStop(1, dark ? '#4098ACCA' : warm ? '#60FFB8A5' : '#65C5DEEA');
      c.fillStyle = wash;
      for (let k = -1; k <= 2; k++) {
        const x = w * (k + (i + (this.near ? 0.32 : 0.81)) / count);
        c.beginPath();
        c.moveTo(x - r, y);
        c.bezierCurveTo(x - 0.78 * r, y - 0.11 * height, x - 0.73 * r, y - 0.77 * height,
          x - 0.39 * r, y - 0.54 * height);
        c.bezierCurveTo(x - 0.19 * r, y - 1.4 * height, x + 0.23 * r, y - 1.1 * height,
          x + 0.32 * r, y - 0.38 * height);
        c.bezierCurveTo(x + 0.66 * r, y - 0.63 * height, x + 0.68 * r, y - 0.08 * height, x + r, y);
        c.quadraticCurveTo(x, y + height * 0.27, x - r, y);
        c.fill();
      }
    }
  }

  build() {
    Canvas(this.ctx).width('200%').height('100%')
      .onReady(() => this.paint()).onSizeChange(() => this.paint())
      .opacity((this.near ? 0.33 : 0.21) + 0.29 * this.cover)
      .translate({ x: this.moving !== this.reverse ? '-50%' : '0%' })
      .animation({ duration: this.period, curve: Curve.Linear, iterations: -1, playMode: PlayMode.Normal })
      .onAppear(() => this.moving = true)
  }
}

@ComponentV2
export struct CloudDrift {
  @Require @Param scene: string;
  @Require @Param clouds: number;
  @Require @Param speed: number;
  @Require @Param reverse: boolean;
  @Require @Param tempo: number;

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      ForEach([0, 1], (i: number) => {
        CloudBand({ scene: this.scene, near: i === 1, reverse: this.reverse, cover: this.clouds,
          period: Math.round((i === 0 ? 57000 : 33000) / (this.speed * this.tempo)) })
      }, (i: number) => [this.scene, this.clouds, this.reverse, this.speed, this.tempo, i].join('-'))
    }.width('100%').height('46%').clip(true).hitTestBehavior(HitTestMode.None)
  }
}
