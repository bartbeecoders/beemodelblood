// The Wayland windows and their input. One thread.
#include "bee.h"
#include "window/cursor-shape-v1.h"
#include "window/fractional-scale-v1.h"
#include "window/text-input-unstable-v3.h"
#include "window/viewporter.h"
#include "window/xdg-shell.h"
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/eventfd.h>
#include <sys/timerfd.h>
#include <time.h>
#include <unistd.h>
#include <xkbcommon/xkbcommon-compose.h>
#include <xkbcommon/xkbcommon.h>

struct wl_display *bee_display;
BeeWin bee_win[BEE_WINDOWS];
int bee_cw = 1, bee_ch = 1, bee_dw = 1, bee_dh = 1;
uint32_t bee_serial;
struct wl_data_device_manager *bee_data;
struct zwp_text_input_manager_v3 *bee_text_inputs;
bool bee_headless;

static struct wl_compositor *compositor;
static struct wl_seat *seat;
static struct wl_pointer *pointer;
static struct wl_keyboard *keyboard;
static struct xdg_wm_base *wm;
// What only this file knows of each window.
static struct { struct xdg_surface *x; struct xdg_toplevel *top; struct wp_viewport *viewport; struct wp_fractional_scale_v1 *fraction; struct wl_callback *frame; int next_w, next_h; } own[BEE_WINDOWS];
static int over = -1; // the one under the pointer
static char app_name[128];
static struct wp_cursor_shape_manager_v1 *shapes;
static struct wp_cursor_shape_device_v1 *shape;
static struct xkb_context *xkb;
static struct xkb_keymap *keymap;
static struct xkb_state *keys;
static uint32_t enter_serial;
static int cursor_now = -1;
static int repeat_fd = -1, repeat_rate = 25, repeat_delay = 400;
static uint32_t repeat_key;
static struct xkb_compose_state *compose; // 0 if the locale has none
static struct wp_viewporter *viewporter;
static struct wp_fractional_scale_manager_v1 *scales;

// Where each window is in the canvas: 0 in its corner, then those that are deep, and each where the canvas grows the least.
static void pack(void) {
    int order[BEE_WINDOWS], n = 0;
    for (int pass = 0; pass < 3; pass++) for (int i = 0; i < BEE_WINDOWS; i++) if (bee_win[i].used && (i == 0 ? 0 : bee_win[i].deep ? 1 : 2) == pass) order[n++] = i;
    bee_cw = bee_ch = bee_dw = bee_dh = 1;
    for (int k = 0; k < n; k++) {
        BeeWin *w = &bee_win[order[k]];
        int64_t best = INT64_MAX; w->x = w->y = 0;
        // Beside or below one that has its place.
        for (int c = 0; k && c < k * 4; c++) {
            const BeeWin *o = &bee_win[order[c / 4]];
            const int x = c % 4 == 0 ? o->x + o->pw : c % 4 == 1 ? o->x : c % 4 == 2 ? bee_cw : 0, y = c % 4 == 0 ? o->y : c % 4 == 1 ? o->y + o->ph : c % 4 == 2 ? 0 : bee_ch;
            bool free = true;
            for (int j = 0; j < k && free; j++) { const BeeWin *q = &bee_win[order[j]]; free = x >= q->x + q->pw || q->x >= x + w->pw || y >= q->y + q->ph || q->y >= y + w->ph; }
            const int64_t cw = x + w->pw > bee_cw ? x + w->pw : bee_cw, ch = y + w->ph > bee_ch ? y + w->ph : bee_ch;
            // What a GPU can't hold comes last.
            const int64_t cost = cw * ch + (cw > 16384 || ch > 16384 ? INT64_MAX / 2 : 0);
            if (free && cost < best) { best = cost; w->x = x; w->y = y; }
        }
        if (w->x + w->pw > bee_cw) bee_cw = w->x + w->pw;
        if (w->y + w->ph > bee_ch) bee_ch = w->y + w->ph;
        if (order[k] == 0 || w->deep) { bee_dw = bee_cw; bee_dh = bee_ch; }
    }
}
static void sized(int i) {
    BeeWin *w = &bee_win[i];
    w->pw = (int)(((int64_t)w->w * w->scale + 60) / 120); w->ph = (int)(((int64_t)w->h * w->scale + 60) / 120);
    if (w->pw < 1) w->pw = 1;
    if (w->ph < 1) w->ph = 1;
    if (w->pw > 16384) w->pw = 16384; // what a GPU can hold; the compositor stretches it
    if (w->ph > 16384) w->ph = 16384;
    pack();
}

