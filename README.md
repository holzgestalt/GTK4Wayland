# GTK4Wayland

GTK4Wayland is the native Wayland variant of the GNUstep GTK4Native theme. It
uses the same GTK widget adapters and AppKit drawing, with a GTK toplevel on
Wayland and a GNUstep backing window for AppKit state. Popup menus attach to a
widget in that toplevel. The provider links against `gtk4-wayland`.

## Build and run

Use the same GNUstep Make, Base, GUI, and Objective-C runtime as the original
theme. In that GNUstep build environment, build a separately named
Wayland/Cairo backend from `libs-back`. A separate build checkout keeps the
configured X11 backend build intact.

```sh
./configure --enable-server=wayland --enable-graphics=cairo --with-name=wayland
make -C Source
make -C Source install
```

From this theme directory, build and install the provider into the same
GNUstep installation.

```sh
make
make install
pkg-config --libs gnustep-theme-GTK4Wayland
```

Rebuild the app with `GNUSTEP_APPLICATION_THEME=GTK4Wayland` if its build uses
GNUstep's application theme support. For a manual build, use the
`gnustep-theme-GTK4Wayland` pkg-config link flags in place of the original theme
flags. The provider is linked into the executable. Launch it from a Wayland
session with the matching GNUstep backend.

```sh
env -u DISPLAY GDK_BACKEND=wayland /path/to/MyApp -GSBackend wayland
```

## Wayland behavior

- The compositor places visible toplevels and controls stacking and focus.
  AppKit keeps a virtual frame origin for its own coordinate conversions.
  Window levels, exact screen placement and relative ordering follow the
  compositor's capabilities. The GTK host honors the AppKit minimum size.
- Hosted menus use parent-relative anchors. Menu actions return to AppKit
  after the GTK popover dismisses. Menus in windows without a GTK host use
  AppKit's existing path.
- This copy still uses one GDK monitor scale for AppKit layout. Independent
  per-monitor and fractional AppKit layout scaling need further work.
- Desktop portals, input methods, and backend-specific fallback windows
  depend on the local GNUstep and desktop configuration.

## Smoke test

With the named Wayland backend installed and the GNUstep environment loaded,
run this from a Wayland session.

```sh
bash tests/smoke.sh
```

The test unsets `DISPLAY` and checks that GNUstep and GTK both use Wayland,
that a titled window and a native control are hosted correctly, that AppKit
can resize and hide the host, and that a GTK popup action reaches AppKit.
