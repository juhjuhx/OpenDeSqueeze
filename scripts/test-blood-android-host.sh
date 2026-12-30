#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
javac -d "$tmp" \
  blood-core/bridge/android/Geometry.java \
  app/src/main/java/io/opendesqueeze/core/CodecPolicy.java \
  app/src/main/java/io/opendesqueeze/core/DesqueezeMath.java \
  app/src/main/java/io/opendesqueeze/model/ExportSettings.java \
  app/src/main/java/io/opendesqueeze/blood/BloodHostProtocol.java \
  app/src/testHost/java/io/opendesqueeze/blood/BloodHostProtocolTest.java
java -cp "$tmp" io.opendesqueeze.blood.BloodHostProtocolTest
cc -std=c17 -Wall -Wextra -Werror -I app/src/bloodUi/native app/src/testHost/c/pixel_alpha_test.c -o "$tmp/pixel-alpha"
"$tmp/pixel-alpha"
