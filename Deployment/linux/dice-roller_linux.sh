#!/bin/sh
printf '\033c\033]0;%s\a' Dice Roller
base_path="$(dirname "$(realpath "$0")")"
"$base_path/dice-roller_linux.x86_64" "$@"
