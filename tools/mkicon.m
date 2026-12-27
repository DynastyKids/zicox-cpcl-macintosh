/*
 * mkicon - draw the Thermal Paper pane icon (an SF Symbol on a rounded square, like the icons of
 * System Settings) into an .iconset folder; iconutil then makes the .icns. Run by the Makefile:
 *   mkicon OUT.iconset && iconutil -c icns OUT.iconset
 */
#import <Cocoa/Cocoa.h>

static void draw(NSString *dir, int pt, int scale)
{
  int px = pt * scale;
  NSBitmapImageRep *rep = [[NSBitmapImageRep alloc]
      initWithBitmapDataPlanes:NULL pixelsWide:px pixelsHigh:px bitsPerSample:8 samplesPerPixel:4
                      hasAlpha:YES isPlanar:NO colorSpaceName:NSCalibratedRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
  [NSGraphicsContext saveGraphicsState];
  NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithBitmapImageRep:rep];

  /* Rounded square with a small margin, as in the macOS icon grid. */
  CGFloat m = px * 0.09, side = px - 2 * m;
  NSBezierPath *bg = [NSBezierPath bezierPathWithRoundedRect:NSMakeRect(m, m, side, side)
                                                     xRadius:side * 0.225 yRadius:side * 0.225];
  NSGradient *g = [[NSGradient alloc] initWithStartingColor:[NSColor colorWithSRGBRed:1.0 green:0.62 blue:0.04 alpha:1]
                                                endingColor:[NSColor colorWithSRGBRed:0.96 green:0.42 blue:0.0 alpha:1]];
  [g drawInBezierPath:bg angle:-90];

  NSImageSymbolConfiguration *cfg = [[NSImageSymbolConfiguration configurationWithPointSize:side * 0.5
                                                                                     weight:NSFontWeightMedium]
      configurationByApplyingConfiguration:[NSImageSymbolConfiguration configurationWithPaletteColors:@[ NSColor.whiteColor ]]];
  NSImage *sym = [[NSImage imageWithSystemSymbolName:@"printer.fill" accessibilityDescription:nil]
      imageWithSymbolConfiguration:cfg];
  if (sym) {
    NSSize s = sym.size;
    [sym drawInRect:NSMakeRect((px - s.width) / 2, (px - s.height) / 2, s.width, s.height)];
  }

  [NSGraphicsContext restoreGraphicsState];
  NSString *name = scale == 1 ? [NSString stringWithFormat:@"icon_%dx%d.png", pt, pt]
                              : [NSString stringWithFormat:@"icon_%dx%d@2x.png", pt, pt];
  [[rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}]
      writeToFile:[dir stringByAppendingPathComponent:name] atomically:YES];
}

int main(int argc, char *argv[])
{
  @autoreleasepool {
    if (argc != 2) { fputs("usage: mkicon OUT.iconset\n", stderr); return 2; }
    NSString *dir = @(argv[1]);
    [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:NULL];
    for (int pt = 16; pt <= 512; pt *= 2) { draw(dir, pt, 1); draw(dir, pt, 2); }
  }
  return 0;
}
