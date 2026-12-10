#import <AppKit/AppKit.h>
#import <GNUstepGUI/GSDisplayServer.h>
#import <GNUstepGUI/GSTheme.h>
#import "GTK4WaylandMenu.h"
#import "GTK4WaylandWindow.h"
#include <gdk/wayland/gdkwayland.h>

@interface SmokeTarget : NSObject <NSToolbarDelegate>
@property(nonatomic, assign) BOOL selected;
- (void)select:(id)sender;
@end

@implementation SmokeTarget
- (void)select:(id)sender { self.selected = YES; }
- (NSArray *)toolbarDefaultItemIdentifiers:(NSToolbar *)toolbar
{
  return @[@"Open Project", @"Build Target",
           @"Build Diagnostics", @"Inspect Resources"];
}
- (NSArray *)toolbarAllowedItemIdentifiers:(NSToolbar *)toolbar
{
  return [self toolbarDefaultItemIdentifiers:toolbar];
}
- (NSToolbarItem *)toolbar:(NSToolbar *)toolbar itemForItemIdentifier:(NSString *)identifier
 willBeInsertedIntoToolbar:(BOOL)willInsert
{
  NSToolbarItem *item = [[[NSToolbarItem alloc] initWithItemIdentifier:identifier] autorelease];
  [item setLabel:identifier];
  [item setTarget:self];
  [item setAction:@selector(select:)];
  return item;
}
@end

static void pumpEvents(void)
{
  while (g_main_context_iteration(NULL, FALSE)) {}
  [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode
                          beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.01]];
}

static void checkMenuLayout(NSWindow *window, GTK4WaylandWindowDecorationView *decoration)
{
  NSMenuView *menuView = nil;
  for (NSView *child in decoration.subviews)
    if ([child isKindOfClass:[NSMenuView class]]) {
      menuView = (NSMenuView *)child;
      break;
    }
  NSCAssert(menuView != nil && NSHeight(menuView.frame) > 0, @"AppKit attached the menubar");
  graphene_rect_t body;
  NSCAssert(gtk_widget_compute_bounds(decoration->_nativeContent, decoration->_host, &body),
            @"GTK allocated a content area");
  CGFloat scale = [window userSpaceScaleFactor] / gtk_widget_get_scale_factor(decoration->_host);
  CGFloat menuTop = (NSMaxY(decoration.bounds) - NSMaxY(menuView.frame)) * scale;
  NSCAssert(fabs(menuTop - body.origin.y) < 1,
            @"Menu starts at GTK content edge (AppKit %.1f, GTK %.1f)", menuTop, body.origin.y);
  NSCAssert(fabs(NSMaxY([(NSView *)[window contentView] frame]) - NSMinY(menuView.frame)) < 1,
            @"AppKit content starts below the menu without a gap or overlap");
}

static void checkNativeMenuBar(NSWindow *window, GTK4WaylandWindowDecorationView *decoration,
                               SmokeTarget *target)
{
  NSMenuView *menuView = nil;
  for (NSView *child in decoration.subviews)
    if ([child isKindOfClass:[NSMenuView class]]) menuView = (NSMenuView *)child;
  NSCAssert([menuView isHidden], @"AppKit keeps its menu strip but does not draw it");
  NSCAssert(decoration->_mainMenuBar, @"the window has a native menu bar");
  GtkWidget *bar = GTK4WaylandMainMenuBarWidget(decoration->_mainMenuBar);
  NSCAssert(GTK_IS_POPOVER_MENU_BAR(bar) && gtk_widget_get_mapped(bar), @"GTK shows the menu bar");
  graphene_rect_t body, strip;
  NSCAssert(gtk_widget_compute_bounds(decoration->_nativeContent, decoration->_host, &body)
            && gtk_widget_compute_bounds(bar, decoration->_host, &strip), @"GTK allocated the menu bar");
  CGFloat scale = [window userSpaceScaleFactor] / gtk_widget_get_scale_factor(decoration->_host);
  NSCAssert(fabs(strip.origin.y - body.origin.y) < 1 && fabs(strip.size.height - NSHeight(menuView.frame) * scale) < 1
            && fabs(strip.size.width - body.size.width) < 1,
            @"the GTK menu bar covers AppKit's menu strip (GTK %.1f+%.1f, AppKit %.1f+%.1f)",
            strip.origin.y, strip.size.height, body.origin.y, NSHeight(menuView.frame) * scale);
  target.selected = NO;
  NSCAssert(gtk_widget_activate_action(bar, "native.item0", NULL), @"GTK dispatched the menu bar action");
  for (int i = 0; i < 100 && !target.selected; i++) pumpEvents();
  NSCAssert(target.selected, @"menu bar selection reached the AppKit target");

  GMenuModel *model = gtk_popover_menu_bar_get_menu_model(GTK_POPOVER_MENU_BAR(bar));
  NSMenu *menubar = [window menu];
  NSMenu *edit = [[NSMenu alloc] initWithTitle:@"Edit"];
  [edit addItemWithTitle:@"Undo" action:NULL keyEquivalent:@"z"];
  [[menubar addItemWithTitle:@"Edit" action:NULL keyEquivalent:@""] setSubmenu:edit];
  [edit release];
  [[GSTheme theme] updateAllWindowsWithMenu:menubar];
  for (int i = 0; i < 20; i++) pumpEvents();
  GMenuModel *changed = gtk_popover_menu_bar_get_menu_model(GTK_POPOVER_MENU_BAR(bar));
  NSCAssert(changed != model && g_menu_model_get_n_items(changed) == 2, @"the menu bar follows menu changes");
  [menubar removeItemAtIndex:1];

  // Plain top-level items, like AppKit's Hide and Quit, join the first menu.
  [[menubar addItemWithTitle:@"Quit" action:@selector(select:) keyEquivalent:@"q"] setTarget:target];
  [[GSTheme theme] updateAllWindowsWithMenu:menubar];
  for (int i = 0; i < 20; i++) pumpEvents();
  model = gtk_popover_menu_bar_get_menu_model(GTK_POPOVER_MENU_BAR(bar));
  GMenuModel *first = g_menu_model_get_item_link(model, 0, G_MENU_LINK_SUBMENU);
  NSCAssert(g_menu_model_get_n_items(model) == 1 && first && g_menu_model_get_n_items(first) == 2,
            @"Quit is a section at the end of the first menu");
  g_object_unref(first);
  target.selected = NO;
  NSCAssert(gtk_widget_activate_action(bar, "native.item1", NULL), @"GTK dispatched Quit");
  for (int i = 0; i < 100 && !target.selected; i++) pumpEvents();
  NSCAssert(target.selected, @"Quit reached the AppKit target");
  [menubar removeItemAtIndex:1];
  [[GSTheme theme] updateAllWindowsWithMenu:menubar];
  for (int i = 0; i < 20; i++) pumpEvents();
}

