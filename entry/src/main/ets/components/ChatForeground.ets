import { BLOSSOM, FOREST, CELEBRATION, FIREFLIES, BUBBLES, NOTES, STARS, HEARTS, PLANES, SNOWFALL,
  foregroundMotifs } from '../model/Atmosphere';
import { AtmosphereViewModel } from '../viewmodel/AtmosphereViewModel';

// Paint a small sprite once. Sway, travel and fading run independently in
// the compositor. Both endpoints are transparent when the path repeats.
@ComponentV2
struct PassingLight {
  @Require @Param kind: string;
  @Require @Param tempo: number;
  @Require @Param distance: number;
  @Require @Param second: boolean;
  @Local drifting: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  @Computed
  get falling(): boolean {
    return [BLOSSOM, FOREST, CELEBRATION, SNOWFALL].includes(this.kind);
  }

  @Computed
  get period(): number {
    const span = (this.second ? 4900 : 3900) + this.distance * 4;
    return Math.round(span / Math.max(0.6, Math.min(1.6, this.tempo)));
  }

  @Computed
  get delay(): number {
    return this.second ? 1300 : 260;
  }

  private paint(): void {
    const c = this.ctx;
    c.clearRect(0, 0, 28, 28);
    c.save();
    c.translate(15, 14);
    c.strokeStyle = '#FFF9E9';
    c.lineWidth = 1.25;
    c.lineJoin = 'round';
    c.lineCap = 'round';
    c.beginPath();
    if (this.kind === PLANES) {
      c.fillStyle = '#85C8E0';
      c.strokeStyle = '#3C829B';
      c.moveTo(-13, -5);
      c.lineTo(11, -8);
      c.lineTo(-2, 10);
      c.lineTo(-4, 2);
      c.closePath();
      c.fill();
      c.stroke();
      c.beginPath();
      c.fillStyle = '#FFF8DB';
      c.moveTo(-13, -5);
      c.lineTo(11, -8);
      c.lineTo(-4, 2);
      c.closePath();
    } else if (this.kind === SNOWFALL) {
      c.strokeStyle = '#68B5DA';
      c.lineWidth = 1.7;
      for (let i = 0; i < 6; i++) {
        c.rotate(Math.PI / 3);
        c.moveTo(0, 0);
        c.lineTo(0, -8);
        c.moveTo(-2.5, -6);
        c.lineTo(0, -4);
        c.lineTo(2.5, -6);
      }
    } else if (this.kind === NOTES) {
      c.moveTo(-3, 4);
      c.lineTo(-3, -7);
      c.quadraticCurveTo(3, -8, 5, -3);
      c.strokeStyle = '#FFF3D8';
      c.lineWidth = 5;
      c.stroke();
      c.strokeStyle = '#AD5984';
      c.lineWidth = 2.6;
      c.stroke();
      c.beginPath();
      c.ellipse(-5, 5, 4.3, 3.2, -0.4, 0, 2 * Math.PI);
      c.fillStyle = '#AD5984';
      c.strokeStyle = '#FFF3D8';
      c.lineWidth = 1;
    } else if (this.kind === HEARTS) {
      c.fillStyle = '#FD8390';
      c.moveTo(0, 7);
      c.bezierCurveTo(-15, -3, -5, -12, 0, -5);
      c.bezierCurveTo(6, -12, 14, -3, 0, 7);
    } else if (this.kind === STARS) {
      c.fillStyle = '#FFBB3D';
      for (let n = 0; n < 10; n++) {
        const radius: number = n % 2 ? 4.6 : 9;
        const a = n * Math.PI / 5;
        if (n === 0) c.moveTo(0, -radius);
        else c.lineTo(radius * Math.sin(a), -radius * Math.cos(a));
      }
      c.closePath();
    } else if (this.kind === CELEBRATION) {
      c.moveTo(0, -9);
      c.bezierCurveTo(14, -4, -13, 2, 0, 9);
      c.lineWidth = 4;
      c.stroke();
      c.strokeStyle = '#EF6859';
      c.lineWidth = 2.6;
    } else if (this.kind === FOREST || this.kind === BLOSSOM) {
      c.fillStyle = this.kind === FOREST ? '#85B873' : '#FC9FB6';
      c.moveTo(-5, 7);
      c.quadraticCurveTo(-9, -6, 5, -8);
      if (this.kind === BLOSSOM) {
        c.lineTo(4, -5);
        c.lineTo(7, -6);
      }
      c.quadraticCurveTo(8, 6, -5, 7);
    } else if (this.kind === BUBBLES || this.kind === FIREFLIES) {
      const glow = c.createRadialGradient(-2, -2, 1, 0, 0, 10);
      glow.addColorStop(0, '#FFFFFF');
      glow.addColorStop(0.6, this.kind === BUBBLES ? '#8094E7F3' : '#FFFFDB51');
      glow.addColorStop(1, this.kind === BUBBLES ? '#C843B8D3' : '#00FFD453');
      c.fillStyle = glow;
      c.arc(0, 0, this.kind === BUBBLES ? 7 : 10, 0, Math.PI * 2);
      if (this.kind === FIREFLIES) c.strokeStyle = '#00FFFFFF';
    }
    if (this.kind !== CELEBRATION && this.kind !== SNOWFALL) c.fill();
    c.stroke();
    c.beginPath();
    c.fillStyle = '#FFF6C7';
    c.arc(9, -7, 1.8, 0, 2 * Math.PI);
    c.fill();
    c.restore();
  }

