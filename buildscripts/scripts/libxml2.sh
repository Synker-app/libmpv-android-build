#!/bin/bash -e

. ../../include/depinfo.sh
. ../../include/path.sh

build=_build$ndk_suffix

if [ "$1" == "build" ]; then
	true
elif [ "$1" == "clean" ]; then
	rm -rf $build
	exit 0
else
	exit 255
fi

unset CC CXX # meson wants these unset

# Only for FFmpeg's DASH demuxer, which parses manifests from memory. Android has
# iconv only from API 28; UTF-8 and UTF-16, all a manifest may use, need none.
meson setup $build --cross-file "$prefix_dir"/crossfile.txt \
  -D{iconv,icu,zlib,http,modules,python,docs,readline,history}=disabled

ninja -C $build -j$cores
DESTDIR="$prefix_dir" ninja -C $build install
