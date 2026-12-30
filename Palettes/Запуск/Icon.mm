#include <initializer_list>
#import <AppKit/AppKit.h>

// Original set square glyph, drawn in a 1024 point design space.
static void drawIcon(void) {
    NSBezierPath *tile=[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(96,96,832,832) xRadius:188 yRadius:188];
    [NSGraphicsContext saveGraphicsState];
    NSShadow *shadow=[NSShadow new];shadow.shadowColor=[NSColor colorWithWhite:0 alpha:.29];
    shadow.shadowBlurRadius=24;shadow.shadowOffset=NSMakeSize(0,-12);[shadow set];
    [NSColor.blackColor setFill];[tile fill];[NSGraphicsContext restoreGraphicsState];
    NSGradient *g=[[NSGradient alloc] initWithStartingColor:[NSColor colorWithSRGBRed:1 green:.28 blue:.23 alpha:1]
      endingColor:[NSColor colorWithSRGBRed:.55 green:.008 blue:.18 alpha:1]];
    [g drawInBezierPath:tile angle:-70];
    [NSGraphicsContext saveGraphicsState];[tile addClip];
    [[NSColor colorWithWhite:1 alpha:.085] setStroke];
    for(int k=0;k<16;k++){
      CGFloat v=32+64*k;
      [NSBezierPath strokeLineFromPoint:NSMakePoint(0,v) toPoint:NSMakePoint(1024,v)];
      [NSBezierPath strokeLineFromPoint:NSMakePoint(v,0) toPoint:NSMakePoint(v,1024)];
    }
    [NSGraphicsContext restoreGraphicsState];
    NSBezierPath *triangle=[NSBezierPath bezierPath];
    [triangle moveToPoint:NSMakePoint(512,778)];
    [triangle lineToPoint:NSMakePoint(245,339)];
    [triangle lineToPoint:NSMakePoint(779,339)];
    [triangle closePath];triangle.lineJoinStyle=NSLineJoinStyleRound;triangle.lineWidth=83;
    [NSColor.whiteColor setStroke];[triangle stroke];
    [[NSColor colorWithSRGBRed:.8 green:.12 blue:.2 alpha:1] setStroke];
    for(int i=1;i<=11;i++){
      double x=272+40*i;
      [NSBezierPath setDefaultLineWidth:9];
      [NSBezierPath strokeLineFromPoint:NSMakePoint(x,296) toPoint:NSMakePoint(x,(i%3)==0?343:324)];
    }
    NSDictionary *attrs=@{NSFontAttributeName:[NSFont systemFontOfSize:146 weight:NSFontWeightHeavy],NSForegroundColorAttributeName:NSColor.whiteColor,NSKernAttributeName:@6};
    NSSize size=[@"RU" sizeWithAttributes:attrs];
    [@"RU" drawAtPoint:NSMakePoint(515-size.width/2,207-size.height/2) withAttributes:attrs];
}
int main(int argc, char **argv){
    @autoreleasepool {
        if(argc!=2)return 1;
        NSString *dir=[NSString stringWithUTF8String:argv[1]];
        for(int size: {16,32,128,256,512}) for(int scale: {1,2}) {
            int n=size*scale;
            NSBitmapImageRep *im=[[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:n pixelsHigh:n bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSCalibratedRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
            [NSGraphicsContext saveGraphicsState];NSGraphicsContext.currentContext=[NSGraphicsContext graphicsContextWithBitmapImageRep:im];
            NSAffineTransform *m=[NSAffineTransform transform];[m scaleBy:n/1024.];[m concat];drawIcon();
            [NSGraphicsContext restoreGraphicsState];
            NSString *file=[NSString stringWithFormat:@"icon_%dx%d%@.png",size,size,scale==1?@"":@"@2x"];
            if(![[im representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:[dir stringByAppendingPathComponent:file] atomically:YES])return 2;
        }
    }
    return 0;
}