  build() {
    Stack() {
      Stack() {
        Canvas(this.ctx).width(28).height(28).onReady(() => this.paint())
          .rotate({ angle: this.drifting ? (this.falling ? 56 : 16) : (this.falling ? -38 : -14) })
          .translate({ x: this.drifting !== this.second ? 21 : -21 })
          .animation({ duration: Math.round(this.period * (this.second ? 0.36 : 0.44)),
            curve: Curve.EaseInOut, playMode: PlayMode.Alternate, iterations: -1 })
      }.width(28).height(28)
      .opacity(this.drifting ? (this.second ? 0.53 : 0.65) : 0)
      .animation({ duration: this.period / 2, delay: this.delay, curve: Curve.EaseOut,
        playMode: PlayMode.Alternate, iterations: -1 })
    }.width(28).height(28)
    .translate({ x: this.drifting ? (this.second ? 26 : -24) : 0,
      y: (this.falling === this.drifting ? this.distance : 0) - 14 })
    .animation({ duration: this.period, delay: this.delay, curve: Curve.Linear, iterations: -1 })
    .onAppear(() => this.drifting = true)
  }
}

// One transparent layer above the Scroll, clipped to the message viewport.
// The header, excerpt editor and composer are outside this layer.
@ComponentV2
export struct ChatForeground {
  @Require @Param vm: AtmosphereViewModel;
  @Require @Param contentHeight: number;
  @Require @Param active: boolean;
  @Local viewport: number = 0;

  @Computed
  get distance(): number {
    return Math.round(Math.min(this.viewport, Math.max(215, this.contentHeight)));
  }

  @Computed
  get motifs(): string[] {
    if (!this.active || !this.vm.automatic || this.vm.reduced || this.distance < 100) return [];
    return foregroundMotifs(this.vm.current);
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      ForEach(this.motifs, (kind: string, lane: number) => {
        PassingLight({ kind: kind, second: lane === 1, distance: this.distance, tempo: this.vm.tempo })
          .position({ x: lane === 1 ? '19%' : '70%', y: 0 })
      }, (kind: string, lane: number) => [kind, lane, this.distance, this.vm.tempo].join('-'))
    }.width('100%').height('100%').clip(true)
    .opacity(this.vm.current?.intensity ?? 0)
    .hitTestBehavior(HitTestMode.None).accessibilityLevel('no-hide-descendants')
    .onSizeChange((_, size: SizeOptions) => this.viewport = Number(size.height))
  }
}
