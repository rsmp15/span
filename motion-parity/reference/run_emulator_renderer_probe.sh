#!/usr/bin/env bash
set -euo pipefail
out=motion-parity/evidence-emulator-renderer
mkdir -p "$out" generated-emulator-grpc
cp recapture-apk/provenance.json "$out/apk-provenance.json"
python -m pip freeze > "$out/actual-python-dependencies.txt"
proto="$ANDROID_HOME/emulator/lib/emulator_controller.proto"
test -f "$proto"
includes="$(python -c 'import pathlib,grpc_tools; print(pathlib.Path(grpc_tools.__file__).parent/"_proto")')"
python -m grpc_tools.protoc -I "$(dirname "$proto")" -I "$includes" --python_out=generated-emulator-grpc --grpc_python_out=generated-emulator-grpc "$proto"
adb install -r recapture-apk/reference.apk
bash motion-parity/reference/android-helper/install.sh
PYTHONPATH="$PWD/generated-emulator-grpc${PYTHONPATH:+:$PYTHONPATH}" SPAN_NATIVE_SDK_DUMP=1 SPAN_REFERENCE_OUT="$out" python motion-parity/reference/capture_emulator_renderer_probe.py
