import { Landscape } from '../model/Landscape';
import { CloudDrift } from './CloudDrift';
import { displaySync } from '@kit.ArkGraphics2D';
import { sceneForEffect } from '../model/Atmosphere';
import { AtmosphereViewModel } from '../viewmodel/AtmosphereViewModel';
import { SkyLights } from './SkyLights';

function artwork(scene: string): Resource {
  switch (scene) {
    case 'blossom': return $r('app.media.sky_blossom');
    case 'forest': return $r('app.media.sky_forest');
    case 'coast': return $r('app.media.sky_coast');
    case 'celebration': return $r('app.media.sky_celebration');
    case 'sunset': return $r('app.media.sky_sunset');
    case 'sun': return $r('app.media.sky_sun');
    case 'night': return $r('app.media.sky_night');
    case 'cloud': return $r('app.media.sky_cloud');
    case 'nightCloud': return $r('app.media.sky_night_cloud');
    case 'rain': return $r('app.media.sky_rain');
    case 'nightRain': return $r('app.media.sky_night_rain');
    case 'snow': return $r('app.media.sky_snow');
    case 'nightSnow': return $r('app.media.sky_night_snow');
    case 'storm': return $r('app.media.sky_storm');
    case 'nightStorm': return $r('app.media.sky_night_storm');
    case 'fog': return $r('app.media.sky_fog');
    case 'nightFog': return $r('app.media.sky_night_fog');
    default: return $r('app.media.sky_overcast');
  }
}

// Paint once per scene and size. Only the compositor moves this transparent
// layer. The image, status bar, journal cards and controls remain stationary.
@ComponentV2
struct WeatherMotion {
  @Require @Param scene: string;
  @Param tempo: number = 1;
  @Param density: number = 0.65;
  @Local moving: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  @Computed
  get snow(): boolean {
    return this.scene === 'snow' || this.scene === 'nightSnow';
  }

  @Computed
  get storm(): boolean {
    return this.scene === 'storm' || this.scene === 'nightStorm';
  }

  @Computed
  get festive(): boolean {
    return this.scene === 'celebration' || this.scene === 'blossom' || this.scene === 'forest';
  }

  @Computed
  get falling(): boolean {
    return this.festive || this.snow || this.storm || this.scene === 'rain' || this.scene === 'nightRain';
  }

  @Computed
  get drifting(): boolean {
    return !this.falling && this.scene !== 'sun' && this.scene !== 'night' && this.scene !== 'sunset';
  }

  private scatter(w: number, h: number): void {
    const c = this.ctx;
    const ribbons = this.scene === 'celebration';
    const petals = this.scene === 'blossom';
    const palette = ribbons ? ['#F85E63', '#008F95', '#E69B28', '#9262C6', '#FC8A52', '#FBFFEF'] :
      (petals ? ['#ED7796', '#FFB5BC', '#FFEDF1', '#F38AA8'] : ['#82AB5F', '#39745E', '#BED36F', '#FFDC72']);
    const band = h / 4;
    for (let i = 0; i < Math.round((ribbons ? 24 : 12) * this.density / 0.65); i++) {
      const x = w * ((i * 43 + 13) % 101) / 101;
      const f = ((i * i * 13 + i * 11) % 107) / 107;
      for (let row = -1; row < 4; row++) {
        c.save();
        c.translate(x, band * (row + f));
        c.rotate(((i * 37) % 120 - 60) / 54);
        c.fillStyle = palette[i % palette.length];
        c.strokeStyle = palette[i % palette.length];
        if (ribbons) {
          if (i % 4 === 0) {
            c.lineWidth = 3;
            c.beginPath();
            c.moveTo(0, -10);
            c.bezierCurveTo(14, -6, -11, 4, 1, 10);
            c.stroke();
          } else {
            c.fillRect(-2, -4, 3 + i % 3, 6 + i % 7);
          }
        } else {
          const size = 4 + i % 5;
          c.beginPath();
          c.moveTo(0, size);
          c.bezierCurveTo(-size, 0, -size * 0.5, -size, 0, petals ? -size * 0.6 : -size);
          c.bezierCurveTo(size * 0.6, -size, size, 0, 0, size);
          c.fill();
        }
        c.restore();
      }
    }
  }

