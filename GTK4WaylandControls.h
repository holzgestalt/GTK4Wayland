#import "GTK4WaylandView.h"
@class GTK4WaylandWindowDecorationView;

/* Standalone control peers. Source views keep application state and actions;
   GTK owns rendering, input, focus and accessibility in exposed host regions. */
@interface GTK4WaylandControls : NSObject
{
  GTK4WaylandWindowDecorationView *_host; // owned by the host
  NSMutableDictionary *_peers;
  NSMutableDictionary *_scrollPeers;
  NSArray *_rects;
}
- (id)initWithHost:(GTK4WaylandWindowDecorationView *)host;
- (NSArray *)update;
- (BOOL)containsPoint:(NSPoint)point;
- (BOOL)hasNativeWidgetForView:(NSView *)view;
- (GtkWidget *)widgetForView:(NSView *)view;
@end
