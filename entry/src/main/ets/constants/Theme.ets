export class Theme {
  // 只对非透明像素着色，保留线性 SVG 图标的空心区域。
  static tint(hex: string): ColorFilter {
    const value = Number.parseInt(hex.slice(1), 16);
    return new ColorFilter([
      0, 0, 0, ((value >> 16) & 255) / 255, 0,
      0, 0, 0, ((value >> 8) & 255) / 255, 0,
      0, 0, 0, (value & 255) / 255, 0,
      0, 0, 0, 1, 0
    ]);
  }

  static readonly paper: string = '#F6F8F7';
  static readonly white: string = '#FFFFFF';
  static readonly ink: string = '#203A49';
  static readonly soft: string = '#516D7B';
  static readonly faint: string = '#647B86';
  static readonly accent: string = '#395F6B';
  static readonly mint: string = '#DFEDF1';
  static readonly line: string = '#DFE8EA';
  static readonly sand: string = '#F8EAC4';
  static readonly red: string = '#B34F4A';
  static readonly edge: number = 20;
  static readonly corner: number = 22;
}
