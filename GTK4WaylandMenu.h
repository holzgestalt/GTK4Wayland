#import <AppKit/AppKit.h>
#include <gtk/gtk.h>

BOOL GTK4TrackNativeMenu(NSMenuView *view, NSEvent *event);
BOOL GTK4ShowNativeMenu(NSMenu *menu, NSRect screenRect, NSWindow *owner);
BOOL GTK4WaylandShowMenuAtWidget(NSMenu *menu, GtkWidget *anchor, const GdkRectangle *rect);

// A native GtkPopoverMenuBar showing an NSMenu. SetMenu only rebuilds the
// GTK model when the menu's items change.
id GTK4WaylandMainMenuBarNew(void);
GtkWidget *GTK4WaylandMainMenuBarWidget(id bar);
void GTK4WaylandMainMenuBarSetMenu(id bar, NSMenu *menu);
