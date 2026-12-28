# Personal fork of abba23/spotify-adblock (GPL-3.0). Modified 2026-12-28.
NAME = spotify-adblock
PREFIX = /usr/local
USER_PREFIX ?= $(HOME)/.local
PROFILE ?= release
BINARY_SOURCE = target/$(PROFILE)/libspotifyadblock.so
BINARY_TARGET = $(DESTDIR)$(PREFIX)/lib/$(NAME).so
CONFIG_SOURCE = config.toml
CONFIG_TARGET = $(DESTDIR)/etc/$(NAME)/config.toml

# Root-free install under $HOME. The user-level desktop entry shadows the
# distro's spotify.desktop, so the ordinary Spotify icon launches the shim
# without editing anything in /usr.
USER_BINARY = $(USER_PREFIX)/lib/$(NAME).so
USER_CONFIG = $(HOME)/.config/$(NAME)/config.toml
USER_LAUNCHER = $(USER_PREFIX)/bin/$(NAME)
USER_APPLICATIONS = $(HOME)/.local/share/applications
USER_DESKTOP = $(USER_APPLICATIONS)/spotify.desktop

.PHONY: all
all: $(BINARY_SOURCE)

$(BINARY_SOURCE): src Cargo.toml
	cargo build --profile $(PROFILE)

.PHONY: clean
clean:
	rm -rf target

.PHONY: install
install: $(BINARY_SOURCE) $(CONFIG_SOURCE)
	install -D --mode=644 --strip $(BINARY_SOURCE) $(BINARY_TARGET)
	install -D --mode=644 $(CONFIG_SOURCE) $(CONFIG_TARGET)

.PHONY: uninstall
uninstall:
	rm -f $(BINARY_TARGET)
	rm -f $(CONFIG_TARGET)

.PHONY: install-user
install-user: $(BINARY_SOURCE) $(CONFIG_SOURCE)
	install -D --mode=644 --strip $(BINARY_SOURCE) $(USER_BINARY)
	install -D --mode=644 $(CONFIG_SOURCE) $(USER_CONFIG)
	mkdir -p $(USER_PREFIX)/bin
	printf '%s\n' '#!/usr/bin/env bash' 'exec env LD_PRELOAD="$${LD_PRELOAD:+$${LD_PRELOAD}:}$(USER_BINARY)" /usr/bin/spotify "$$@"' > $(USER_LAUNCHER)
	chmod 755 $(USER_LAUNCHER)
	mkdir -p $(USER_APPLICATIONS)
	printf '%s\n' '[Desktop Entry]' 'Type=Application' 'Name=Spotify' 'GenericName=Music Player' 'Icon=spotify-client' 'TryExec=spotify' 'Exec=env LD_PRELOAD=$(USER_BINARY) /usr/bin/spotify %U' 'Terminal=false' 'MimeType=x-scheme-handler/spotify;' 'Categories=Audio;Music;Player;AudioVideo;' 'StartupWMClass=spotify' > $(USER_DESKTOP)
	-update-desktop-database $(USER_APPLICATIONS)
	-kbuildsycoca6 --noincremental

.PHONY: uninstall-user
uninstall-user:
	rm -f $(USER_BINARY) $(USER_CONFIG) $(USER_LAUNCHER) $(USER_DESKTOP)
	-update-desktop-database $(USER_APPLICATIONS)
	-kbuildsycoca6 --noincremental
