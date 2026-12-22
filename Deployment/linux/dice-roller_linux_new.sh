#!/bin/sh
printf '\033c\033]0;%s\a' Dice Roller
base_path="$(dirname "$(realpath "$0")")"
"$base_path/dice-roller_linux_new.x86_64" "$@"
