#import <AppKit/AppKit.h>
@interface GTK4WaylandOpenPanel : NSOpenPanel
{
  NSArray *_nativePaths;
  BOOL _hasNativeResult;
}
@end
@interface GTK4WaylandSavePanel : NSSavePanel
{
  BOOL _hasNativeResult;
}
@end
