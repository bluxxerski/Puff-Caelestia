#!/bin/bash
set -u
name=$(hyprctl -j monitors | python -c 'import json,sys; print(next((m["name"] for m in json.load(sys.stdin) if m.get("focused")),""))' 2>/dev/null)
if qs -c mono-launcher ipc call launcher toggle "$name" >/dev/null 2>&1; then exit 0; fi
qs -c mono-launcher -n -d
for _ in {1..25}; do
  sleep .12
  if qs -c mono-launcher ipc call launcher toggle "$name" >/dev/null 2>&1; then exit 0; fi
done
# Preserve the original launcher if the new component couldn't start.
hyprctl dispatch 'global caelestia:launcher'