static void checkToolbarOverflow(NSWindow *window, GTK4WaylandWindowDecorationView *decoration,
                                 SmokeTarget *target)
{
  NSToolbar *toolbar = [[NSToolbar alloc] initWithIdentifier:@"SmokeToolbar"];
  [toolbar setDelegate:target];
  [window setToolbar:toolbar];
  [toolbar release];

  const int widths[] = {950, 310, 950};
  for (NSUInteger index = 0; index < sizeof(widths) / sizeof(widths[0]); index++) {
    BOOL overflow = index == 1;
    [window setContentSize:NSMakeSize(widths[index], 280)];
    for (int i = 0; i < 140; i++) {
      pumpEvents();
      if (decoration->_toolbarOverflow && gtk_widget_get_width(decoration->_host) == widths[index]
          && gtk_widget_get_visible(decoration->_toolbarOverflow) == overflow) break;
    }
    NSCAssert(decoration->_toolbarOverflow && gtk_widget_get_width(decoration->_host) == widths[index],
              @"GTK toolbar was allocated at the requested width");
    GtkWidget *viewport = gtk_widget_get_ancestor(decoration->_nativeToolbarItems, GTK_TYPE_SCROLLED_WINDOW);
    int natural;
    gtk_widget_measure(decoration->_nativeToolbarItems, GTK_ORIENTATION_HORIZONTAL, -1, NULL, &natural, NULL, NULL);
    NSCAssert(gtk_widget_get_visible(decoration->_toolbarOverflow) == overflow,
              @"At width %d, overflow was %d (requested %d, allocated %d, desired %d)",
              widths[index], gtk_widget_get_visible(decoration->_toolbarOverflow), overflow,
              gtk_widget_get_width(viewport), natural);
    if (!overflow)
      NSCAssert(natural > 0 && gtk_widget_get_width(viewport) >= natural, @"All toolbar buttons fit inline");
  }
  [window setToolbar:nil];
}

