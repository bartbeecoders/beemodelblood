// The boundary between Rattle and C. Every call takes plain numbers or a slice (address, length),
// keeps no pointer that it is given, and checks every length and index itself.
#pragma once
#include <stddef.h>
#include <stdint.h>
#include <stdbool.h>
#include <wayland-client.h>

enum { EV_NONE, EV_CLOSE, EV_RESIZE, EV_MOVE, EV_BUTTON, EV_SCROLL, EV_KEY, EV_TEXT, EV_LEAVE, EV_PASTE, EV_COMPOSE, EV_WAKE, EV_OVER }; // EV_COMPOSE: how many bytes of `bee_given` are its own; EV_OVER: the pointer is over that window from here on; EV_CLOSE: which window

// window.c
extern struct wl_display *bee_display;
// The windows: 0 is the one that the program lives in, and the others, its rooms, come and go. All of them are parts of one picture, the
// canvas, which is drawn once for a frame; each window shows its part of it. So whatever is drawn is there only once on the GPU.
enum { BEE_WINDOWS = 9 };
typedef struct {
    bool used;
    int w, h;   // in the measure of the compositor
    int pw, ph; // the same in pixels
    int scale;  // pixels in 120 of the compositor's
    int x, y;   // its corner in the canvas
    bool deep;  // what is drawn under the UI is in it too, and not only in window 0
    struct wl_surface *surface;
    bool configured, ready; // the compositor wants a frame
    bool behind; // it hasn't got the last one
} BeeWin;
extern BeeWin bee_win[BEE_WINDOWS];
extern int bee_cw, bee_ch; // the canvas, in pixels
extern int bee_dw, bee_dh; // and as much of it, from its corner, as holds all that is deep
extern bool bee_headless;
extern uint32_t bee_serial; // of the last key or button, which the clipboard asks for
extern struct wl_data_device_manager *bee_data;
extern struct zwp_text_input_manager_v3 *bee_text_inputs;
bool bee_push(int kind, int a, int b, int c); // false: there was no room
void bee_uncompose(void);
void bee_frame_requested(int i);
void bee_frame_dropped(int i); // the present after it failed, so its callback never comes

// clip.c
struct pollfd;
enum { BEE_CLIP_FDS = 17 };
int bee_clip_fds(struct pollfd *f);
void bee_clip_run(void);
void bee_clip_seat(struct wl_seat *seat);
void bee_clip_close(void);
bool bee_is_typing(void);
void bee_push_text(const char *s);

// gpu.c
bool gpu_open(void);
bool gpu_window(int i); // it has a surface now
void gpu_window_gone(int i); // before its surface goes
void gpu_close(void);
