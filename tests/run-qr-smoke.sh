#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
JDK="${JAVA_HOME:-$HOME/Applications/android-studio/jbr}"
ZXING=../aosp14/external/zxing/core/core.jar
mkdir -p build/test-classes
"$JDK/bin/javac" -cp "$ZXING" -d build/test-classes \
    src/com/readeros/simple/QrCodeV5.java tests/com/readeros/simple/QrSmoke.java
"$JDK/bin/java" -cp "build/test-classes:$ZXING" com.readeros.simple.QrSmoke
