# Native GTK code stays in this provider; build support comes from libs-gui.
GNUSTEP_THEME_NAME = GTK4Wayland
GNUSTEP_THEME_OBJC_FILES = GTK4WaylandTheme.m GTK4WaylandMenu.m GTK4WaylandFilePanel.m GTK4WaylandWindow.m GTK4WaylandView.m GTK4WaylandTable.m GTK4WaylandControls.m GTK4WaylandClip.m GTK4WaylandCustomView.m GTK4WaylandStepper.m GTK4WaylandImages.m
GNUSTEP_THEME_C_FILES = GTK4Renderer.c
GNUSTEP_THEME_ENTRY_SOURCE = GTK4WaylandEntry.m
GNUSTEP_THEME_DEPENDENCIES = Classic
# The libs-back servers a cross toolchain or ProjectCenter's image builds for
# this theme besides X11 (make-toolchain.sh, gnustep-image.sh): it draws on
# Wayland (+defaultBackendName).
GNUSTEP_THEME_BACKENDS = wayland
GNUSTEP_THEME_EXTRA_LIBS = $(shell pkg-config --libs gtk4-wayland)
GS_THEME_BUILD_PC_DIR = $(abspath obj/pkgconfig)
ADDITIONAL_OBJCFLAGS = $(shell pkg-config --cflags gtk4)
ADDITIONAL_CFLAGS = $(shell pkg-config --cflags gtk4)
include $(GNUSTEP_MAKEFILES)/ThemeSupport/provider.make

# Install native SDK support beside the provider, independent of any application.
GTK4_SDK_DIR := $(GNUSTEP_LIBRARIES)/$(GNUSTEP_TARGET_LDIR)/GNUstep/ThemeSDK/GTK4Wayland
GTK4_SDK_FINAL := $(abspath $(if $(DESTDIR),$(patsubst $(DESTDIR)/%,%,$(GTK4_SDK_DIR)),$(GTK4_SDK_DIR)))
after-install::
	$(MKDIRS) $(GTK4_SDK_DIR)/Compatibility/WebKit
	$(INSTALL_DATA) GTK4WaylandView.h $(GTK4_SDK_DIR)/GTK4WaylandView.h
	$(INSTALL_DATA) Compatibility/*.h Compatibility/*.m Compatibility/*.py $(GTK4_SDK_DIR)/Compatibility/
	$(INSTALL_DATA) Compatibility/WebKit/*.h $(GTK4_SDK_DIR)/Compatibility/WebKit/
	@printf '%s\n' 'xcode_sdk=$(GTK4_SDK_FINAL)/Compatibility/xcode-sdk.py' >> $(GS_THEME_INSTALL_LIB_DIR)/pkgconfig/$(GS_THEME_PC)