int main(void)
{
  @autoreleasepool {
    NSCAssert(getenv("DISPLAY") == NULL, @"run with X11 disabled");
    GSTheme *theme = [GSTheme theme];
    NSCAssert([[theme name] isEqualToString:@"GTK4Wayland"], @"Wayland provider was linked");
    [theme activate];
    [NSApplication sharedApplication];
    NSCAssert([GSCurrentServer() isKindOfClass:NSClassFromString(@"WaylandServer")],
              @"GNUstep connected to Wayland");
    NSCAssert(GDK_IS_WAYLAND_DISPLAY(gdk_display_get_default()), @"GTK connected to Wayland");

    NSWindow *window = [[NSWindow alloc] initWithContentRect:NSMakeRect(10, 10, 360, 200)
      styleMask:NSTitledWindowMask | NSClosableWindowMask | NSResizableWindowMask
      backing:NSBackingStoreBuffered defer:NO];
    [window setReleasedWhenClosed:NO];
    [window setTitle:@"GTK4Wayland smoke test"];
    NSButton *button = [[NSButton alloc] initWithFrame:NSMakeRect(20, 20, 120, 32)];
    [button setTitle:@"Native control"];
    [[window contentView] addSubview:button];
    SmokeTarget *target = [SmokeTarget new];
    NSMenu *menubar = [[NSMenu alloc] initWithTitle:@"Menubar"];
    NSMenu *fileMenu = [[NSMenu alloc] initWithTitle:@"File"];
    [[fileMenu addItemWithTitle:@"Select" action:@selector(select:) keyEquivalent:@""] setTarget:target];
    [[menubar addItemWithTitle:@"File" action:NULL keyEquivalent:@""] setSubmenu:fileMenu];
    [fileMenu release];
    [window setMenu:menubar];
    [menubar release];
    GTK4WaylandWindowDecorationView *decoration = (id)[[window contentView] superview];
    NSCAssert([decoration isKindOfClass:[GTK4WaylandWindowDecorationView class]],
              @"the window uses the GTK decoration");
    // The first GTK allocation can differ from the AppKit titlebar estimate.
    gtk_widget_set_size_request(decoration->_header, -1, 84);
    [window orderFront:nil];

    GtkWindow *host = GTK4WaylandHostForWindow(window);
    NSCAssert(host != NULL, @"AppKit window has a GTK host");
    for (int i = 0; i < 100 && (!gtk_widget_get_mapped(GTK_WIDGET(host))
         || gtk_widget_get_width(GTK_WIDGET(host)) < 1); i++) pumpEvents();
    NSCAssert(gtk_widget_get_mapped(GTK_WIDGET(host)), @"GTK host is mapped");
    GdkSurface *surface = gtk_native_get_surface(GTK_NATIVE(host));
    NSCAssert(gdk_wayland_surface_get_wl_surface(surface) != NULL, @"host owns a Wayland surface");
    NSCAssert(GTK4WaylandWidgetForView(button) != NULL, @"native GTK control is hosted");
    checkMenuLayout(window, decoration);

    // Restoring a document can replace the AppKit content geometry while the
    // visible Wayland window and its header keep their existing allocation.
    NSView *content = [window contentView];
    NSRect windowFrame = window.frame;
    NSRect contentFrame = content.frame;
    [content setFrameSize:NSMakeSize(NSWidth(contentFrame), NSHeight(contentFrame) + [theme menuHeightForWindow:window])];
    [decoration synchronizeNativeWindow:nil];
    NSCAssert(NSEqualRects(window.frame, windowFrame), @"the menu relayout did not resize the window");
    checkMenuLayout(window, decoration);

    const int widths[] = {430, 310};
    for (NSUInteger resize = 0; resize < sizeof(widths) / sizeof(widths[0]); resize++) {
      int width = widths[resize];
      [window setContentSize:NSMakeSize(width, 240)];
      for (int i = 0; i < 100 && gtk_widget_get_width(GTK_WIDGET(host)) != width; i++) pumpEvents();
      NSCAssert(gtk_widget_get_width(GTK_WIDGET(host)) == width,
                @"GTK width %d follows AppKit request %d (frame %@)",
                gtk_widget_get_width(GTK_WIDGET(host)), width, NSStringFromRect([window frame]));
    }

    gtk_widget_set_size_request(decoration->_header, -1, -1);
    for (int i = 0; i < 100 && gtk_widget_get_height(decoration->_header) >= 84; i++) pumpEvents();
    pumpEvents();
    checkMenuLayout(window, decoration);
    checkNativeMenuBar(window, decoration, target);
    target.selected = NO;

    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Smoke menu"];
    id<NSMenuItem> item = [menu addItemWithTitle:@"Select" action:@selector(select:) keyEquivalent:@""];
    [item setTarget:target];
    GtkWidget *anchor = gtk_window_get_child(host);
    NSRect anchorRect = [window convertRectToScreen:NSMakeRect(32, 72, 20, 15)];
    NSCAssert(GTK4ShowNativeMenu(menu, anchorRect, window), @"native popover opened");
    GtkWidget *popover = gtk_widget_get_last_child(anchor);
    NSCAssert(GTK_IS_POPOVER_MENU(popover), @"popup is attached to the GTK host");
    NSCAssert(gtk_widget_activate_action(popover, "native.item0", NULL), @"GTK dispatched the menu action");
    for (int i = 0; i < 100 && !target.selected; i++) pumpEvents();
    NSCAssert(target.selected, @"menu selection reached the AppKit target");

    checkToolbarOverflow(window, decoration, target);

    [window orderOut:nil];
    NSCAssert(!gtk_widget_get_mapped(GTK_WIDGET(host)), @"the GTK host follows orderOut");
    [window close];
    [menu release];
    [target release];
    [button release];
    [window release];
    NSLog(@"GTK4Wayland smoke test passed");
  }
  return 0;
}
