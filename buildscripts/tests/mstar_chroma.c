/* See mstar_chroma.sh. */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define FFALIGN(x, a) (((x) + (a) - 1) & ~((a) - 1))
#define FFMAX(a, b) ((a) > (b) ? (a) : (b))
typedef struct { int width, height; } AVCodecContext;
typedef struct { int stride, slice_height, crop_left, crop_top; } MediaCodecDecContext;
typedef struct { uint8_t *data[3]; int linesize[3]; } AVFrame;

#include "fill_unmapped_chroma.inc"

#define LOST 0xEE

/* The vendor's fault: chroma tiles of 32 bytes (16 samples of each plane) by
 * 16 lines take 640 bytes each, and only align16(5/8 * coded height) rows of
 * `stride` bytes are mapped. Whether any of the tile at (x, y) is beyond. */
static int lost(int stride, int height, int x, int y)
{
    const int coded = FFALIGN(height, 16);
    const long mapped = (long)FFALIGN(coded * 5 / 8, 16) * stride;
    const long tile = (long)(y / 16) * (stride / 32) + x / 16;

    return (tile + 1) * 640 > mapped;
}

static uint8_t sample(int plane, int x, int y)
{
    return (x * 7 + y * 13 + plane * 31) % 200;
}

static void fail(const char *what, int w, int h, int x, int y)
{
    printf("FAIL %dx%d: %s at chroma %d,%d\n", w, h, what, x, y);
    exit(1);
}

/* Returns how many samples of a plane the decoder lost. */
static int check(int w, int h)
{
    AVCodecContext avctx = { w, h };
    MediaCodecDecContext s = { FFALIGN(w, 32), h, 0, 0 };
    AVFrame frame = { { NULL } };
    const int cs = s.stride / 2, ch = (h + 1) / 2, cw = w / 2;
    /* Exact, so that the sanitizer sees any read or write out of bounds. */
    uint8_t *data = malloc(s.stride * h + 2 * cs * ch);
    int count = 0;

    for (int p = 1; p < 3; p++) {
        uint8_t *plane = data + s.stride * h + (p - 1) * cs * ch;
        frame.linesize[p] = cw;
        frame.data[p] = malloc(cw * ch);
        for (int y = 0; y < ch; y++) {
            for (int x = 0; x < cs; x++)
                plane[y * cs + x] = sample(p, x, y);
            for (int x = 0; x < cs; x += 16)
                if (lost(s.stride, h, x, y))
                    memset(plane + y * cs + x, LOST, 16);
            memcpy(frame.data[p] + y * cw, plane + y * cs, cw);
        }
    }

    fill_unmapped_chroma(&avctx, &s, data, &frame);

    for (int p = 1; p < 3; p++)
        for (int y = 0; y < ch; y++)
            for (int x0 = 0; x0 < cw; x0 += 16) {
                const int gone = lost(s.stride, h, x0, y);
                const int from = gone ? (ch - 1) / 16 * 16 - 1 : y;
                for (int x = x0; x < cw && x < x0 + 16; x++) {
                    count += gone;
                    if (frame.data[p][y * cw + x] != sample(p, x, from))
                        fail(gone ? "not the last good line" : "a good sample changed", w, h, x, y);
                }
            }
    free(data);
    free(frame.data[1]);
    free(frame.data[2]);
    return count / 2;
}

int main(void)
{
    /* As measured on the television, decoding 10-bit HEVC. */
    static const int bad[][2] = {
        { 1920, 648 }, { 1920, 656 }, { 1920, 680 }, { 1920, 688 }, { 1920, 776 }, { 1920, 784 },
        { 1920, 802 }, { 1920, 804 }, { 1920, 808 }, { 1920, 812 }, { 1920, 816 },
        { 1920, 904 }, { 1920, 912 }, { 1920, 936 }, { 1920, 944 },
        { 1920, 1036 }, { 1920, 1040 }, { 1920, 1064 }, { 1920, 1072 },
        { 3840, 1672 }, { 3840, 1712 }, { 3840, 1800 }, { 3840, 2056 }, { 3840, 2096 },
        { 1280, 528 }, { 1280, 552 }, { 1280, 688 }, { 1440, 802 }, { 960, 520 }, { 2560, 1072 },
    };
    static const int good[][2] = {
        { 1920, 720 }, { 1920, 800 }, { 1920, 820 }, { 1920, 824 }, { 1920, 1000 }, { 1920, 1024 },
        { 1920, 1048 }, { 1920, 1056 }, { 1920, 1080 },
        { 3840, 1600 }, { 3840, 1604 }, { 3840, 1608 }, { 3840, 1616 }, { 3840, 1920 }, { 3840, 2160 },
        { 1280, 720 }, { 720, 402 }, { 2048, 858 },
    };

    for (size_t i = 0; i < sizeof(bad) / sizeof(*bad); i++)
        if (!check(bad[i][0], bad[i][1]))
            fail("measured bad, the rule says clean", bad[i][0], bad[i][1], 0, 0);
    for (size_t i = 0; i < sizeof(good) / sizeof(*good); i++)
        if (check(good[i][0], good[i][1]))
            fail("measured clean, the rule says bad", good[i][0], good[i][1], 0, 0);
    /* Every even height: all that is lost is filled, nothing else is touched.
     * Where it starts is a fraction of the width, so narrow frames will do. */
    for (int h = 64; h <= 2176; h += 2) {
        check(320, h);
        check(402, h);
    }
    puts("mstar_chroma: ok");
    return 0;
}
