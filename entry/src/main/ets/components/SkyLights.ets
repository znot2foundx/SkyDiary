import { FIREFLIES, METEORS, RAINBOW, LANTERNS } from '../model/Atmosphere';

// Paint the shapes once. Each depth layer moves separately in the compositor.
// Coordinates are in vp, relative to the visible sky, shoreline and lake.
@ComponentV2
struct LightPlane {
  @Require @Param kind: string;
  @Require @Param depth: number;
  @Require @Param density: number;
  @Require @Param tempo: number;
  @Require @Param still: boolean;
  @Local moving: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  private glow(x: number, y: number, size: number, color: string): void {
    const c = this.ctx;
    const light = c.createRadialGradient(x, y, 0, x, y, size);
    light.addColorStop(0, color);
    light.addColorStop(1, '#00FFE592');
    c.fillStyle = light;
    c.fillRect(x - size, y - size, size * 2, size * 2);
  }

  private spark(x: number, y: number, size: number): void {
    const c = this.ctx;
    c.beginPath();
    c.moveTo(x, y - size * 1.3);
    c.quadraticCurveTo(x + 0.12 * size, y - 0.12 * size, x + size, y);
    c.quadraticCurveTo(x + 0.12 * size, y + 0.12 * size, x, y + size * 1.3);
    c.quadraticCurveTo(x - 0.12 * size, y + 0.12 * size, x - size, y);
    c.quadraticCurveTo(x - 0.12 * size, y - 0.12 * size, x, y - size * 1.3);
    c.fillStyle = '#FFFEE2';
    c.fill();
  }

  private fireflies(w: number, h: number): void {
    const c = this.ctx;
    for (let i = 0; i < Math.round(25 * this.density); i++) {
      const n = i * 3 + this.depth;
      const x = w * (0.035 + 0.93 * ((n * 73 + 5) % 101) / 101);
      const y = h * (0.27 + 0.55 * Math.sqrt(((n * 61 + n * n + 7) % 137) / 137));
      const r = 0.9 + this.depth * 0.62 + (n % 5) * 0.22;
      this.glow(x, y, r * 6.1, '#EEFFF25C');
      this.glow(x, y, r * 2.5, '#FFFFF97E');
      c.fillStyle = '#FFFFDC';
      c.beginPath();
      c.arc(x, y, r, 0, 2 * Math.PI);
      c.fill();
      if (n % 5 === 0) this.spark(x, y, 2.4 * r);
    }
  }

  private lantern(x: number, y: number, s: number, tilt: number): void {
    const c = this.ctx;
    this.glow(x, y, s * 2.5, '#A7FFAB41');
    c.save();
    c.translate(x, y);
    c.rotate(tilt);
    c.scale(s, s);
    const paper = c.createLinearGradient(0, -1, 0, 1);
    paper.addColorStop(0, '#F58B59');
    paper.addColorStop(0.65, '#FFB952');
    paper.addColorStop(1, '#FFF2A4');
    c.fillStyle = paper;
    c.beginPath();
    c.moveTo(-0.43, 0.84);
    c.lineTo(-0.67, -0.51);
    c.quadraticCurveTo(-0.66, -1.04, 0, -1);
    c.quadraticCurveTo(0.66, -1.04, 0.67, -0.51);
    c.lineTo(0.43, 0.84);
    c.closePath();
    c.fill();
    c.fillStyle = '#88E45237';
    c.beginPath();
    c.moveTo(-0.43, 0.84);
    c.lineTo(-0.67, -0.51);
    c.quadraticCurveTo(-0.6, -0.89, -0.23, -0.92);
    c.lineTo(-0.15, 0.84);
    c.fill();
    c.fillStyle = '#FFE5A1';
    c.beginPath();
    c.ellipse(0, 0.83, 0.43, 0.12, 0, 0, 2 * Math.PI);
    c.fill();
    c.fillStyle = '#FFFDD9';
    c.beginPath();
    c.ellipse(0, 0.56, 0.17, 0.39, 0, 0, 2 * Math.PI);
    c.fill();
    c.restore();
  }

  private lanterns(w: number, h: number): void {
    for (let i = 0; i < Math.round(6 * this.density); i++) {
      const n = i * 3 + this.depth;
      const x = w * (0.058 + 0.89 * ((n * 39 + 3) % 97) / 97);
      const y = h * (0.22 + 0.37 * ((n * 47 + 29) % 101) / 101);
      const s = (5 + this.depth * 3.6 + i % 4) * Math.min(1.4, w / 380);
      this.lantern(x, y, s, (n % 7 - 3) / 16);
      this.spark(x + s * 1.5, y - s * 1.8, 2.3);
    }
  }

