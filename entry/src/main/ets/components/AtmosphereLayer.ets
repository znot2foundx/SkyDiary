import { LIGHT_RAIN, STARRY_SKY, SUNSHINE } from '../model/Atmosphere';
import { AtmosphereViewModel } from '../viewmodel/AtmosphereViewModel';

function artwork(type: string): Resource {
  if (type === STARRY_SKY) return $r('app.media.sky_night');
  if (type === LIGHT_RAIN) return $r('app.media.sky_rain');
  return $r('app.media.sky_sun');
}

// Draw once per canvas size. ArkUI animates the resulting layer, not the
// business page. No per-frame JS timers or writes to observed chat state.
@ComponentV2
struct LightAndRain {
  @Require @Param type: string;
  @Local moving: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  private paint(): void {
    const c = this.ctx;
    const w = c.width;
    const h = c.height;
    if (w <= 0 || h <= 0) return;
    c.clearRect(0, 0, w, h);
    if (this.type === SUNSHINE) {
      const glow = c.createRadialGradient(w * 0.76, h * 0.46, 0, w * 0.76, h * 0.46, w * 0.76);
      glow.addColorStop(0, '#FFFFF7D5');
      glow.addColorStop(0.28, '#A0FFDF89');
      glow.addColorStop(1, '#00FFCE77');
      c.fillStyle = glow;
      c.fillRect(0, 0, w, h);
    } else if (this.type === LIGHT_RAIN) {
      c.strokeStyle = '#B7ECF8FF';
      c.lineWidth = 1.2;
      c.lineCap = 'round';
      // Repeat at the exact distance travelled by the layer. Randomize
      // within one band so adjacent drops don't fall in straight rows.
      const band = h / 4;
      c.beginPath();
      for (let i = 0; i < 32; i++) {
        const x = w * Math.random();
        const offset = Math.random();
        const length = 5 + Math.random() * 10;
        for (let row = -1; row < 4; row++) {
          const y = band * (row + offset);
          c.moveTo(x, y);
          c.lineTo(x - length * 0.38, y + length);
        }
      }
      c.stroke();
    } else {
      for (let i = 0; i < 78; i++) {
        const x = w * ((i * 67 + 5) % 103) / 103;
        const y = h * (0.14 + 0.44 * ((i * 31 + i * i) % 157) / 157);
        const r = i % 6 === 0 ? 3.8 : 1.15;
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
  }

  build() {
    Canvas(this.ctx)
      .width('100%').height(this.type === LIGHT_RAIN ? '133.3333%' : '100%')
      .onReady(() => this.paint())
      .onSizeChange(() => this.paint())
      .translate({ y: this.type === LIGHT_RAIN && !this.moving ? '-25%' : 0 })
      .opacity(this.type === LIGHT_RAIN ? 0.76 : (this.moving ? 1 : 0.18))
      .animation({ duration: this.type === LIGHT_RAIN ? 2350 : 2300,
        playMode: this.type === LIGHT_RAIN ? PlayMode.Normal : PlayMode.Alternate,
        curve: this.type === LIGHT_RAIN ? Curve.Linear : Curve.EaseInOut, iterations: -1 })
      .onAppear(() => this.moving = true)
  }
}

@ComponentV2
export struct AtmosphereLayer {
  @Require @Param vm: AtmosphereViewModel;

  @Builder
  landscape(type: string, tint: string) {
    Stack({ alignContent: Alignment.Top }) {
      Image(artwork(type)).width('100%').height('100%').objectFit(ImageFit.Fill).translate({ y: '20%' })
      Row().width('100%').height('100%').linearGradient({ angle: 180, colors: [
        [tint, 0], [tint, 0.28], ['#00223E4F', type === STARRY_SKY ? 0.49 : 0.82]
      ] })
      LightAndRain({ type: type })
      Row().width('100%').height('100%').backgroundColor('#F3F7FA')
        .opacity((1 - (this.vm.current?.intensity ?? 1)) * 0.45)
    }.width('100%').height('100%').clip(true)
    .backgroundColor(type === STARRY_SKY ? '#374F6B' : (type === LIGHT_RAIN ? '#91ACBD' : '#9EBED5'))
    .transition(TransitionEffect.OPACITY.animation({ duration: 380, curve: Curve.EaseInOut }))
  }

  build() {
    Stack() {
      if (this.vm.current && this.vm.reduced) {
        Row().width('100%').height('100%')
          .backgroundColor(this.vm.current.type === STARRY_SKY ? '#DCDFF4' :
            (this.vm.current.type === LIGHT_RAIN ? '#D0E5F2' : '#FFE9B9'))
          .opacity(0.5 + this.vm.current.intensity * 0.5)
      } else if (this.vm.current?.type === SUNSHINE) {
        this.landscape(SUNSHINE, '#62FFC16C')
      } else if (this.vm.current?.type === LIGHT_RAIN) {
        this.landscape(LIGHT_RAIN, '#53447395')
      } else if (this.vm.current?.type === STARRY_SKY) {
        this.landscape(STARRY_SKY, '#98252357')
      }
    }.width('100%').height('100%').hitTestBehavior(HitTestMode.None).accessibilityLevel('no-hide-descendants')
  }
}
