#import <AppKit/AppKit.h>
#include <gtk/gtk.h>
/* Custom AppKit drawing lives inside a GTK scene node. No child X window. */
BOOL GTK4WaylandCanWrapView(NSView *view);
GtkWidget *GTK4WaylandCustomViewNew(NSView *view, CGFloat scale);
BOOL GTK4WaylandIsCustomView(GtkWidget *widget);
void GTK4WaylandCustomViewInvalidate(GtkWidget *widget, NSRect rect);
void GTK4WaylandCustomViewSetScale(GtkWidget *widget,CGFloat scale);
/* Window fallback content is composed and hit-tested by GTK, never by an
 * overlapping backend X window. The host owns the source decoration view. */
GtkWidget *GTK4WaylandWindowContentNew(NSView *view, CGFloat scale);
void GTK4WaylandWindowContentDetach(GtkWidget *widget);
