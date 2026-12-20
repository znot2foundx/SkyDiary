import { BLOSSOM, FOREST, CELEBRATION, FIREFLIES, BUBBLES, NOTES, STARS, HEARTS } from '../model/Atmosphere';

// One tiny canvas follows its bubble as the conversation scrolls. Movement
// stays inside the top/right padding and never takes part in text layout.
@ComponentV2
export struct BubbleLight {
  @Require @Param kind: string;
  @Require @Param tempo: number;
  @Require @Param intensity: number;
  @Local drifting: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  @Monitor('kind')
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
    if (this.kind === NOTES) {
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
    if (this.kind !== CELEBRATION) c.fill();
    c.stroke();
    c.beginPath();
    c.fillStyle = '#FFF6C7';
    c.arc(9, -7, 1.8, 0, 2 * Math.PI);
    c.fill();
    c.restore();
  }

  build() {
    Stack() {
      Canvas(this.ctx).width(28).height(28).onReady(() => this.paint()).onSizeChange(() => this.paint())
        .translate({ x: this.drifting ? 2 : 0, y: this.drifting ? -4 : 0 })
        .rotate({ angle: this.drifting ? 10 : -8 })
        .opacity(this.drifting ? 0.97 : 0.74)
        .animation({ duration: Math.round(2300 / this.tempo), curve: Curve.EaseInOut,
          playMode: PlayMode.Alternate, iterations: -1 })
        .onAppear(() => this.drifting = true)
    }.width(28).height(28).opacity(this.intensity).hitTestBehavior(HitTestMode.None)
    .accessibilityLevel('no-hide-descendants')
    .transition(TransitionEffect.OPACITY.animation({ duration: 480, curve: Curve.EaseInOut }))
  }
}
