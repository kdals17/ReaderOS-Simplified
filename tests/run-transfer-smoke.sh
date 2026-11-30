#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
JDK="${JAVA_HOME:-$HOME/Applications/android-studio/jbr}"
mkdir -p build/test-classes
"$JDK/bin/javac" -d build/test-classes tests/android/util/Log.java \
    src/com/readeros/simple/SendBooksServer.java tests/com/readeros/simple/TransferSmoke.java
"$JDK/bin/java" -cp build/test-classes com.readeros.simple.TransferSmoke
