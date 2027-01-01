// The fonts for what is written in films, in the program itself: both under the SIL Open Font License 1.1, see ../fonts.
#include <stddef.h>
#include <stdint.h>
#include <string.h>
static const uint8_t fat[] = {
#embed "../fonts/TitanOne-Regular.ttf"
};
static const uint8_t round_one[] = {
#embed "../fonts/BalsamiqSans-Bold.ttf"
};
// Font 0 or 1: its size; copied only if it fits.
size_t bee_view_letters(uint32_t which, uint8_t *out, size_t n) {
    const uint8_t *from = which ? round_one : fat; const size_t size = which ? sizeof round_one : sizeof fat;
    if (n >= size) memcpy(out, from, size);
    return size;
}