// ---- events: a ring that drops the newest when it is full, but never a release or a close
static _Atomic int wake_fd = -1; // other threads write to it
// From any thread: `bee_wait` returns, now or the next time it is called.
// BEE_TIMES=1 writes to stderr when each step of a film began, in milliseconds: what the next one waits for shows there.
void bee_moment(int32_t what) {
    static _Atomic int on = -1; if (on < 0) on = getenv("BEE_TIMES") != 0;
    if (!on) return;
    struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); fprintf(stderr, "@%d %.3f\n", what, (double)t.tv_sec * 1e3 + (double)t.tv_nsec * 1e-6);
}
void bee_wake(void) { int fd = wake_fd; uint64_t one = 1; if (fd >= 0) while (write(fd, &one, 8) < 0 && errno == EINTR) {} }
static _Atomic int was_told;
static void told(int sig) { (void)sig; int e = errno; was_told = 1; bee_wake(); errno = e; }
int32_t bee_told(void) { return was_told; }
void bee_heed(void) {
    struct sigaction a = {.sa_handler = told, .sa_flags = SA_RESETHAND | SA_RESTART};
    const int ends[3] = {SIGTERM, SIGINT, SIGHUP};
    // One that is ignored stays so, as under nohup.
    for (int i = 0; i < 3; i++) { struct sigaction was; if (!sigaction(ends[i], 0, &was) && was.sa_handler != SIG_IGN) sigaction(ends[i], &a, 0); }
}
static int32_t ring[1024][4];
static unsigned ring_head, ring_n;
bool bee_push(int kind, int a, int b, int c) {
    if (kind == EV_MOVE && ring_n) {
        int32_t *last = ring[(ring_head + ring_n - 1) % 1024];
        if (last[0] == EV_MOVE) { last[1] = a; last[2] = b; return true; }
    }
    if (ring_n >= 1024 || (ring_n >= 960 && (kind == EV_MOVE || kind == EV_SCROLL || kind == EV_TEXT))) return false;
    int32_t *e = ring[(ring_head + ring_n++) % 1024];
    e[0] = kind; e[1] = a; e[2] = b; e[3] = c;
    return true;
}
int32_t bee_next_event(int32_t *out, size_t n) {
    if (!ring_n || n < 4) return 0;
    memcpy(out, ring[ring_head], 16);
    ring_head = (ring_head + 1) % 1024; ring_n--;
    return 1;
}

void bee_room_close(int32_t i);

