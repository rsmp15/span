#!/usr/bin/env bash
set -euo pipefail
mkdir -p /tmp/span-grpc-sdk
SDK="${ANDROID_SDK_ROOT:-$ANDROID_HOME}/emulator/lib"
GRPC_INCLUDE="$(python -c 'import pathlib,grpc_tools;print(pathlib.Path(grpc_tools.__file__).parent/"_proto")')"
if [ -f "$SDK/emulator_controller.proto" ]; then
  python -m grpc_tools.protoc -I "$SDK" -I "$GRPC_INCLUDE" --python_out=/tmp/span-grpc-sdk --grpc_python_out=/tmp/span-grpc-sdk "$SDK/emulator_controller.proto" || true
fi
export PYTHONPATH="/tmp/span-grpc-sdk:${PYTHONPATH:-}"
apk="$(find benchmark-apk -type f -name '*.apk' -print)"
test -f "$apk"
adb install -r "$apk"
python motion-parity/reference/benchmark_android.py