  private rainbow(w: number, h: number): void {
    const c = this.ctx;
    const colors = ['#DAFD786D', '#E9FFB55A', '#F0FFEB8A', '#D986D7AD', '#DE79C5EF', '#C39793DC', '#ACDE99DB'];
    const line = w * 0.012;
    c.save();
    c.translate(w * 0.49, h * 0.52);
    c.scale(1, h * 0.37 / w);
    c.lineWidth = line * 1.09;
    for (let i = 0; i < colors.length; i++) {
      c.strokeStyle = colors[i];
      c.beginPath();
      c.arc(0, 0, w * 0.66 - i * line, Math.PI, Math.PI * 2);
      c.stroke();
    }
    c.restore();
    for (let i = 0; i < 25 * this.density; i++) {
      const x = w * ((i * 59 + 11) % 107) / 107;
      const y = h * (0.24 + 0.12 * ((i * 13 + 9) % 19) / 19 + 0.38 * Math.pow(x / w - 0.5, 2));
      this.glow(x, y, 13, '#F4FFEB86');
      this.spark(x, y, 3 + i % 5);
    }
  }

  private meteors(w: number, h: number): void {
    const c = this.ctx;
    for (let i = 0; i < Math.ceil(2 * this.density); i++) {
      const x = w * (0.19 + this.depth * 0.28 + i * 0.17);
      const y = h * (0.21 + (this.depth * 0.085 + i * 0.14) % 0.24);
      const len = w * (0.15 + (this.depth % 2) * 0.1);
      const ray = c.createLinearGradient(x, y, x + len, y - len * 0.56);
      ray.addColorStop(0, '#FFFFF7');
      ray.addColorStop(0.4, '#BCFFE7A0');
      ray.addColorStop(1, '#00B3D1FF');
      c.fillStyle = ray;
      c.beginPath();
      c.moveTo(x, y - 1.5);
      c.lineTo(x + len, y - len * 0.56);
      c.lineTo(x, y + 1.5);
      c.fill();
      this.glow(x, y, 18, '#CDFFE79D');
      this.spark(x, y, 5);
    }
  }

  private paint(): void {
    const w = this.ctx.width;
    const h = this.ctx.height;
    if (!w || !h) return;
    this.ctx.clearRect(0, 0, w, h);
    if (this.kind === FIREFLIES) this.fireflies(w, h);
    if (this.kind === RAINBOW) this.rainbow(w, h);
    if (this.kind === METEORS) this.meteors(w, h);
    if (this.kind === LANTERNS) this.lanterns(w, h);
  }

  @Computed
  get period(): number {
    const span = this.kind === LANTERNS ? 6500 : (this.kind === METEORS ? 3200 : 2100);
    return Math.round((span + 710 * this.depth) / this.tempo);
  }

  build() {
    Stack() {
      Canvas(this.ctx).width('100%').height('100%')
        .onReady(() => this.paint()).onSizeChange(() => this.paint())
        .translate({
          x: this.moving ? (this.kind === METEORS ? -110 : (this.kind === RAINBOW ? 0 : 12 - 11 * this.depth)) : 0,
          y: this.moving ? (this.kind === METEORS ? 62 : (this.kind === LANTERNS ? -80 :
            (this.kind === RAINBOW ? 0 : -10 - this.depth * 5))) : 0
        })
        .animation({ duration: this.period, delay: this.depth * 350, curve: Curve.EaseInOut,
          playMode: this.kind === METEORS || this.kind === LANTERNS ? PlayMode.Normal : PlayMode.Alternate,
          iterations: -1 })
    }.width('100%').height('100%')
      // A moving light should be invisible when it wraps back to its starting point.
      .opacity(this.still || this.moving ? 1 : (this.kind === FIREFLIES ? 0.33 : (this.kind === RAINBOW ? 0.77 : 0)))
      .animation({ duration: this.kind === METEORS || this.kind === LANTERNS ? this.period / 2 : this.period,
        delay: this.depth * 350, curve: Curve.EaseInOut, playMode: PlayMode.Alternate, iterations: -1 })
      .onAppear(() => this.moving = !this.still)
  }
}

@ComponentV2
export struct SkyLights {
  @Require @Param kind: string;
  @Require @Param density: number;
  @Require @Param tempo: number;
  @Require @Param still: boolean;

  build() {
    Stack() {
      ForEach(this.kind === RAINBOW ? [0] : [0, 1, 2], (depth: number) => {
        LightPlane({ kind: this.kind, density: this.density, tempo: this.tempo, still: this.still, depth: depth })
          .transition(TransitionEffect.OPACITY.animation({ duration: this.still ? 0 : 500 }))
      }, (depth: number) => [this.kind, this.density, this.tempo, this.still, depth].join('-'))
    }.width('100%').height('100%')
  }
}
