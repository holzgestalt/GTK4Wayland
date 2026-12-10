#import <GNUstepGUI/GSWindowDecorationView.h>
#include <gtk/gtk.h>

BOOL GTK4WaylandWindowsAvailable(void);
int GTK4WaylandDisplayScale(void);
GtkWindow *GTK4WaylandHostForWindow(NSWindow *window);
GtkWidget *GTK4WaylandWidgetForView(NSView *view);
void GTK4WaylandRoundWindowCorners(GtkWidget *widget, gpointer unused);
double GTK4WaylandWindowCornerRadius(GtkWidget *widget);

@class GTK4WaylandControls;

@interface GTK4WaylandWindowDecorationView : GSWindowDecorationView
{
@public
  GtkWidget *_host;
  GtkWidget *_header;
  GtkWidget *_nativeContent;
  GtkWidget *_nativeBackground;
  GtkWidget *_nativeContentOverlay;
  id _mainMenuBar;
  GtkWidget *_appKitContent;
  GtkWidget *_appKitClip;
  NSHashTable *_nativeTables;
  GTK4WaylandControls *_nativeControls;
  NSArray *_nativeRegions;
  GtkWidget *_nativeToolbar;
  GtkWidget *_nativeToolbarItems;
  GtkWidget *_nativeToolbarSearch;
  GtkWidget *_nativeToolbarSearchRows;
  CGFloat _toolbarSearchHeight;
  GtkWidget *_nativeToolbarSelections;
  GtkWidget *_toolbarOverflow;
  NSArray *_toolbarSignature;
  NSMutableArray *_toolbarSelectionBridges;
  CGFloat _toolbarExtraHeight;
  CGFloat _menuBodyOffset;
  BOOL _hasMenuBodyOffset;
  BOOL _updatingToolbar;
  gint64 _toolbarValidationTime;
  NSTimer *_hostTimer;
  int _windowNumber;
  BOOL _placing;
  BOOL _wantedVisible;
  NSSize _lastHostSize;
  NSSize _requestedHostSize;
  gint64 _sizeRequestTime;
  gint64 _nextSizeRequest;
  NSSize _nativeMinSize;
}
- (void)synchronizeNativeWindow:(id)sender;
/** Shows menu as a native GTK menu bar over the strip AppKit reserves for
 * its in-window menu, or removes it when menu is nil. */
- (void)setNativeMainMenu:(NSMenu *)menu;
@end
