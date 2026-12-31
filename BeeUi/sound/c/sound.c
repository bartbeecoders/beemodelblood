// Plays 48,000 samples a second for two ears, in time with a clock that the caller has.
//
// The caller says now and then which sample is to be heard at that moment (`bee_sound_at`), and puts in what comes next (`bee_sound_put`). A thread gives
// that to the device, as far ahead as the device wants it: so it works out itself which sample is due, from the clock and from how late
// the device is. What was put in too late or not at all is silence. Everything here can be called by any thread.
#include <dlfcn.h>
#include <errno.h>
#include <pthread.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <time.h>

enum { RATE = 48000, ROOM = RATE * 3, PART = RATE / 100 };

// ---- PulseAudio, which PipeWire speaks too: only what is used here of <pulse/simple.h>
typedef struct { int format; uint32_t rate; uint8_t channels; } pa_spec;
typedef struct { uint32_t maxlength, tlength, prebuf, minreq, fragsize; } pa_room;
static struct {
    void *(*open)(const char *, const char *, int, const char *, const char *, const pa_spec *, const void *, const pa_room *, int *);
    void (*close)(void *);
    int (*write)(void *, const void *, size_t, int *);
    int (*flush)(void *, int *);
    uint64_t (*latency)(void *, int *);
} pulse;
// ---- and of <alsa/asoundlib.h>
static struct {
    int (*open)(void **, const char *, int, int);
    int (*set)(void *, int, int, unsigned, unsigned, int, unsigned);
    long (*write)(void *, const void *, unsigned long);
    int (*recover)(void *, int, int);
    int (*delay)(void *, long *);
    int (*drop)(void *);
    int (*prepare)(void *);
    int (*close)(void *);
} alsa;

enum device { NONE, PULSE, ALSA, FILED };
static struct {
    pthread_mutex_t lock;
    pthread_cond_t wakes;
    pthread_t thread;
    bool runs, quits, plays;
    // Nothing could be opened the last time.
    bool deaf;
    // Which one the caller wants: "" for whatever there is, "off", or "file:" and a path.
    char wants[1024];
    float loud;
    // The sample `at` is heard at the moment `when`, in nanoseconds; and how often that was said anew.
    int64_t at, when;
    uint64_t turn;
    // What is there: the samples from `low` on, before `high`.
    int64_t low, high;
    int16_t ring[ROOM * 2];
} all = { .lock = PTHREAD_MUTEX_INITIALIZER, .loud = 1 };

static int64_t now(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return (int64_t)t.tv_sec * 1000000000 + t.tv_nsec;
}

// ---- the thread
static enum device kind;
static void *line;
static FILE *file;
// When the file began, and how many samples it has.
static int64_t file_from, file_has;