// ---- keyboard
static int mods(void) {
    if (!keys) return 0;
    const char *names[] = {XKB_MOD_NAME_SHIFT, XKB_MOD_NAME_CTRL, XKB_MOD_NAME_ALT, XKB_MOD_NAME_LOGO};
    int m = 0;
    for (int i = 0; i < 4; i++) if (xkb_state_mod_name_is_active(keys, names[i], XKB_STATE_MODS_EFFECTIVE) > 0) m |= 1 << i;
    return m;
}
static void repeat_set(int first_ms, int every_ms) {
    struct itimerspec t = {.it_value = {first_ms / 1000, (first_ms % 1000) * 1000000L}, .it_interval = {every_ms / 1000, (every_ms % 1000) * 1000000L}};
    if (repeat_fd >= 0) timerfd_settime(repeat_fd, 0, &t, 0);
}
// The digit of a key in the top row that gives it only with Shift, as on a French or Belgian keyboard, where 1 is under &.
// For commands it is a digit without Shift too, as in Blender; text stays what is on the key. 0 for any other key.
static xkb_keysym_t row_digit(struct xkb_keymap *map, struct xkb_state *state, uint32_t code, xkb_keysym_t sym) {
    if (code < 10 || code > 19 || (sym >= '0' && sym <= '9')) return 0;
    xkb_layout_index_t layout = xkb_state_key_get_layout(state, code);
    if (layout == XKB_LAYOUT_INVALID) return 0;
    const xkb_keysym_t *plain, *shifted;
    if (xkb_keymap_key_get_syms_by_level(map, code, layout, 0, &plain) != 1 || *plain != sym) return 0;
    if (xkb_keymap_key_get_syms_by_level(map, code, layout, 1, &shifted) != 1 || *shifted < '0' || *shifted > '9') return 0;
    return *shifted;
}
static void press(uint32_t code, int state) {
    if (!keys) return;
    xkb_keysym_t sym = xkb_state_key_get_one_sym(keys, code);
    xkb_keysym_t digit = row_digit(keymap, keys, code, sym);
    bee_push(EV_KEY, (int)(digit ? digit : sym), state, mods());
    if (state == 2 && compose && xkb_compose_state_get_status(compose) == XKB_COMPOSE_COMPOSING) return;
    if (state == 1 && compose && bee_is_typing() && !(mods() & 2) && xkb_compose_state_feed(compose, sym) == XKB_COMPOSE_FEED_ACCEPTED) {
        enum xkb_compose_status st = xkb_compose_state_get_status(compose);
        if (st == XKB_COMPOSE_COMPOSING) return;
        if (st != XKB_COMPOSE_NOTHING) {
            char text[64];
            if (st == XKB_COMPOSE_COMPOSED && xkb_compose_state_get_utf8(compose, text, sizeof text) > 0) bee_push_text(text);
            xkb_compose_state_reset(compose);
            return;
        }
    }
    if (sym >= 0xfe50 && sym <= 0xfe93) return; // an accent that waits for its letter
    uint32_t ch = xkb_state_key_get_utf32(keys, code);
    if (state && ch >= 32 && ch != 127 && !(mods() & 2)) bee_push(EV_TEXT, (int)ch, 0, 0);
}
void bee_uncompose(void) { if (compose) xkb_compose_state_reset(compose); }
// What was held when the keyboard went isn't any more.
static void kb_gone(void) {
    repeat_key = 0; repeat_set(0, 0); bee_uncompose();
    if (keys) xkb_state_update_mask(keys, 0, 0, 0, 0, 0, 0);
    bee_push(EV_LEAVE, 1, 0, 0);
}
static void kb_keymap(void *d, struct wl_keyboard *k, uint32_t format, int32_t fd, uint32_t size) {
    if (format == WL_KEYBOARD_KEYMAP_FORMAT_XKB_V1 && size) {
        char *text = mmap(0, size, PROT_READ, MAP_PRIVATE, fd, 0);
        if (text != MAP_FAILED) {
            struct xkb_keymap *m = xkb_keymap_new_from_buffer(xkb, text, strnlen(text, size), XKB_KEYMAP_FORMAT_TEXT_V1, 0);
            munmap(text, size);
            struct xkb_state *s = m ? xkb_state_new(m) : 0;
            if (s) { xkb_state_unref(keys); xkb_keymap_unref(keymap); keys = s; keymap = m; }
            else xkb_keymap_unref(m);
        }
    }
    close(fd);
}
static void kb_enter(void *d, struct wl_keyboard *k, uint32_t s, struct wl_surface *f, struct wl_array *a) { bee_serial = s; }
static void kb_leave(void *d, struct wl_keyboard *k, uint32_t s, struct wl_surface *f) { kb_gone(); }
static void kb_key(void *d, struct wl_keyboard *k, uint32_t s, uint32_t t, uint32_t key, uint32_t state) {
    uint32_t code = key + 8;
    bee_serial = s;
    press(code, state != 0);
    if (state && keymap && xkb_keymap_key_repeats(keymap, code) && repeat_rate > 0) { repeat_key = code; repeat_set(repeat_delay, 1000 / repeat_rate); }
    else if (!state && code == repeat_key) { repeat_key = 0; repeat_set(0, 0); }
}
static void kb_mods(void *d, struct wl_keyboard *k, uint32_t s, uint32_t dep, uint32_t lat, uint32_t lock, uint32_t group) {
    if (keys) xkb_state_update_mask(keys, dep, lat, lock, 0, 0, group);
}
static void kb_repeat(void *d, struct wl_keyboard *k, int32_t rate, int32_t delay) {
    repeat_rate = rate > 1000 ? 1000 : rate; repeat_delay = delay > 0 ? delay : 1;
}
static const struct wl_keyboard_listener kb = {kb_keymap, kb_enter, kb_leave, kb_key, kb_mods, kb_repeat};

