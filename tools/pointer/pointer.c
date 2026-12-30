// A pointer for tests: it moves and clicks in a compositor that has no mouse, and stays there until it is done.
//   pointer WIDTH HEIGHT  move X Y | down | up | middown | midup | wait MS  ...
#include "wlr-virtual-pointer-unstable-v1.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <wayland-client.h>

static struct zwlr_virtual_pointer_manager_v1 *manager;
static void global(void *d, struct wl_registry *r, uint32_t name, const char *i, uint32_t v) {
    (void)d; (void)v;
    if (!strcmp(i, zwlr_virtual_pointer_manager_v1_interface.name)) manager = wl_registry_bind(r, name, &zwlr_virtual_pointer_manager_v1_interface, 1);
}
static void gone(void *d, struct wl_registry *r, uint32_t name) { (void)d; (void)r; (void)name; }
static const struct wl_registry_listener listener = {global, gone};
static void rest(long ms) { nanosleep(&(struct timespec){ms / 1000, ms % 1000 * 1000000L}, 0); }

int main(int argc, char **argv) {
    struct wl_display *display = wl_display_connect(0);
    if (!display || argc < 3) { fprintf(stderr, "pointer: no compositor, or no size\n"); return 1; }
    uint32_t w = (uint32_t)atoi(argv[1]), h = (uint32_t)atoi(argv[2]), t = 0;
    wl_registry_add_listener(wl_display_get_registry(display), &listener, 0);
    wl_display_roundtrip(display);
    if (!manager) { fprintf(stderr, "pointer: the compositor has no virtual pointers\n"); return 1; }
    struct zwlr_virtual_pointer_v1 *p = zwlr_virtual_pointer_manager_v1_create_virtual_pointer(manager, 0);
    wl_display_roundtrip(display);
    rest(300); // the window takes the pointer that is new
    for (int i = 3; i < argc; i++) {
        const char *a = argv[i];
        if (!strcmp(a, "wait") && i + 1 < argc) { rest(atol(argv[++i])); continue; }
        if (!strcmp(a, "move") && i + 2 < argc) {
            zwlr_virtual_pointer_v1_motion_absolute(p, t, (uint32_t)atoi(argv[i + 1]), (uint32_t)atoi(argv[i + 2]), w, h); i += 2;
        } else if (!strcmp(a, "middown") || !strcmp(a, "midup")) zwlr_virtual_pointer_v1_button(p, t, 0x112, a[3] == 'd');
        else if (!strcmp(a, "down") || !strcmp(a, "up")) zwlr_virtual_pointer_v1_button(p, t, 0x110, a[0] == 'd');
        else { fprintf(stderr, "pointer: what is %s?\n", a); return 1; }
        zwlr_virtual_pointer_v1_frame(p);
        wl_display_roundtrip(display);
        rest(50); t += 50;
    }
    zwlr_virtual_pointer_v1_destroy(p);
    wl_display_roundtrip(display);
    wl_display_disconnect(display);
    return 0;
}
