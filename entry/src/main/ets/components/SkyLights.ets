import { FIREFLIES, METEORS, RAINBOW, LANTERNS, PLANES, STARS, BURSTS, HEARTS, BUBBLES, NOTES } from '../model/Atmosphere';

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
      const x = w * (i === 0 ? [0.055, 0.94, 0.09][this.depth] : 0.058 + 0.89 * ((n * 39 + 3) % 97) / 97);
      const y = h * (i === 0 ? [0.49, 0.64, 0.77][this.depth] : 0.22 + 0.47 * ((n * 47 + 29) % 101) / 101);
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

  private plane(w: number, h: number): void {
    const c = this.ctx;
    const d = this.depth;
    const x = w * [0.12, 0.64, 0.25][d];
    const y = h * [0.42, 0.56, 0.76][d];
    const s = (0.72 + d * 0.17) * Math.min(1.45, w / 375) * (0.76 + this.density * 0.4);
    c.save();
    c.translate(x, y);
    c.scale(s, s);
    c.rotate(-0.22 - d * 0.09);
    // A dotted flight path tapers off behind the folded paper.
    for (let i = 0; i < 19; i++) {
      const t = i / 18;
      c.globalAlpha = 1 - t;
      c.fillStyle = '#FFF9E3';
      c.beginPath();
      c.arc(-16 - t * 114, 2 + 15 * Math.sin(t * 5.5) * t, 1.7 - t, 0, Math.PI * 2);
      c.fill();
    }
    c.globalAlpha = 1;
    c.fillStyle = '#376785';
    c.beginPath();
    c.moveTo(-10, -1);
    c.lineTo(-14, 12);
    c.lineTo(25, -6);
    c.fill();
    c.fillStyle = '#FFFBEC';
    c.beginPath();
    c.moveTo(-23, -12);
    c.lineTo(28, -7);
    c.lineTo(-8, 1);
    c.closePath();
    c.fill();
    c.fillStyle = '#C4E5EF';
    c.beginPath();
    c.moveTo(-8, 1);
    c.lineTo(28, -7);
    c.lineTo(-14, 12);
    c.closePath();
    c.fill();
    c.fillStyle = '#FFF3D4';
    c.beginPath();
    c.moveTo(-4, 4);
    c.lineTo(28, -7);
    c.lineTo(3, 16);
    c.closePath();
    c.fill();
    c.strokeStyle = '#E0984D';
    c.lineWidth = 1.4;
    c.beginPath();
    c.moveTo(-23, -12);
    c.lineTo(28, -7);
    c.lineTo(3, 16);
    c.stroke();
    c.restore();
  }

  private medals(w: number, h: number): void {
    const c = this.ctx;
    for (let i = 0; i < Math.ceil(6 * this.density); i++) {
      const n = 3 * i + this.depth;
      const x = w * (i === 0 ? [0.055, 0.94, 0.1][this.depth] : 0.07 + 0.86 * ((n * 37 + 6) % 97) / 97);
      const y = h * (0.32 + 0.61 * ((n * 53 + 24) % 91) / 91);
      const radius = 6 + (n * 17 % 11);
      this.glow(x, y, radius * 2.8, '#F3FFC145');
      c.save();
      c.translate(x, y);
      c.rotate((n % 5 - 2) * 0.23);
      const gold = c.createLinearGradient(0, -radius, 0, radius);
      gold.addColorStop(0, '#FFF7AA');
      gold.addColorStop(1, '#FFA733');
      c.fillStyle = gold;
      c.strokeStyle = '#FFFBE1';
      c.lineWidth = 1.4;
      c.beginPath();
      for (let k = 0; k < 10; k++) {
        const a = k * Math.PI / 5;
        const r = radius * (k % 2 ? 0.5 : 1);
        if (k === 0) c.moveTo(0, -r);
        else c.lineTo(r * Math.sin(a), -r * Math.cos(a));
      }
      c.closePath();
      c.fill();
      c.stroke();
      c.restore();
      this.spark(x + radius * 1.38, y - radius, 3.5);
    }
  }

  private fireworks(w: number, h: number): void {
    const c = this.ctx;
    const x = w * [0.18, 0.81, 0.43][this.depth];
    const y = h * [0.62, 0.44, 0.81][this.depth];
    const r = Math.min(w, h) * (0.12 + 0.03 * this.depth);
    const colors = ['#FFF8A7', '#FF937A', '#FFFBEE', '#8DE9DC'];
    this.glow(x, y, r * 0.9, '#88FFE990');
    c.lineCap = 'round';
    for (let i = 0; i < 18; i++) {
      const a = i * Math.PI / 9;
      const dx = r * Math.cos(a);
      const dy = r * Math.sin(a);
      const span = i % 2 ? 0.73 : 1;
      c.lineWidth = i % 2 ? 1.8 : 2.4;
      c.strokeStyle = colors[(i + this.depth) % colors.length];
      c.beginPath();
      c.moveTo(x + 0.33 * dx, y + 0.33 * dy);
      c.quadraticCurveTo(x + 0.6 * dx, y + 0.6 * dy - 3, x + dx * span, y + dy * span + 2);
      c.stroke();
      if (i % 3 === 0) this.spark(x + dx * 1.17, y + dy * 1.17 + 4, 3.8);
    }
  }

  private floaters(w: number, h: number): void {
    const c = this.ctx;
    const heart = this.kind === HEARTS;
    for (let i = 0; i < Math.ceil(this.density * 6); i++) {
      const id = i * 3 + this.depth;
      const x = w * (0.055 + 0.89 * ((id * 37 + 17) % 97) / 97);
      const y = h * (0.38 + 0.57 * ((id * 53 + 35) % 93) / 93);
      const r = (heart ? 6 : 9) + (id * 11 % 9) + 2 * this.depth;
      c.save();
      c.translate(x, y);
      c.rotate(heart ? (id % 5 - 2) * 0.15 : 0);
      c.lineWidth = 1.3;
      c.strokeStyle = '#D6FFF8DF';
      const wash = c.createLinearGradient(0, -r, 0, r);
      wash.addColorStop(0, heart ? '#FFFFD5B2' : '#77F6FFFF');
      wash.addColorStop(0.5, heart ? '#FAFF8D83' : '#16FFF1FC');
      wash.addColorStop(1, heart ? '#CBE35673' : '#93A6F4ED');
      c.fillStyle = wash;
      c.beginPath();
      if (heart) {
        c.moveTo(0, r * 0.9);
        c.bezierCurveTo(-2 * r, -0.4 * r, -0.63 * r, -1.46 * r, 0, -0.59 * r);
        c.bezierCurveTo(0.69 * r, -1.54 * r, 1.85 * r, -0.38 * r, 0, r * 0.9);
      } else {
        c.arc(0, 0, r, 0, Math.PI * 2);
      }
      c.fill();
      c.stroke();
      c.strokeStyle = '#F5FFFFFF';
      c.lineCap = 'round';
      c.lineWidth = 2.3;
      c.beginPath();
      c.arc(heart ? -0.4 * r : 0, heart ? -0.4 * r : 0, r * (heart ? 0.25 : 0.79), 3.55, 4.43);
      c.stroke();
      c.restore();
      if (id % 3 === 1) this.spark(x + r, y - r, 3.5);
    }
  }

  // Keep one strand of notes near either bank, visible even in long chats.
  private notes(w: number, h: number): void {
    const c = this.ctx;
    const palette = ['#F8725E', '#218B9D', '#A661AA', '#E68929'];
    for (let i = 0; i < Math.ceil(this.density * 5); i++) {
      const n = 3 * i + this.depth;
      const x = w * (i === 0 ? [0.049, 0.946, 0.094][this.depth] : 0.09 + 0.8 * ((n * 59 + 11) % 97) / 97);
      const y = h * (i === 0 ? [0.56, 0.71, 0.83][this.depth] : 0.4 + 0.52 * ((n * 31 + 12) % 67) / 67);
      const size = 0.78 + 0.13 * this.depth + 0.07 * (i % 3);
      c.save();
      c.translate(x, y);
      c.rotate((n % 5 - 2) * 0.16);
      c.scale(size, size);
      this.glow(0, 0, 22, '#8BFFECB0');
      c.lineJoin = 'round';
      c.lineCap = 'round';
      for (let part = 0; part < 2; part++) {
        const edge = part === 0;
        c.fillStyle = edge ? '#FFF8E7' : palette[n % 4];
        c.strokeStyle = edge ? '#FFF8E7' : palette[n % 4];
        c.lineWidth = edge ? 5.2 : 2.5;
        c.beginPath();
        c.moveTo(-3, 8);
        c.lineTo(-3, -9);
        c.lineTo(10, -13);
        c.lineTo(10, 4);
        c.moveTo(-3, -6);
        c.lineTo(10, -10);
        c.stroke();
        for (let j = 0; j < 2; j++) {
          c.beginPath();
          c.ellipse(-7 + 13 * j, 9 - 4 * j, edge ? 6.7 : 5.4, edge ? 5.1 : 3.8, -0.42, 0, Math.PI * 2);
          c.fill();
        }
      }
      this.spark(-12, -13, 3);
      c.restore();
    }
  }

  private paint(): void {
    const w = this.ctx.width;
    const h = this.ctx.height;
    if (!w || !h) return;
    this.ctx.clearRect(0, 0, w, h);
    if (this.kind === NOTES) this.notes(w, h);
    else if (this.floating) this.floaters(w, h);
    if (this.kind === PLANES) this.plane(w, h);
    if (this.kind === STARS) this.medals(w, h);
    if (this.kind === BURSTS) this.fireworks(w, h);
    if (this.kind === FIREFLIES) this.fireflies(w, h);
    if (this.kind === RAINBOW) this.rainbow(w, h);
    if (this.kind === METEORS) this.meteors(w, h);
    if (this.kind === LANTERNS) this.lanterns(w, h);
  }

  @Computed
  get floating(): boolean {
    return this.kind === HEARTS || this.kind === BUBBLES || this.kind === NOTES;
  }

  @Computed
  get period(): number {
    if (this.floating) return Math.round((5900 + this.depth * 920) / this.tempo);
    if (this.kind === BURSTS) return Math.round((1800 + 190 * this.depth) / this.tempo);
    if (this.kind === PLANES) return Math.round((5900 + 400 * this.depth) / this.tempo);
    const span = this.kind === LANTERNS ? 6500 : (this.kind === METEORS ? 3200 : 2100);
    return Math.round((span + 710 * this.depth) / this.tempo);
  }

  @Computed
  get wraps(): boolean {
    return this.floating || this.kind === METEORS || this.kind === LANTERNS || this.kind === PLANES || this.kind === BURSTS;
  }

  @Computed
  get burstScale(): number {
    return this.kind === BURSTS && !this.still ? (this.moving ? 1.13 : 0.25) : 1;
  }

  build() {
    Stack() {
      Canvas(this.ctx).width('100%').height('100%')
        .onReady(() => this.paint()).onSizeChange(() => this.paint())
        .scale({ x: this.burstScale, y: this.burstScale, centerX: ['18%', '81%', '43%'][this.depth],
          centerY: ['62%', '44%', '81%'][this.depth] })
        .translate({
          x: this.kind === PLANES && this.moving ? 105 : this.moving ? (this.kind === METEORS ? -110 : (this.kind === RAINBOW ? 0 : 12 - 11 * this.depth)) : 0,
          y: this.kind === PLANES && this.moving ? -76 : this.moving ? (this.kind === METEORS ? 62 : (this.floating ? -108 : this.kind === LANTERNS ? -80 :
            (this.kind === RAINBOW ? 0 : -10 - this.depth * 5))) : 0
        })
        .animation({ duration: this.period, delay: this.depth * 350, curve: Curve.EaseInOut,
          playMode: this.wraps ? PlayMode.Normal : PlayMode.Alternate,
          iterations: -1 })
    }.width('100%').height('100%')
      // A moving light should be invisible when it wraps back to its starting point.
      .opacity(this.still || this.moving ? 1 : (this.kind === FIREFLIES || this.kind === STARS ? 0.33 : (this.kind === RAINBOW ? 0.77 : 0)))
      .animation({ duration: this.wraps ? this.period / 2 : this.period,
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
  @Param distant: boolean = false;

  build() {
    Stack() {
      ForEach(this.kind === RAINBOW ? [0] : (this.distant ? [0, 1] : [0, 1, 2]), (depth: number) => {
        LightPlane({ kind: this.kind, density: this.density, tempo: this.tempo, still: this.still, depth: depth })
          .transition(TransitionEffect.OPACITY.animation({ duration: this.still ? 0 : 500 }))
      }, (depth: number) => [this.kind, this.density, this.tempo, this.still, depth].join('-'))
    }.width('100%').height('100%')
  }
}