  private precipitation(w: number, h: number): void {
    const c = this.ctx;
    const band = h / 4;
    const count = Math.round((this.storm ? 54 : (this.snow ? 28 : 36)) * this.density / 0.65);
    c.strokeStyle = this.storm ? '#97D2E5FB' : '#A9E7F5FF';
    c.lineWidth = this.storm ? 1.6 : 1.28;
    c.lineCap = 'round';
    c.beginPath();
    for (let i = 0; i < count; i++) {
      const x = w * ((i * 67 + 19) % 101) / 101;
      const offset = ((i * 47 + i * i * 7) % 137) / 137;
      const length = (this.storm ? 13 : 6) + (i * 13 % 11);
      for (let row = -1; row < 4; row++) {
        const y = band * (row + offset);
        if (this.snow) {
          c.fillStyle = i % 3 ? '#B8F5FBFF' : '#F7FFFFFF';
          c.beginPath();
          c.arc(x, y, 0.8 + (i % 5) * 0.47, 0, Math.PI * 2);
          c.fill();
        } else {
          c.moveTo(x, y);
          c.lineTo(x - length * 0.38, y + length);
        }
      }
    }
    if (!this.snow) c.stroke();
  }

  private shimmer(w: number, h: number): void {
    const c = this.ctx;
    const night = this.scene === 'night';
    const glow = c.createRadialGradient(w * 0.76, h * 0.26, 0, w * 0.76, h * 0.26, w * 0.49);
    glow.addColorStop(0, night ? '#87FFFDE2' : '#DDFFF7D5');
    glow.addColorStop(0.33, night ? '#43EEE9FF' : '#88FFDF89');
    glow.addColorStop(1, '#00FFCE77');
    c.fillStyle = glow;
    c.fillRect(0, 0, w, h);
    c.fillStyle = '#EFFFFEE9';
    if (!night) return;
    for (let i = 0; i < Math.round(48 * this.density / 0.65); i++) {
      const x = w * ((i * 67 + 5) % 103) / 103;
      const y = h * (0.07 + 0.28 * ((i * 31 + i * i) % 157) / 157);
      const r = i % 6 === 0 ? 3.5 : 1.1;
      c.fillStyle = i % 3 === 0 ? '#FFF1BC' : '#F4FBFF';
      c.beginPath();
      c.moveTo(x, y - r * 1.45);
      c.lineTo(x + r * 0.3, y - r * 0.3);
      c.lineTo(x + r, y);
      c.lineTo(x + r * 0.3, y + r * 0.3);
      c.lineTo(x, y + r * 1.45);
      c.lineTo(x - r * 0.3, y + r * 0.3);
      c.lineTo(x - r, y);
      c.lineTo(x - r * 0.3, y - r * 0.3);
      c.closePath();
      c.fill();
    }
  }

  private vapour(w: number, h: number): void {
    const c = this.ctx;
    const mist = this.scene === 'fog' || this.scene === 'nightFog';
    c.fillStyle = this.scene.startsWith('night') ? '#42687FAA' : '#65FFFEF7';
    for (let i = 0; i < 4; i++) {
      const x = w * [0.17, 0.67, 0.85, 0.32][i];
      const y = h * (mist ? 0.333 + i * 0.046 : 0.15 + i * 0.07);
      const r = w * (mist ? 0.45 : 0.15 + i * 0.013);
      c.beginPath();
      c.moveTo(x - r, y);
      if (mist) {
        c.bezierCurveTo(x - r * 0.68, y - 13, x + r * 0.66, y - 9, x + r, y);
      } else {
        c.bezierCurveTo(x - r * 0.9, y - 8, x - r * 0.5, y - 12, x - r * 0.4, y - 9);
        c.bezierCurveTo(x - r * 0.15, y - 30, x + r * 0.3, y - 24, x + r * 0.45, y - 10);
        c.bezierCurveTo(x + r * 0.7, y - 14, x + r * 0.94, y - 5, x + r, y);
      }
      c.closePath();
      c.fill();
    }
  }

