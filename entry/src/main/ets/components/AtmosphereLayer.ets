import { sceneForEffect } from '../model/Atmosphere';
import { AtmosphereViewModel } from '../viewmodel/AtmosphereViewModel';

function artwork(scene: string): Resource {
  switch (scene) {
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
  get falling(): boolean {
    return this.snow || this.storm || this.scene === 'rain' || this.scene === 'nightRain';
  }

  @Computed
  get drifting(): boolean {
    return !this.falling && this.scene !== 'sun' && this.scene !== 'night';
  }

  private precipitation(w: number, h: number): void {
    const c = this.ctx;
    const band = h / 4;
    const count = this.storm ? 49 : (this.snow ? 23 : 28);
    c.strokeStyle = this.storm ? '#97D2E5FB' : '#A9E7F5FF';
    c.lineWidth = this.storm ? 1.45 : 1.05;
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
    for (let i = 0; i < 19; i++) {
      const x = w * (0.35 + ((i * 31) % 53) / 125);
      const y = h * (0.505 + ((i * 61) % 83) / 1320);
      c.fillRect(x, y, w * (0.018 + 0.009 * (i % 5)), 1.2);
    }
    if (!night) return;
    for (let i = 0; i < 48; i++) {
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
    if (this.falling) this.precipitation(w, h);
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
      .animation({ duration: this.snow ? 6100 : (this.storm ? 970 : (this.falling ? 1900 : (this.drifting ? 9800 : 3300))),
        playMode: this.falling ? PlayMode.Normal : PlayMode.Alternate,
        curve: this.falling ? Curve.Linear : Curve.EaseInOut, iterations: -1 })
      .onAppear(() => this.moving = true)
  }
}

@ComponentV2
export struct LakeScene {
  @Require @Param scene: string;
  @Param animate: boolean = true;
  @Param intensity: number = 1;
  @Param reduced: boolean = false;

  build() {
    Stack({ alignContent: Alignment.Top }) {
      ForEach([this.scene], (name: string) => {
        Stack({ alignContent: Alignment.Top }) {
          Image(artwork(name)).width('100%').height('100%').objectFit(ImageFit.Cover)
          if (this.animate && !this.reduced) {
            WeatherMotion({ scene: name })
          }
        }.width('100%').height('100%')
        .transition(TransitionEffect.OPACITY.animation({ duration: this.reduced ? 0 : 490, curve: Curve.EaseInOut }))
      }, (name: string) => name)
      Row().width('100%').height('100%').backgroundColor('#F1F6F8')
        .opacity((1 - this.intensity) * 0.76).animation({ duration: this.reduced ? 0 : 450 })
    }.width('100%').height('100%').clip(true)
    .hitTestBehavior(HitTestMode.None).accessibilityLevel('no-hide-descendants')
  }
}

@ComponentV2
export struct AtmosphereLayer {
  @Require @Param vm: AtmosphereViewModel;
  @Param live: string = 'overcast';
  @Param always: boolean = false;
  @Param active: boolean = true;

  build() {
    if (this.always || this.vm.current) {
      LakeScene({ scene: sceneForEffect(this.vm.current?.type ?? '', this.live),
        intensity: this.vm.current?.intensity ?? 0.9, animate: this.active, reduced: this.vm.reduced })
    }
  }
}
