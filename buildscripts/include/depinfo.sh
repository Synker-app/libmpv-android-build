#!/bin/bash -e

## Dependency versions

v_platform=android-36
v_sdk=14742923_latest
v_ndk=29.0.14206865
v_sdk_build_tools=36.1.0
v_cmake=4.1.2

v_lua=5.2.4
v_libunibreak=6.1
v_libass=0.18.3
v_harfbuzz=15.2.0
v_fribidi=1.0.18
v_freetype=2.15.0
v_mbedtls=3.6.8
v_libxml2=2.15.4
v_libplacebo=7.387.0
v_libdovi=2.3.1
v_dav1d=1.5.5
v_ffmpeg=9.1
v_mpv=0.42.0


## Dependency tree
# I would've used a dict but putting arrays in a dict is not a thing

dep_mbedtls=()
dep_libxml2=()
dep_dav1d=()
dep_ffmpeg=(mbedtls libxml2 dav1d libdovi)
dep_freetype2=()
dep_fribidi=()
dep_harfbuzz=()
dep_libunibreak=()
dep_libass=(freetype fribidi harfbuzz libunibreak)
dep_lua=()
dep_libplacebo=()
dep_mpv=(ffmpeg libass lua libplacebo)
dep_mpv_android=(mpv)