  private paint(): void {
    const w = this.ctx.width;
    const h = this.ctx.height;
    if (w <= 0 || h <= 0) return;
    this.ctx.clearRect(0, 0, w, h);
    if (this.festive) this.scatter(w, h);
    else if (this.falling) this.precipitation(w, h);
    else if (this.drifting) this.vapour(w, h);
    else this.shimmer(w, h);
  }

  build() {
    Canvas(this.ctx)
      .width('100%').height(this.falling ? '133.3333%' : '100%')
      .onReady(() => this.paint()).onSizeChange(() => this.paint())
      .translate({ y: this.falling && !this.moving ? '-25%' : 0,
        x: this.drifting ? (this.moving ? '12%' : '-12%') : 0 })
      .opacity(this.falling ? 0.88 : (this.moving ? 0.95 : 0.22))
      .animation({ duration: Math.round((this.festive ? (this.scene === 'celebration' ? 2100 : 4800) :
        (this.snow ? 5100 : (this.storm ? 910 : (this.falling ? 1600 : (this.drifting ? 6500 : 2600))))) / this.tempo),
        playMode: this.falling ? PlayMode.Normal : PlayMode.Alternate,
        curve: this.falling ? Curve.Linear : Curve.EaseInOut, iterations: -1 })
      .onAppear(() => this.moving = true)
  }
}

// Only the water strip is repainted. Independent phases keep the distant
// glints and nearby ripples from moving like one rigid sheet.
@ComponentV2
struct Ripples {
  @Require @Param scene: string;
  @Param tempo: number = 1;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private sync?: displaySync.DisplaySync;
  private time: number = 0;
  private last: number = 0;

  private start(): void {
    if (this.sync) return;
    const sync = displaySync.create();
    sync.setExpectedFrameRateRange({ min: 15, expected: 30, max: 30 });
    sync.on('frame', (frame: displaySync.IntervalInfo) => {
      if (!this.sync) return;
      if (this.last > 0) {
        this.time += Math.min(0.08, Math.max(0, (frame.timestamp - this.last) / 1e9)) * this.tempo;
      }
      this.last = frame.timestamp;
      this.paint();
    });
    this.sync = sync;
    sync.start();
  }

  aboutToDisappear(): void {
    this.sync?.stop();
    this.sync?.off('frame');
    this.sync = undefined;
    this.last = 0;
  }

  private paint(): void {
    const c = this.ctx;
    const w = c.width;
    const h = c.height;
    if (w <= 0 || h <= 0) return;
    c.clearRect(0, 0, w, h);
    const coast = this.scene === 'coast';
    const rain = /rain|storm/i.test(this.scene);
    const t = this.time * (coast ? 1.24 : 1);
    c.lineCap = 'round';
    for (let i = 0; i < (coast ? 29 : 22); i++) {
      const depth = (i * 41 % 97) / 97;
      const u = (t / (3.7 + i % 6 * 0.51) + i * 0.618) % 1;
      const light = Math.sin(Math.PI * u);
      const phase = t * (1.1 + 0.17 * (i % 4)) + i * 2.4;
      const spread = coast ? 0.69 : 0.42 + 0.12 * (1 - depth);
      const anchor = 0.51 + spread * ((i * 67 % 101) / 101 - 0.5);
      const byBoat = !coast && depth > 0.64 && depth < 0.94 && anchor > 0.37 && anchor < 0.64;
      const x = w * (byBoat ? (i % 2 ? 0.32 : 0.68) : anchor) + (4 + 5 * depth) * Math.sin(phase * 0.52);
      // Leave the distant headland and the painted boat clear.
      const y = h * (0.22 + 0.66 * depth) + Math.cos(phase) * (0.5 + depth) + u * (coast ? 6 : 3);
      const len = w * (coast ? 0.067 : 0.043) * (0.55 + depth) * (0.25 + 0.9 * light);
      c.globalAlpha = (0.32 + 0.42 * depth) * light * light;
      c.strokeStyle = i % 3 === 0 ? '#FFFFFF' : '#FFF6D8';
      c.lineWidth = 0.65 + depth * 0.88;
      c.beginPath();
      c.moveTo(x - len, y + Math.sin(phase) * 1.4);
      c.bezierCurveTo(x - len * 0.38, y + 2.1 * Math.cos(phase), x + len * 0.42,
        y - 2.1 * Math.sin(phase), x + len, y + Math.cos(phase) * 1.2);
      c.stroke();
    }
    if (rain) {
      for (let i = 0; i < 9; i++) {
        const u = (t / (1.7 + i % 4 * 0.28) + i * 0.37) % 1;
        c.globalAlpha = 0.68 * Math.sin(Math.PI * Math.sqrt(u));
        c.strokeStyle = '#E5F7FA';
        c.lineWidth = 1;
        c.beginPath();
        c.ellipse(w * (0.28 + (i * 31 % 59) / 122), h * (0.22 + (i * 51 % 83) / 130),
          1 + 13 * u, 0.3 + 2.7 * u, 0, 0, 2 * Math.PI);
        c.stroke();
      }
    }
    c.globalAlpha = 1;
  }