static bool all_there(void *lib, const char *const *names, void **to, size_t n) {
    for (size_t i = 0; i < n; i++) if (!(to[i] = dlsym(lib, names[i]))) return false;
    return true;
}
static bool open_pulse(void) {
    if (!pulse.open) {
        void *lib = dlopen("libpulse-simple.so.0", RTLD_NOW | RTLD_LOCAL);
        if (!lib) return false;
        static const char *const names[] = { "pa_simple_new", "pa_simple_free", "pa_simple_write", "pa_simple_flush", "pa_simple_get_latency" };
        void *to[5];
        if (!all_there(lib, names, to, 5)) return false;
        memcpy(&pulse, to, sizeof to);
    }
    int why;
    pa_spec spec = { .format = 3, .rate = RATE, .channels = 2 };
    pa_room room = { .maxlength = UINT32_MAX, .tlength = RATE / 20 * 4, .prebuf = PART * 4, .minreq = PART * 4, .fragsize = UINT32_MAX };
    line = pulse.open(nullptr, "BeeModel", 1, nullptr, "Film", &spec, nullptr, &room, &why);
    if (line) kind = PULSE;
    return line;
}
static bool open_alsa(void) {
    if (!alsa.open) {
        void *lib = dlopen("libasound.so.2", RTLD_NOW | RTLD_LOCAL);
        if (!lib) return false;
        static const char *const names[] = { "snd_pcm_open", "snd_pcm_set_params", "snd_pcm_writei", "snd_pcm_recover", "snd_pcm_delay", "snd_pcm_drop", "snd_pcm_prepare", "snd_pcm_close" };
        void *to[8];
        if (!all_there(lib, names, to, 8)) return false;
        memcpy(&alsa, to, sizeof to);
    }
    if (alsa.open(&line, "default", 0, 0) < 0) return line = nullptr, false;
    // 16 bits, left and right by turns, and at most 80 milliseconds ahead.
    if (alsa.set(line, 2, 3, 2, RATE, 1, 80000) < 0) return alsa.close(line), line = nullptr, false;
    kind = ALSA;
    return true;
}
static bool open_line(const char *wants) {
    if (kind != NONE) return true;
    if (!strcmp(wants, "off")) return false;
    if (!strncmp(wants, "file:", 5)) {
        file = fopen(wants + 5, "wb");
        file_from = now();
        file_has = 0;
        if (file) kind = FILED;
        return file;
    }
    return open_pulse() || open_alsa();
}
static void close_line(void) {
    if (kind == PULSE) pulse.close(line);
    if (kind == ALSA) alsa.close(line);
    if (kind == FILED) fclose(file);
    kind = NONE;
    line = nullptr;
    file = nullptr;
}
static bool give(const int16_t *samples) {
    int why;
    if (kind == PULSE) return pulse.write(line, samples, PART * 4, &why) >= 0;
    if (kind == ALSA) {
        for (long done = 0; done < PART;) {
            long n = alsa.write(line, samples + done * 2, (unsigned long)(PART - done));
            if (n < 0 && alsa.recover(line, (int)n, 1) < 0) return false;
            if (n > 0) done += n;
        }
        return true;
    }
    // As a device would, it takes a part when that is due.
    int64_t due = file_from + file_has * 1000000000 / RATE;
    struct timespec t = { .tv_sec = due / 1000000000, .tv_nsec = due % 1000000000 };
    while (clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME, &t, nullptr) == EINTR) {}
    file_has += PART;
    return fwrite(samples, 4, PART, file) == PART;
}
// How many nanoseconds after now the next sample is heard that is given.
static int64_t late(void) {
    if (kind == PULSE) {
        int why = 0;
        uint64_t us = pulse.latency(line, &why);
        return why || us > 2000000 ? 60000000 : (int64_t)us * 1000;
    }
    if (kind == ALSA) {
        long n = 0;
        if (alsa.delay(line, &n) < 0 || n < 0) return 0;
        return (int64_t)n * 1000000000 / RATE;
    }
    return file_from + file_has * 1000000000 / RATE - now();
}
// What waits in the device isn't wanted any more.
static void hush(void) {
    int why;
    if (kind == PULSE) pulse.flush(line, &why);
    if (kind == ALSA) alsa.drop(line), alsa.prepare(line);
    if (kind == FILED) {
        fflush(file);
        file_from = now() - file_has * 1000000000 / RATE;
    }
}

static void *play(void *unused) {
    (void)unused;
    static const int16_t none[PART * 2];
    int16_t part[PART * 2];
    // The next sample to give, which turn that is of, and how many parts were given in it.
    int64_t next = 0;
    uint64_t turn = 0, given = 0;
    float loud = 0;
    pthread_mutex_lock(&all.lock);
    for (;;) {
        if (all.quits) break;
        if (!all.plays) {
            if (kind == NONE) {
                pthread_cond_wait(&all.wakes, &all.lock);
                continue;
            }
            if (turn) {
                turn = 0;
                pthread_mutex_unlock(&all.lock);
                hush();
                pthread_mutex_lock(&all.lock);
                continue;
            }
            // For a while it stays open, to be there at once.
            struct timespec t;
            clock_gettime(CLOCK_MONOTONIC, &t);
            t.tv_sec += 5;
            if (pthread_cond_timedwait(&all.wakes, &all.lock, &t) == ETIMEDOUT && !all.plays) close_line();
            continue;
        }
        bool fresh = turn != all.turn;
        turn = all.turn;
        char wants[sizeof all.wants];
        memcpy(wants, all.wants, sizeof wants);
        pthread_mutex_unlock(&all.lock);
        // To open one, and to write to it, can take a while.
        bool good = open_line(wants);
        if (good && fresh) {
            hush();
            given = 0;
            loud = 0;
            // Only when it runs it knows how late it is.
            for (int i = 0; good && i < 3; i++) good = give(none);
        }
        int64_t due = 0;
        bool looks = good && given % 8 == 0;
        if (looks) due = now() + late();
        pthread_mutex_lock(&all.lock);
        if (!good) {
            all.plays = false;
            all.deaf = true;
            turn = 0;
            close_line();
            continue;
        }
        if (!all.plays || turn != all.turn) continue;
        if (looks) {
            int64_t at = all.at + (int64_t)((double)(due - all.when) * (RATE / 1e9));
            int64_t off = at - next;
            // The ear hears a jump, and not a hundredth of a second.
            if (given == 0 || off > PART * 3 || off < -PART * 3) next = at;
        }
        for (int i = 0; i < PART; i++) {
            int64_t k = next + i;
            loud += (all.loud - loud) * 0.005f;
            for (int way = 0; way < 2; way++) part[i * 2 + way] = k >= all.low && k < all.high ? (int16_t)(all.ring[(k % ROOM) * 2 + way] * loud) : 0;
        }
        next += PART;
        given++;
        pthread_mutex_unlock(&all.lock);
        good = give(part);
        pthread_mutex_lock(&all.lock);
        if (!good) {
            // As when headphones are taken out: it is opened anew.
            close_line();
            all.turn++;
        }
    }
    pthread_mutex_unlock(&all.lock);
    close_line();
    return nullptr;
}