// ---- pointer: positions in 1/256 pixels, as Wayland gives them
static void pt_enter(void *d, struct wl_pointer *p, uint32_t s, struct wl_surface *f, wl_fixed_t x, wl_fixed_t y) {
    enter_serial = s; cursor_now = -1;
    for (int i = 0; i < BEE_WINDOWS; i++) if (f && bee_win[i].used && bee_win[i].surface == f) { if (i != over) bee_push(EV_OVER, i, 0, 0); over = i; }
    bee_push(EV_MOVE, x, y, 0);
    if (shape) { wp_cursor_shape_device_v1_set_shape(shape, s, WP_CURSOR_SHAPE_DEVICE_V1_SHAPE_DEFAULT); cursor_now = 0; }
}
static void pt_leave(void *d, struct wl_pointer *p, uint32_t s, struct wl_surface *f) { bee_push(EV_LEAVE, 0, 0, 0); }
static void pt_motion(void *d, struct wl_pointer *p, uint32_t t, wl_fixed_t x, wl_fixed_t y) { bee_push(EV_MOVE, x, y, 0); }
static void pt_button(void *d, struct wl_pointer *p, uint32_t s, uint32_t t, uint32_t b, uint32_t state) {
    bee_serial = s;
    bee_push(EV_BUTTON, b == 0x110 ? 0 : b == 0x111 ? 1 : b == 0x112 ? 2 : 3, state != 0, mods());
}
static void pt_axis(void *d, struct wl_pointer *p, uint32_t t, uint32_t axis, wl_fixed_t v) { bee_push(EV_SCROLL, axis == 0 ? v : 0, axis == 0 ? 0 : v, mods()); }
static void pt_frame(void *d, struct wl_pointer *p) {}
static void pt_source(void *d, struct wl_pointer *p, uint32_t s) {}
static void pt_stop(void *d, struct wl_pointer *p, uint32_t t, uint32_t a) {}
static void pt_discrete(void *d, struct wl_pointer *p, uint32_t a, int32_t n) {}
static const struct wl_pointer_listener pt = {.enter = pt_enter, .leave = pt_leave, .motion = pt_motion, .button = pt_button, .axis = pt_axis, .frame = pt_frame, .axis_source = pt_source, .axis_stop = pt_stop, .axis_discrete = pt_discrete};

void bee_cursor(int32_t kind) { // 0 arrow, 1 hand, 2 text, 3 resize sideways, 4 grabbing, 5 resize up and down, 6 cross
    static const uint32_t of[] = {WP_CURSOR_SHAPE_DEVICE_V1_SHAPE_DEFAULT, WP_CURSOR_SHAPE_DEVICE_V1_SHAPE_POINTER, WP_CURSOR_SHAPE_DEVICE_V1_SHAPE_TEXT, WP_CURSOR_SHAPE_DEVICE_V1_SHAPE_EW_RESIZE, WP_CURSOR_SHAPE_DEVICE_V1_SHAPE_GRABBING, WP_CURSOR_SHAPE_DEVICE_V1_SHAPE_NS_RESIZE, WP_CURSOR_SHAPE_DEVICE_V1_SHAPE_CROSSHAIR};
    if (kind < 0 || kind > 6 || kind == cursor_now || !shape) return;
    wp_cursor_shape_device_v1_set_shape(shape, enter_serial, of[kind]); cursor_now = kind;
}

