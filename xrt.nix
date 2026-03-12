{ lib, stdenv, fetchurl, autoPatchelfHook, dpkg, util-linux }:

let
  libxrt2 = fetchurl {
    url = "http://ftp.us.debian.org/debian/pool/main/x/xrt/libxrt2_2.21.75-2_amd64.deb";
    hash = "sha256-GQxfQLL28t/qSOA9DlRnRka65GMB+uoQiu2HbE652e8=";
  };
  libxrt-npu2 = fetchurl {
    url = "http://ftp.us.debian.org/debian/pool/main/x/xrt/libxrt-npu2_2.21.75-2_amd64.deb";
    hash = "sha256-qwIThgWPOmaEoRU/ONbAgo6PDdNMXkmmHZ1rKRxZNy8=";
  };
in

stdenv.mkDerivation {
  pname = "xrt-libs";
  version = "2.21.75";

  srcs = [ libxrt2 libxrt-npu2 ];
  sourceRoot = ".";

  nativeBuildInputs = [ autoPatchelfHook dpkg ];
  buildInputs = [ stdenv.cc.cc.lib util-linux.lib ];

  # libxrt_trace.so wants libprotobuf.so.32 (protobuf 3.21) but nixpkgs has .33;
  # trace is an optional profiling plugin, not needed for NPU inference.
  autoPatchelfIgnoreMissingDeps = [ "libprotobuf.so.32" ];

  unpackPhase = ''
    for s in $srcs; do
      dpkg-deb -x "$s" .
    done
  '';

  installPhase = ''
    mkdir -p $out/lib
    cp -a usr/lib/x86_64-linux-gnu/*.so* $out/lib/
    if [ -d usr/lib/x86_64-linux-gnu/xrt ]; then
      cp -a usr/lib/x86_64-linux-gnu/xrt $out/lib/
    fi

    # XRT's internal loader looks for libs at $AMD_NPU_SDK_PATH/lib/x86_64-linux-gnu/
    # Create Debian multiarch compat symlinks alongside the flat lib/ layout.
    mkdir -p $out/lib/x86_64-linux-gnu
    for f in $out/lib/*.so*; do
      ln -s "../$(basename $f)" "$out/lib/x86_64-linux-gnu/$(basename $f)"
    done
  '';

  meta = {
    description = "Xilinx Runtime (XRT) userspace libraries for AMD NPU";
    homepage = "https://github.com/Xilinx/XRT";
    license = lib.licenses.asl20;
    platforms = [ "x86_64-linux" ];
  };
}
