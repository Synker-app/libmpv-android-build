# libmpv for Android, Synker's build

libmpv for [Synker](https://github.com/Elbarae1921/synker)'s Android app, packaged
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
| `mpv/1001-vo-change-refresh-seek` | A `vo` change restarts the decoder at a keyframe (vidzer) |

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