// ---- globals
static void shape_make(void) { if (shapes && pointer && !shape) shape = wp_cursor_shape_manager_v1_get_pointer(shapes, pointer); }
static void seat_caps(void *d, struct wl_seat *s, uint32_t caps) {
    if ((caps & WL_SEAT_CAPABILITY_POINTER) && !pointer) {
        pointer = wl_seat_get_pointer(s); wl_pointer_add_listener(pointer, &pt, 0);
        shape_make();
    }
    if (!(caps & WL_SEAT_CAPABILITY_POINTER) && pointer) {
        if (shape) { wp_cursor_shape_device_v1_destroy(shape); shape = 0; }
        if (wl_pointer_get_version(pointer) >= WL_POINTER_RELEASE_SINCE_VERSION) wl_pointer_release(pointer); else wl_pointer_destroy(pointer);
        pointer = 0; bee_push(EV_LEAVE, 0, 0, 0);
    }
    if (!(caps & WL_SEAT_CAPABILITY_KEYBOARD) && keyboard) {
        if (wl_keyboard_get_version(keyboard) >= WL_KEYBOARD_RELEASE_SINCE_VERSION) wl_keyboard_release(keyboard); else wl_keyboard_destroy(keyboard);
        keyboard = 0; kb_gone();
    }
    if ((caps & WL_SEAT_CAPABILITY_KEYBOARD) && !keyboard) { keyboard = wl_seat_get_keyboard(s); wl_keyboard_add_listener(keyboard, &kb, 0); }
}
static void seat_name(void *d, struct wl_seat *s, const char *n) {}
static const struct wl_seat_listener seat_l = {seat_caps, seat_name};
static void wm_ping(void *d, struct xdg_wm_base *w, uint32_t s) { xdg_wm_base_pong(w, s); }
static const struct xdg_wm_base_listener wm_l = {wm_ping};
static void global(void *d, struct wl_registry *r, uint32_t name, const char *i, uint32_t v) {
#define MIN(a, b) ((a) < (b) ? (a) : (b))
    if (!strcmp(i, wl_compositor_interface.name)) compositor = wl_registry_bind(r, name, &wl_compositor_interface, MIN(v, 4));
    else if (!strcmp(i, wl_seat_interface.name) && !seat) { seat = wl_registry_bind(r, name, &wl_seat_interface, MIN(v, 5)); wl_seat_add_listener(seat, &seat_l, 0); }
    else if (!strcmp(i, xdg_wm_base_interface.name)) { wm = wl_registry_bind(r, name, &xdg_wm_base_interface, 1); xdg_wm_base_add_listener(wm, &wm_l, 0); }
    else if (!strcmp(i, wl_data_device_manager_interface.name)) bee_data = wl_registry_bind(r, name, &wl_data_device_manager_interface, MIN(v, 3));
    else if (!strcmp(i, zwp_text_input_manager_v3_interface.name)) bee_text_inputs = wl_registry_bind(r, name, &zwp_text_input_manager_v3_interface, 1);
    else if (!strcmp(i, wp_viewporter_interface.name)) viewporter = wl_registry_bind(r, name, &wp_viewporter_interface, 1);
    else if (!strcmp(i, wp_fractional_scale_manager_v1_interface.name)) scales = wl_registry_bind(r, name, &wp_fractional_scale_manager_v1_interface, 1);
    else if (!strcmp(i, wp_cursor_shape_manager_v1_interface.name)) { shapes = wl_registry_bind(r, name, &wp_cursor_shape_manager_v1_interface, 1); shape_make(); }
}
static void global_gone(void *d, struct wl_registry *r, uint32_t name) {}
static const struct wl_registry_listener reg_l = {global, global_gone};

