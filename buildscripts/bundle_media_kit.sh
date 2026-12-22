#!/bin/bash -e
#
# Synker: package what build.sh built as media_kit jars, the format
# media-kit/libmpv-android-video-build publishes and media_kit_libs_android_video
# downloads: one full-<abi>.jar per ABI, a zip holding lib/<abi>/*.so.
#
# Each jar carries libmpv.so, the shared FFmpeg libraries it links, and
# libmediakitandroidhelper.so, built here from media-kit-android-helper's
# native-lib.cpp. media_kit hands the JavaVM to FFmpeg through libavcodec.so's
# av_jni_set_java_vm, since this libmpv has no mpv_lavc_set_java_vm.
#
# Run after `./build.sh mpv`. Output: artifacts/full-<abi>.jar, checksums.txt.

cd "$( dirname "${BASH_SOURCE[0]}" )"
. ./include/depinfo.sh
. ./include/path.sh

v_mkhelper=42054e5d479f39ccbb0ae604862e2bcaf59b74c2
helper=deps/media-kit-android-helper
if [ ! -d $helper ]; then
	git clone --quiet https://github.com/media-kit/media-kit-android-helper.git $helper
	git -C $helper checkout --quiet $v_mkhelper
fi
helper_src=$helper/app/src/main/cpp/native-lib.cpp

apilvl=${MPV_API_LEVEL:-26}
rm -rf artifacts stage
mkdir -p artifacts stage

found=0
for dir in ../libmpv/src/main/jniLibs/*/; do
	abi=$(basename "$dir")
	[ -e "$dir/libmpv.so" ] || continue
	case $abi in
		armeabi-v7a) cc=armv7a-linux-androideabi$apilvl-clang++ ;;
		arm64-v8a) cc=aarch64-linux-android$apilvl-clang++ ;;
		x86) cc=i686-linux-android$apilvl-clang++ ;;
		x86_64) cc=x86_64-linux-android$apilvl-clang++ ;;
		*) echo "Unknown ABI $abi"; exit 1 ;;
	esac
	found=1
	out=stage/lib/$abi
	mkdir -p $out
	# jniLibs holds symlinks into prefix/; some (libpostproc) may dangle.
	for so in "$dir"*.so; do
		[ -e "$so" ] && cp -L "$so" $out/
	done
	# What media-kit's CMakeLists does, without Gradle: the C++ runtime
	# linked in statically, as Android Studio's default c++_static.
	$cc -shared -fPIC -O2 -static-libstdc++ \
		-Wl,-z,max-page-size=16384 \
		$helper_src -llog -landroid -o $out/libmediakitandroidhelper.so
	llvm-strip --strip-unneeded $out/*.so
	# Every library libmpv.so needs must be in the jar or in the system.
	for lib in $(llvm-readelf -d $out/libmpv.so | sed -n 's/.*Shared library: \[\(.*\)\]/\1/p'); do
		case $lib in
			libc.so|libm.so|libdl.so|libz.so|liblog.so|libandroid.so|libEGL.so|libGLESv2.so|libGLESv3.so|libOpenSLES.so|libmediandk.so|libaaudio.so) ;;
			*) [ -e $out/$lib ] || { echo "libmpv.so needs $lib, which is not in the $abi jar"; exit 1; } ;;
		esac
	done
	(cd stage && zip -q -r -X ../artifacts/full-$abi.jar lib/$abi)
	ls -l $out
done
[ $found -eq 1 ] || { echo "Nothing built: run ./build.sh mpv first"; exit 1; }

cd artifacts
if hash md5sum 2>/dev/null; then
	{ md5sum *.jar; sha256sum *.jar; } | tee checksums.txt
else
	{ md5 -r *.jar; shasum -a 256 *.jar; } | tee checksums.txt
fi
