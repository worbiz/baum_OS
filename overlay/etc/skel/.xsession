#!/bin/sh

choice=$(xmessage -center -print -default fluxbox -buttons fluxbox,openbox,i3 \
	"Window Manager waehlen")

case "$choice" in
fluxbox | openbox | i3) exec "$choice" ;;
*) exec fluxbox ;;
esac