static int which(void *d) { return (int)(intptr_t)d; }
static void xs_configure(void *d, struct xdg_surface *s, uint32_t serial) {
    const int i = which(d); BeeWin *w = &bee_win[i];
    xdg_surface_ack_configure(s, serial);
    if (own[i].next_w > 0 && own[i].next_h > 0) {
        w->w = own[i].next_w > 16384 ? 16384 : own[i].next_w; w->h = own[i].next_h > 16384 ? 16384 : own[i].next_h;
    }
    sized(i); w->configured = true;
    if (i) bee_push(EV_WAKE, 0, 0, 0); else bee_push(EV_RESIZE, w->w, w->h, 0);
}
static void set_scale(int i, int v) {
    BeeWin *w = &bee_win[i];
    if (v < 60 || v > 960 || v == w->scale) return;
    w->scale = v; sized(i);
    if (i) bee_push(EV_WAKE, 0, 0, 0); else bee_push(EV_RESIZE, w->w, w->h, 0);
}
static void fs_scale(void *d, struct wp_fractional_scale_v1 *f, uint32_t v) { set_scale(which(d), v > 960 ? 960 : (int)v); }
static const struct wp_fractional_scale_v1_listener fs_l = {fs_scale};
static bool there(int32_t i) { return i >= 0 && i < BEE_WINDOWS && bee_win[i].used; }
int32_t bee_scale(int32_t i) { return there(i) ? bee_win[i].scale : 120; }
void bee_set_scale(int32_t i, int32_t v) { if (bee_headless && there(i)) set_scale(i, v); } // else the compositor says it
static const struct xdg_surface_listener xs_l = {xs_configure};
static void tl_configure(void *d, struct xdg_toplevel *t, int32_t w, int32_t h, struct wl_array *st) { own[which(d)].next_w = w; own[which(d)].next_h = h; }
static void tl_close(void *d, struct xdg_toplevel *t) { bee_push(EV_CLOSE, which(d), 0, 0); }
static const struct xdg_toplevel_listener tl_l = {.configure = tl_configure, .close = tl_close};

static int64_t ms_now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (int64_t)t.tv_sec * 1000 + t.tv_nsec / 1000000; }
static int64_t asked; // when window 0 was given its last frame
static void frame_done(void *d, struct wl_callback *c, uint32_t t) {
    const int i = which(d);
    wl_callback_destroy(c); own[i].frame = 0; bee_win[i].ready = true;
    if (bee_win[i].behind) bee_push(EV_WAKE, 0, 0, 0); // it missed one while it wasn't
}
static const struct wl_callback_listener frame_l = {frame_done};
void bee_frame_requested(int i) { // just before a present, which commits it
    if (bee_headless) return;
    if (own[i].viewport) wp_viewport_set_destination(own[i].viewport, bee_win[i].w, bee_win[i].h); // whatever the pixels are
    if (own[i].frame) wl_callback_destroy(own[i].frame);
    own[i].frame = wl_surface_frame(bee_win[i].surface);
    wl_callback_add_listener(own[i].frame, &frame_l, (void *)(intptr_t)i);
    bee_win[i].ready = bee_win[i].behind = false;
    if (!i) asked = ms_now();
}
void bee_frame_dropped(int i) {
    if (own[i].frame) { wl_callback_destroy(own[i].frame); own[i].frame = 0; }
    bee_win[i].ready = true;
}
// Window 0 sets the pace, and the others get what there is when they want it: or else all would be drawn as often as all their monitors
// together ask for. Only when it can't be seen do they set it.
enum { ASLEEP = 50 }; // ms without a wish for a frame
static bool room_ready(void) { for (int i = 1; i < BEE_WINDOWS; i++) if (bee_win[i].used && bee_win[i].configured && bee_win[i].ready) return true; return false; }
int32_t bee_frame_ready(void) { return bee_headless || bee_win[0].ready || (room_ready() && ms_now() - asked >= ASLEEP); }

