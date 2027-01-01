# libmpv for Android, Synker's build

libmpv for [Synker](https://github.com/Synker-app/synker)'s Android app, packaged
as the `full-<abi>.jar` files that `media_kit_libs_android_video` downloads
(`lib/<abi>/*.so`). A fork of
[zeet2020/libmpv-android](https://github.com/zeet2020/libmpv-android), itself a fork
of [edde746/libmpv-android](https://github.com/edde746/libmpv-android) and
[jarnedemeulemeester/libmpv-android](https://github.com/jarnedemeulemeester/libmpv-android).
Our changes go straight to `main`; the remote to merge from is zeet2020's (or
edde746's) `main`.

**What it is:** mpv 0.42.0 with libplacebo (`gpu-next`, Dolby Vision reshaping),
FFmpeg 9.1 with every decoder, MediaCodec, dav1d, libdovi and libxml2, for arm64-v8a,
armeabi-v7a and x86_64, Android 8 (API 26) and later. GPLv3+ (see License below).

**What this fork adds** to upstream's patches (Dolby Vision decoder selection and
profile 7 conversion, `vo=mediacodec` with a subtitle surface, a BT.2020 PQ EGL
surface, AudioTrack passthrough):

| Patch | What |
|---|---|
| `ffmpeg/1001-mediacodec-dovi-rpu` | RPU attached to MediaCodec frames, so gpu-next reshapes profile 5 (from [vidzer](https://github.com/vidzer-app/libmpv-android-video-build)) |
| `ffmpeg/1002-mediacodec-p010` | 10-bit output copied back with `mediacodec-copy` (vidzer) |
| `ffmpeg/1003-mediacodec-stall-timeout` | A decoder that takes and gives nothing no longer spins under mpv's lock (vidzer) |
| `ffmpeg/1004-mediacodec-dolby-vision-surface-only` | The `video/dolby-vision` decoder only when decoding to a Surface (`dolby_vision=-1`, the default) |
| `ffmpeg/1005-mediacodec-mstar-chroma` | The chroma an MStar television decoder leaves out of 10-bit frames at some heights is filled from the line above, instead of showing as a green streak |
| `ffmpeg/1006-mediacodec-frame-rate` | MediaCodec is told the film's frame rate. Without it an MStar television decoder guesses, and at times drops 60% of a 24fps film itself |
| `ffmpeg/1007-mediacodec-dovi-enhancement-layer-10-bit` | A Dolby Vision enhancement layer decoded to memory is asked for in 10 bits; an MStar television decoder returns 8 otherwise. Only the layer: 10 bits for every film slowed HDR10 on the default output from 0.50x to 0.30x |
| `ffmpeg/1008-mediacodec-hdr-static-info` | Frames copied to memory carry the mastering display and light levels that MediaCodec reports. Without them `gpu-next` showed an HDR10 film about 20% darker than software decoding does, and a Dolby Vision film's skin paler |
| `ffmpeg/1009-mediacodec-hdr10plus` | HDR10+ goes to the frames copied to memory and not to the decoder. A MediaTek television decoder tone mapped those frames with it: orange came back deep red, about four frames late. Right, such a film is as slow there as other 4K HDR films |
| `mpv/1001-vo-change-refresh-seek` | A `vo` change restarts the decoder at a keyframe (vidzer) |
| `mpv/1002-vo-mediacodec-no-lookahead` | `vo=mediacodec` no longer decodes one frame ahead: each waiting frame holds one of the decoder's few buffers, which cost 4K AV1 about 20 frames in 20s on a television. Only the lookahead: unlike `video-latency-hacks`, seeks still wait for their first frame, and unlike `VO_CAP_NORETAIN`, subtitles are still redrawn while paused |
| `mpv/1003-vo-mediacodec-clear-osd-surface` | `vo=mediacodec` clears its subtitle surface when it closes, so the last subtitle does not stay on the screen |
| `mpv/1004-sub-pgs-cropped-video` | PGS keeps its size and place on a film whose black bars were cropped off (from [libmpv-darwin-build](https://github.com/Synker-app/libmpv-darwin-build), where it is `mpv-pgs-cropped-video`) |
| `mpv/1005-vd-lavc-container-frame-rate` | The decoder is given the container's frame rate, which `ffmpeg/1006` passes on |
| `mpv/1006-audio-passthrough-fallback` | When the audio output refuses Dolby or DTS passthrough, playback carries on with decoded sound. mpv stood still at the start, or went on in silence mid-film, until a seek |
| `mpv/1007-dovi-enhancement-layer-only-where-composed` | The Dolby Vision enhancement layer (profile 7) is read and decoded only for `gpu-next`, which composes it. mpv 0.42 opened a second decoder for every output and paired its frames with the picture, so `vo=mediacodec` ran unevenly and took about 2s to seek back ([mpv issue 18937](https://github.com/mpv-player/mpv/issues/18937)) |
| `mpv/1008-dovi-enhancement-layer-packet-position` | The Dolby Vision enhancement layer's packets carry the position of the picture packet they came from. Without one, a profile 7 film in an MKV refused every refresh seek under `gpu-next`, and a newly chosen audio track stayed silent for 8s or more |
| `mpv/1009-refresh-seek-single-stream` | Reading the only selected stream again after a `vo` change drops its queued packets first. They were kept, so a profile 7 film without sound could refuse later refresh seeks, coming back from HOME on `gpu-next` |
| `mpv/1010-dovi-enhancement-layer-10-bit` | The enhancement layer's decoder is told what it decodes, which `ffmpeg/1007` needs, and a layer that still comes back in 8 bits is left out. `gpu-next` read it as a large correction of every pixel: wrong colours, and nothing of what the layer holds |

Plus: libxml2, which FFmpeg needs to open DASH (`.mpd`) addresses,
libplacebo's C++ runtime linked statically (no `libc++_shared.so`),
`buildscripts/bundle_media_kit.sh`, which packages the jars and builds
`libmediakitandroidhelper.so` from
[media-kit-android-helper](https://github.com/media-kit/media-kit-android-helper),
and a CI that builds them and publishes a release for a tag
`v<mpv version>-synker.<n>`.

**Building locally:** `cd buildscripts && ./download.sh && ./patch.sh &&
MPV_ARCHS="arm64" ./build.sh mpv && ./bundle_media_kit.sh`.

Based on [mpv-android](https://github.com/mpv-android/mpv-android)

## Building from source

Take a look at [README.md](buildscripts/README.md) inside the `buildscripts` directory.

## License

This project as a whole is licensed under the **GNU General Public License v3.0 or
later** (see [LICENSE](LICENSE)).

GPLv3+ is not a choice so much as a consequence of the build configuration: FFmpeg
is built with `--enable-gpl --enable-version3`, which FFmpeg's own `configure`
resolves to "GPL version 3 or later", and mpv is built with the default
`-Dgpl=true` (GPLv2 or later). The `libmpv.so` and `libav*.so` binaries shipped in
the AAR are therefore GPLv3+, and any application linking this library must be
GPLv3-compatible.

The patches under `buildscripts/patches/` modify files that are LGPLv2.1-or-later
upstream (mpv, FFmpeg, libplacebo). Our changes to them are distributed under
GPLv3-or-later, as permitted by LGPLv2.1 section 3. The unmodified upstream code
remains available from upstream under its original terms.

The Kotlin/JNI wrapper in `libmpv/src/` and the scripts in `buildscripts/` derive
from [mpv-android](https://github.com/mpv-android/mpv-android) and
[jarnedemeulemeester/libmpv-android](https://github.com/jarnedemeulemeester/libmpv-android),
which are MIT licensed. That grant is retained in [LICENSE.MIT](LICENSE.MIT) and
continues to apply to the code inherited from those projects.