// ---- for the caller
void bee_sound_use(const uint8_t *wants, size_t n) {
    pthread_mutex_lock(&all.lock);
    if (n >= sizeof all.wants) n = 0;
    if (n) memcpy(all.wants, wants, n);
    all.wants[n] = 0;
    pthread_mutex_unlock(&all.lock);
}
void bee_sound_loud(float v) {
    pthread_mutex_lock(&all.lock);
    all.loud = v >= 0 && v <= 1 ? v : 1;
    pthread_mutex_unlock(&all.lock);
}
// The sample `at` is to be heard now. Gives the first one that is still to be put in.
int64_t bee_sound_at(int64_t at) {
    if (at < 0) at = 0;
    pthread_mutex_lock(&all.lock);
    if (!all.runs) {
        pthread_condattr_t how;
        pthread_condattr_init(&how);
        pthread_condattr_setclock(&how, CLOCK_MONOTONIC);
        pthread_cond_init(&all.wakes, &how);
        pthread_condattr_destroy(&how);
        all.quits = false;
        all.runs = pthread_create(&all.thread, nullptr, play, nullptr) == 0;
    }
    int64_t t = now();
    int64_t off = at - (all.at + (int64_t)((double)(t - all.when) * (RATE / 1e9)));
    // The picture comes in steps, so it is only followed if it is really elsewhere.
    if (!all.plays || off > RATE / 16 || off < -RATE / 16) {
        all.at = at;
        all.when = t;
        all.turn++;
        all.plays = all.runs;
        all.deaf = false;
        pthread_cond_signal(&all.wakes);
    }
    if (at < all.low || at > all.high) all.low = all.high = at;
    int64_t high = all.high;
    pthread_mutex_unlock(&all.lock);
    return high;
}
// 16 bits, left and right by turns. What was there from `at` on goes.
void bee_sound_put(int64_t at, const uint8_t *samples, size_t bytes) {
    int64_t n = (int64_t)(bytes / 4);
    if (at < 0 || n > ROOM) return;
    pthread_mutex_lock(&all.lock);
    if (at < all.low || at > all.high) all.low = at;
    for (int64_t i = 0; i < n; i++) memcpy(&all.ring[((at + i) % ROOM) * 2], samples + i * 4, 4);
    all.high = at + n;
    if (all.high - all.low > ROOM) all.low = all.high - ROOM;
    pthread_mutex_unlock(&all.lock);
}
void bee_sound_stop(void) {
    pthread_mutex_lock(&all.lock);
    if (all.plays) {
        all.plays = false;
        all.low = all.high = 0;
        pthread_cond_signal(&all.wakes);
    }
    pthread_mutex_unlock(&all.lock);
}
// There is nothing to hear it with.
int32_t bee_sound_deaf(void) {
    pthread_mutex_lock(&all.lock);
    int32_t v = all.deaf;
    pthread_mutex_unlock(&all.lock);
    return v;
}
void bee_sound_close(void) {
    pthread_mutex_lock(&all.lock);
    bool runs = all.runs;
    all.quits = true;
    all.plays = false;
    all.runs = false;
    if (runs) pthread_cond_signal(&all.wakes);
    pthread_mutex_unlock(&all.lock);
    if (runs) pthread_join(all.thread, nullptr);
}