// Its surface, and what the compositor knows of it.
static bool window_new(int i, const char *title) {
    void *d = (void *)(intptr_t)i; BeeWin *w = &bee_win[i];
    w->surface = wl_compositor_create_surface(compositor);
    if (!w->surface) return false;
    if (viewporter && scales) {
        own[i].viewport = wp_viewporter_get_viewport(viewporter, w->surface);
        own[i].fraction = wp_fractional_scale_manager_v1_get_fractional_scale(scales, w->surface);
        wp_fractional_scale_v1_add_listener(own[i].fraction, &fs_l, d);
    }
    own[i].next_w = own[i].next_h = 0;
    own[i].x = xdg_wm_base_get_xdg_surface(wm, w->surface);
    xdg_surface_add_listener(own[i].x, &xs_l, d);
    own[i].top = xdg_surface_get_toplevel(own[i].x);
    xdg_toplevel_add_listener(own[i].top, &tl_l, d);
    xdg_toplevel_set_title(own[i].top, title); xdg_toplevel_set_app_id(own[i].top, app_name);
    wl_surface_commit(w->surface);
    return true;
}
// Another window, `i` from 1 on, so large unless the compositor wants it otherwise. It shows something once that has answered. 1 fine; 0 it can't be.
int32_t bee_room_open(int32_t i, const uint8_t *title, size_t n, int32_t w, int32_t h) {
    if (i < 1 || i >= BEE_WINDOWS || bee_win[i].used || !bee_win[0].used) return 0;
    // As sharp as window 0, until the compositor says what its monitor needs.
    bee_win[i] = (BeeWin){.used = true, .w = w < 1 ? 1 : w > 8192 ? 8192 : w, .h = h < 1 ? 1 : h > 8192 ? 8192 : h, .scale = bee_win[0].scale, .ready = true, .configured = bee_headless};
    char name[512];
    if (n > 511) { n = 511; while (n && (title[n] & 0xc0) == 0x80) n--; }
    memcpy(name, title, n); name[n] = 0;
    sized(i);
    if (bee_headless) return 1;
    if (window_new(i, name) && gpu_window(i)) return 1;
    bee_room_close(i);
    return 0;
}
void bee_room_close(int32_t i) {
    if (i < 1 || i >= BEE_WINDOWS || !bee_win[i].used) return;
    gpu_window_gone(i);
    if (own[i].frame) wl_callback_destroy(own[i].frame);
    if (own[i].fraction) wp_fractional_scale_v1_destroy(own[i].fraction);
    if (own[i].viewport) wp_viewport_destroy(own[i].viewport);
    if (own[i].top) xdg_toplevel_destroy(own[i].top);
    if (own[i].x) xdg_surface_destroy(own[i].x);
    if (bee_win[i].surface) wl_surface_destroy(bee_win[i].surface);
    memset(&own[i], 0, sizeof own[i]); bee_win[i] = (BeeWin){};
    pack();
    // Not every compositor says that the pointer left what is gone.
    if (over == i) { over = -1; bee_push(EV_LEAVE, 0, 0, 0); }
}
// Whether what is under the UI is seen in it too.
void bee_room_deep(int32_t i, int32_t deep) { if (i > 0 && there(i) && bee_win[i].deep != (deep != 0)) { bee_win[i].deep = deep != 0; pack(); } }
// As if it had been made so large by hand; only without a window.
void bee_room_resize(int32_t i, int32_t w, int32_t h) { if (bee_headless && i > 0 && there(i) && w > 0 && h > 0 && w <= 8192 && h <= 8192) { bee_win[i].w = w; bee_win[i].h = h; sized(i); } }
// Its corner in the canvas, in pixels.
int32_t bee_canvas_x(int32_t i) { return there(i) ? bee_win[i].x : 0; }
int32_t bee_canvas_y(int32_t i) { return there(i) ? bee_win[i].y : 0; }

// 0 fine; 1 no compositor; 2 it lacks something; 3 no GPU; 4 this process has had its one window
int32_t bee_open(const uint8_t *title, size_t n, int32_t w, int32_t h, int32_t headless) {
    static bool opened;
    if (opened) return 4;
    opened = true;
    bee_headless = headless != 0;
    bee_win[0] = (BeeWin){.used = true, .w = w < 1 ? 1 : w > 8192 ? 8192 : w, .h = h < 1 ? 1 : h > 8192 ? 8192 : h, .scale = 120, .ready = true, .configured = bee_headless};
    sized(0);
    if (!bee_headless) bee_heed();
    signal(SIGPIPE, SIG_IGN); // who reads our clipboard may stop halfway
    if (!bee_headless) {
        bee_display = wl_display_connect(0);
        if (!bee_display) return 1;
        xkb = xkb_context_new(0);
        const char *locale = getenv("LC_ALL");
        if (!locale || !*locale) locale = getenv("LC_CTYPE");
        if (!locale || !*locale) locale = getenv("LANG");
        struct xkb_compose_table *table = xkb ? xkb_compose_table_new_from_locale(xkb, locale && *locale ? locale : "C", XKB_COMPOSE_COMPILE_NO_FLAGS) : 0;
        if (table) { compose = xkb_compose_state_new(table, XKB_COMPOSE_STATE_NO_FLAGS); xkb_compose_table_unref(table); }
        wake_fd = eventfd(0, EFD_NONBLOCK | EFD_CLOEXEC);
        if (wake_fd < 0) return 2;
        repeat_fd = timerfd_create(CLOCK_MONOTONIC, TFD_NONBLOCK | TFD_CLOEXEC);
        wl_registry_add_listener(wl_display_get_registry(bee_display), &reg_l, 0);
        wl_display_roundtrip(bee_display);
        if (!compositor || !wm || !xkb) return 2;
        if (seat) bee_clip_seat(seat);
        if (n > 127) n = 127;
        memcpy(app_name, title, n); app_name[n] = 0;
        if (!window_new(0, app_name)) return 2;
        while (!bee_win[0].configured) if (wl_display_dispatch(bee_display) < 0) return 2;
    }
    return gpu_open() ? 0 : 3;
}

