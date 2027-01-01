#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")"
mkdir -p out/tests
python3 ../Art/unpack.py
python3 bake.py
if [[ -n "${ECJ:-}" ]]; then
  java -jar "$ECJ" -8 -proc:none -encoding UTF-8 -d out/tests Game.java Metro.java Journey.java Market.java Effects.java Quarter.java Performance.java Frame.java Story.java tests/GameTest.java
else
  javac --release 8 -encoding UTF-8 -d out/tests Game.java Metro.java Journey.java Market.java Effects.java Quarter.java Performance.java Frame.java Story.java tests/GameTest.java
fi
java -Xmx32m -cp out/tests vn.phoho.lite.GameTest
