#!/usr/bin/env bash
if quickshell -c littleguy ipc call littleguy toggleMascot >/dev/null 2>&1; then
  exit 0
fi
exec quickshell -c littleguy -n -d
