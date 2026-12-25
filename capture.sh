#!/usr/bin/env bash
set -euo pipefail

serial=$(jq -er .Device "$RUNNER_TEMP/focus-device/device.json")
package=com.microsoft.maui.sandbox
remote_video=/sdcard/shell-focus.mp4
device() { adb -s "$serial" "$@"; }

device install "$(cat "$RUNNER_TEMP/apk-path.txt")"
component=$(device shell cmd package resolve-activity --brief "$package" | tail -1 | tr -d '\r')
[[ "$component" == "$package/"* ]]
device shell am start -W -S -n "$component" --ez label_only false
sleep 4

device shell screenrecord --time-limit 30 "$remote_video" &
recording=$!
sleep 2
for step in 1 2 3; do
  device shell input keyevent KEYCODE_TAB
  sleep 1
  device shell uiautomator dump /sdcard/shell-focus.xml
  device pull /sdcard/shell-focus.xml "$RUNNER_TEMP/focus-button-$step.xml"
done
device shell input keycombination KEYCODE_SHIFT_LEFT KEYCODE_TAB
sleep 2
device shell am start -W -S -n "$component" --ez label_only true
sleep 4
device shell input keyevent KEYCODE_TAB
sleep 1
device shell input keyevent KEYCODE_TAB
device shell uiautomator dump /sdcard/shell-focus.xml
device pull /sdcard/shell-focus.xml "$RUNNER_TEMP/focus-toolbar.xml"
device shell input keycombination KEYCODE_SHIFT_LEFT KEYCODE_TAB

wait "$recording"
device pull "$remote_video" "$RUNNER_TEMP/shell-focus.mp4"
ffprobe -v error -select_streams v:0 -show_entries stream=codec_name,duration -of json \
  "$RUNNER_TEMP/shell-focus.mp4" | jq -e '.streams[0] | .codec_name == "h264" and (.duration | tonumber) >= 25'