  build() {
    Canvas(this.ctx).width('100%').height('100%').onReady(() => {
      this.paint();
      this.start();
    })
  }
}

// Keep the outgoing illustration opaque until its replacement is decoded.
// Only still art is double-buffered. Rapid reversals reuse the same two images.
@ComponentV2
struct SceneBackdrop {
  @Require @Param scene: string;
  @Require @Param smooth: boolean;
  @Local layers: string[] = [];
  @Local blend: number = 0;
  private revision: number = 0;
  private fading: boolean = false;

  aboutToAppear(): void {
    this.layers = [this.scene];
  }

  aboutToDisappear(): void {
    this.revision++;
  }

  @Monitor('scene', 'smooth')
  private change(): void {
    if (!this.smooth) {
      this.revision++;
      this.fading = false;
      this.layers = [this.scene];
      this.blend = 0;
      return;
    }
    if (this.fading) {
      // A third destination waits for this dissolve. Only the latest is kept.
      const index = this.layers.indexOf(this.scene);
      if (index >= 0 && this.blend !== index) this.fade(index);
      return;
    }
    const base = this.layers[0];
    this.layers = base === this.scene ? [base] : [base, this.scene];
  }

  private fade(target: number): void {
    const id = ++this.revision;
    const reverse = this.fading;
    this.fading = true;
    this.getUIContext().animateTo({
      duration: reverse ? 380 : 820, delay: reverse ? 0 : 100, curve: Curve.EaseInOut,
      onFinish: () => {
        if (id !== this.revision) return;
        this.fading = false;
        this.layers = [this.layers[target]];
        this.blend = 0;
        if (this.scene !== this.layers[0]) this.change();
      }
    }, () => this.blend = target);
  }

  build() {
    Stack() {
      ForEach(this.layers, (name: string) => {
        Image(artwork(name)).width('100%').height('100%').objectFit(ImageFit.Cover)
          .opacity(this.layers[0] === name ? 1 : this.blend)
          .onComplete((event) => {
            if (event?.loadingStatus === 1 && !this.fading && this.layers[1] === name) this.fade(1);
          })
          .onError(() => {
            if (!this.fading && this.layers[1] === name) this.layers = [this.layers[0]];
          })
      }, (name: string) => name)
    }.width('100%').height('100%')
  }
}

@ComponentV2
export struct LakeScene {
  @Require @Param scene: string;
  @Param sky: Landscape | undefined = undefined;
  @Param accent: string = '';
  @Param secondary: string = '';
  @Param warmth: number = 0;
  @Param density: number = 0.65;
  @Param tempo: number = 1;
  @Param animate: boolean = true;
  @Param intensity: number = 1;
  @Param reduced: boolean = false;

  @Computed
  get smooth(): boolean {
    return this.animate && !this.reduced;
  }