void bee_title(int32_t i, const uint8_t *title, size_t n) {
    if (!there(i) || !own[i].top) return;
    char name[512];
    if (n > 511) { n = 511; while (n && (title[n] & 0xc0) == 0x80) n--; } // not in the middle of a character
    memcpy(name, title, n); name[n] = 0;
    xdg_toplevel_set_title(own[i].top, name);
}

// Waits up to `ms` (-1: until something happens) and reads what came. 0: the connection is lost.
int32_t bee_wait(int32_t ms) {
    if (bee_headless) return 1;
    if (!bee_display) return 0;
    // The driver reads the same socket, so our events may be here already: then don't sleep on it.
    while (wl_display_prepare_read(bee_display) != 0) {
        if (wl_display_dispatch_pending(bee_display) < 0) return 0;
        ms = 0;
    }
    if (ring_n) ms = 0;
    // A room may have to set the pace: soon it is known whether window 0 sleeps.
    if (!bee_win[0].ready && room_ready() && ms_now() - asked < ASLEEP && (ms < 0 || ms > ASLEEP)) ms = ASLEEP;
    bool behind = wl_display_flush(bee_display) < 0;
    if (behind && errno != EAGAIN) { wl_display_cancel_read(bee_display); return 0; }
    struct pollfd f[3 + BEE_CLIP_FDS] = {{wl_display_get_fd(bee_display), (short)(POLLIN | (behind ? POLLOUT : 0)), 0}, {repeat_fd, POLLIN, 0}, {wake_fd, POLLIN, 0}};
    int got = poll(f, (nfds_t)(3 + bee_clip_fds(f + 3)), ms);
    if (got > 0 && (f[0].revents & ~POLLOUT)) { if (wl_display_read_events(bee_display) < 0) return 0; }
    else wl_display_cancel_read(bee_display);
    // First what came: the key may have been let go already, and then it doesn't repeat.
    if (wl_display_dispatch_pending(bee_display) < 0) return 0;
    if (got > 0 && (f[1].revents & POLLIN)) {
        uint64_t times = 0;
        if (read(repeat_fd, &times, 8) == 8 && repeat_key) press(repeat_key, 2);
    }
    if (got > 0 && (f[2].revents & POLLIN)) { uint64_t times; if (read(wake_fd, &times, 8) == 8) bee_push(EV_WAKE, 0, 0, 0); }
    bee_clip_run();
    return wl_display_dispatch_pending(bee_display) >= 0;
}
// In the measure of the pointer's positions.
int32_t bee_width(int32_t i) { return there(i) ? bee_win[i].w : 0; }
int32_t bee_height(int32_t i) { return there(i) ? bee_win[i].h : 0; }
int32_t bee_pixel_width(int32_t i) { return there(i) ? bee_win[i].pw : 0; }
int32_t bee_pixel_height(int32_t i) { return there(i) ? bee_win[i].ph : 0; }

void bee_close(void) {
    gpu_close();
    bee_clip_close();
    if (bee_display) { wl_display_disconnect(bee_display); bee_display = 0; }
}

static const uint8_t font[] = {
#embed "LiberationSans-Regular.ttf"
};
size_t bee_font(uint8_t *out, size_t n) { // its size; copied only if it fits
    if (n >= sizeof font) memcpy(out, font, sizeof font);
    return sizeof font;
}
