# YancoTV for Android: FFmpeg components, their source, and how to replace them

YancoTV for Android includes FFmpeg and the libraries listed below. They are licensed under the
GNU Lesser General Public License, versions 2.1 and 3. **This repository is the complete source for
them, with the scripts used to build them and instructions for replacing them in the app.** It is
free of charge. If a link here ever stops working, write to the contact address on
[yancoapps.com](https://yancoapps.com) and we will send you the same files.

This repository holds only those components. YancoTV's own code is not here and is not covered by
these licences. The app does not link its own code into either FFmpeg build. It loads them as
separate shared libraries (`.so` files) at run time, so either one can be replaced.

## What is in the app, and where its source is

The app ships two separate FFmpeg builds.

### 1. `libffmpegJNI.so`: the audio and video decoders used by the player

This is Media3's FFmpeg decoder extension: a small JNI shim with FFmpeg linked into it statically.
It is built for `arm64-v8a` and `armeabi-v7a`.

| Part | Version | Licence | In this repository |
|---|---|---|---|
| FFmpeg | `release/6.0` branch, commit [`7cd3450def6a8e8c7aa187755574b909b7e9eabe`](https://github.com/FFmpeg/FFmpeg/commit/7cd3450def6a8e8c7aa187755574b909b7e9eabe) (libavcodec 60.3.100) | LGPL 2.1 or later. Built without `--enable-gpl` and without `--enable-nonfree`. | `libffmpegJNI/FFmpeg-7cd3450d....tar.gz` |
| Media3 JNI shim and build script | androidx/media tag `1.5.1` (commit `76088cd6af7f263aba238b7a48d64bd4f060cb8b`), `libraries/decoder_ffmpeg/src/main/jni`, unmodified | Apache 2.0 | `libffmpegJNI/media3-1.5.1-jni/` |
| Build recipe | NDK r26d (26.3.11579264), minimum API 24 | | `libffmpegJNI/build.sh` |

Only these decoders are enabled: ac3, eac3, mp3, mp3float, aac, aac_latm, alac, flac, dca, truehd,
mlp, opus, vorbis, pcm_alaw, pcm_mulaw, pcm_s16le/be, pcm_s24le/be, pcm_s32le/be, pcm_f32le/be,
hevc, h264, mpeg2video, mpeg4, vp8, vp9. Everything else is disabled with Media3's script.

**Which app versions:**

- **Builds made after 2026-12-01** carry the file this repository rebuilds. Its SHA-256 is in
  `libffmpegJNI/SHIPPED.sha256`. Running `libffmpegJNI/build.sh` with NDK r26d gives the same
  bytes except the 20-byte build ID, which depends on the folder you build in. The script prints
  both hashes, with and without it. This was checked on macOS from a clean folder; a Linux host has
  not been tried.
- **Releases v1.6.2-26 up to and including 1.7.0-beta8** carry an earlier build, from April 2026,
  of the same branch, with the same NDK, the same decoders and the same script. Its exact FFmpeg
  commit was not recorded at the time. On `release/6.0`, the commits between 2026-01-02 and
  2026-05-16 change only code that this build does not compile (swscale, avformat, CI files), so the
  source above is the source of that build's decoders too. Rebuilt here, it comes out the same
  size, with 21 bytes different on `armeabi-v7a` (20 of them the build ID) and 1,315 on
  `arm64-v8a`. The difference is a reordered block of constants, which we attribute to the
  build machine, not to the source. Those builds' files have these SHA-256 hashes:
  - `arm64-v8a`: `aeee805b8438361a44bd0edfaf1232d6665b42683c70fa348a4e2be39f0f1fd6`
  - `armeabi-v7a`: `ac97f7870a07ad9438e3b5b260bcd849bf5d351c30cf6d076ee70e5ec397730c`

### 2. ffmpeg-kit: used to repackage a stream for a Chromecast

These files are `libavcodec.so`, `libavformat.so`, `libavutil.so`, `libavfilter.so`,
`libavdevice.so`, `libswresample.so`, `libswscale.so`, `libffmpegkit.so` and
`libffmpegkit_abidetect.so`. They come from the Maven package
`io.github.jamaismagic.ffmpeg:ffmpeg-kit-main-tls-16kb:6.1.4`. YancoTV uses it unmodified, and every
tagged release from v1.6.2-26 onward carries it.

That package was built by the project's CI from
[JamaisMagic/ffmpeg-kit-16KB](https://github.com/JamaisMagic/ffmpeg-kit-16KB) at commit
`0cea5305427880f0ca473391107771304be4fef9` (release `ffmpeg-kit-android-tls-2026-01-28T03-48-43`),
with NDK r27d and:

```
./android.sh --disable-arm-v7a --disable-lib-openssl --enable-android-media-codec --enable-android-zlib --enable-gnutls
```

The AAR YancoTV builds against has SHA-256
`7e779bfae95ab991d7a7b9a674dd0fccc502b51f78f8809a937616dc13027770`. That is the same as the file on
Maven Central and the same as the AAR attached to that GitHub release, which ties the package to
that commit. The libraries report their own licence as **LGPL version 3 or later**. GnuTLS and GMP
require `--enable-version3`, and there is no `--enable-gpl` or `--enable-nonfree`.

The build script downloads each library at a pinned tag. They are mirrored here as they were at
those tags:

| File in `ffmpeg-kit/` | What it is | Licence |
|---|---|---|
| `ffmpeg-kit-16KB-0cea5305.tar.gz` | ffmpeg-kit at the commit above: build scripts, patches, the Android shim | LGPL 3.0 |
| `FFmpeg-n6.1.4-arthenica.tar.gz` | FFmpeg, arthenica/FFmpeg tag `n6.1.4` | LGPL 2.1+ (used as LGPL 3) |
| `gnutls-3.8.10-arthenica.tar.gz` | GnuTLS, arthenica/gnutls tag `3.8.10` | LGPL 2.1+ |
| `nettle-3.10.2-arthenica.tar.gz` | Nettle, arthenica/nettle tag `nettle_3.10.2_release_20250626` | LGPL 3+ or GPL 2+ |
| `gmp-6.2.1-arthenica.tar.gz` | GMP, arthenica/gmp tag `v6.2.1` | LGPL 3+ or GPL 2+ |
| `libiconv-1.17-arthenica.tar.gz` | libiconv, arthenica/libiconv tag `v1.17` | LGPL 2.1+ |
| `cpu_features-0.10.1-arthenica.tar.gz` | cpu_features, arthenica/cpu_features tag `v0.10.1` | Apache 2.0 |
| `gnulib-485d983b.tar.gz` | gnulib, commit `485d983b7795548fb32b12fbe8370d40789e88c4`, which ffmpeg-kit pins for libiconv | LGPL / GPL (per file) |
| `gnulib-9b20d162.tar.gz`, `gnulib-7d75436a.tar.gz` | gnulib for GnuTLS: see the note below | LGPL / GPL (per file) |

**gnulib for GnuTLS.** ffmpeg-kit's GnuTLS step runs `git submodule update --remote gnulib`. That
takes the newest commit of arthenica/gnulib at build time rather than a fixed one. The CI build ran
between 03:06 and 03:47 UTC on 2026-01-28. The newest gnulib commits by then were `7d75436a` (dated
03:32) and the one before it, `9b20d162` (2026-01-27 18:39). Which one the build picked depends on
when the mirror received `7d75436a`, which we cannot see, so both are included.

Each archive is GitHub's snapshot of that tag or commit, mirrored as downloaded on 2026-12-01.
`SHA256SUMS` lists their hashes.

## Replacing them in the app

The app loads these libraries by name, and nothing in it checks a hash. To use your own build:

1. Build the library with the source and recipe above. For `libffmpegJNI.so`, that is
   `libffmpegJNI/build.sh <path to NDK r26d>`. For ffmpeg-kit, follow `android.sh` in its archive
   with the flags above.
2. Unpack the YancoTV APK. Replace the file under `lib/<abi>/` with yours.
3. Re-sign the APK with your own key (`apksigner`) and install it.

A re-signed APK installs as a separate copy, not over the store copy. Logins that were kept in the
device's Keystore do not carry over, so add your playlists again.

## Licences

The licence texts are in `LICENSES/`: LGPL 2.1, LGPL 3, and GPL 2 and GPL 3, which those refer to
and which Nettle and GMP offer as alternatives. Each archive also carries its own copyright and
licence files. The Media3 files keep their Apache 2.0 headers, and its licence is in
`libffmpegJNI/media3-1.5.1-jni/LICENSE-Apache-2.0`.

## Building on macOS

macOS file systems usually ignore letter case. FFmpeg release tarballs contain a file named
`VERSION`, which then shadows the C++ header `<version>` when the shim is compiled. The commit
snapshot used here has no such file, so `build.sh` needs no workaround. If you build from an
official FFmpeg release tarball instead, rename `VERSION` before the shim step.
