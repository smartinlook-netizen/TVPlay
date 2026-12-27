#!/bin/bash
# Draw calls, triangles along both levels. usage: tools/perf_shot.sh [profile]
P=${1:-1}
run() { XDG_DATA_HOME=$(mktemp -d) timeout 80 xvfb-run -a -s "-screen 0 640x360x24" godot --path . --resolution 640x360 -s tools/perf.gd -- "res://scenes/levels/$1.tscn" "$P" "$2" 2>&1 | grep -E -A3 '^P[0-9]|SCRIPT|SHADER' | sed "s/^/$1 /"; }
run w1l1 0,-60,-102,-160 & run w2l1 0,-60,-110,-200 & wait