  private dissolve(delay: number): TransitionEffect {
    return TransitionEffect.asymmetric(
      TransitionEffect.OPACITY.animation({ duration: this.smooth ? 730 : 0,
        delay: this.smooth ? delay : 0, curve: Curve.EaseInOut }),
      TransitionEffect.OPACITY.animation({ duration: this.smooth ? 340 : 0, curve: Curve.EaseOut }));
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      SceneBackdrop({ scene: this.scene, smooth: this.smooth })
      ForEach(this.sky && ['dawn', 'dusk', 'twilight'].includes(this.sky.phase) ? [this.sky.phase] : [],
        (phase: string) => {
          Row().width('100%').height('100%').linearGradient({ angle: 180,
            colors: phase === 'twilight' ? [['#70373178', 0], ['#67FF9A8B', 0.43], ['#00224165', 1]] :
              phase === 'dawn' ? [['#67998BD1', 0], ['#94FFCAA1', 0.39], ['#0EFFE3E1', 0.85]] :
              [['#40E57C78', 0], ['#5CFB9956', 0.43], ['#14484578', 1]] })
            .transition(this.dissolve(70))
        }, (phase: string) => phase)
      if (this.smooth) {
        ForEach([this.scene], (name: string) => {
          Stack({ alignContent: Alignment.Top }) {
            CloudDrift({ scene: name, clouds: this.sky?.clouds ?? 0.33, speed: this.sky?.drift ?? 1,
              reverse: this.sky?.reverse ?? false, tempo: this.tempo })
            ForEach([this.tempo], (rate: number) => {
              WeatherMotion({ scene: name, tempo: rate, density: this.density })
            }, (rate: number) => rate.toString() + '-' + this.density.toString())
            Column() {
              Blank().height('49%')
              Row() {
                Ripples({ scene: name, tempo: this.tempo })
              }.width('100%').height('13%')
            }.width('100%').height('100%')
          }.width('100%').height('100%').transition(this.dissolve(120))
        }, (name: string) => name)
      }
      Row().width('100%').height('100%').backgroundColor('#FF9B46')
        .opacity(Math.max(0, this.warmth) * 0.29).animation({ duration: this.smooth ? 750 : 0 })
      Row().width('100%').height('100%').backgroundColor('#4775C9')
        .opacity(Math.max(0, -this.warmth) * 0.29).animation({ duration: this.smooth ? 750 : 0 })
      if (this.secondary && this.animate) {
        SkyLights({ kind: this.secondary, density: this.density * 0.72, tempo: this.tempo * 0.84,
          still: this.reduced, distant: true })
          .transition(this.dissolve(230))
      }
      if (this.accent && this.animate) {
        SkyLights({ kind: this.accent, density: this.density, tempo: this.tempo, still: this.reduced })
          .transition(this.dissolve(140))
      }
      Row().width('100%').height('100%').backgroundColor('#F1F6F8')
        .opacity((1 - this.intensity) * 0.76).animation({ duration: this.smooth ? 640 : 0 })
    }.width('100%').height('100%').clip(true)
    .hitTestBehavior(HitTestMode.None).accessibilityLevel('no-hide-descendants')
  }
}

@ComponentV2
export struct AtmosphereLayer {
  @Require @Param vm: AtmosphereViewModel;
  @Param live: Landscape = new Landscape();
  @Param always: boolean = false;
  @Param active: boolean = true;

  build() {
    if (this.always || this.vm.current) {
      LakeScene({ scene: sceneForEffect(this.vm.current?.type ?? '', this.live.scene), tempo: this.vm.tempo,
        sky: !this.vm.current || this.vm.current.type === 'live' ? this.live : undefined,
        accent: this.vm.current?.accent ?? '', secondary: this.vm.current?.secondary ?? '',
        warmth: this.vm.current?.warmth ?? this.live.warmth, density: this.vm.current?.density ?? this.live.density,
        intensity: this.vm.current?.intensity ?? 1, animate: this.active, reduced: this.vm.reduced })
    }
  }
}
