#!/usr/bin/env bash

## Author  : Aditya Shakya (adi1090x)
## Github  : @adi1090x
#
## Applets : Brightness

# Import Current Theme
source "$HOME"/.config/rofi/applets/shared/theme.bash
theme="$type/$style"

# Brightness Info (try light, fallback to brightnessctl)
if command -v light &>/dev/null; then
    backlight="$(printf "%.0f\n" $(light -G 2>/dev/null || echo 50))"
    card="$(light -L 2>/dev/null | grep 'backlight' | head -n1 | cut -d'/' -f3 || echo 'auto')"
elif command -v brightnessctl &>/dev/null; then
    # brightnessctl returns current/max, e.g. "500/1000"
    current=$(brightnessctl -m -d $(brightnessctl -l | head -n1 | cut -d',' -f1) get 2>/dev/null | cut -d',' -f4 | tr -d '%')
    max=$(brightnessctl -m -d $(brightnessctl -l | head -n1 | cut -d',' -f1) max 2>/dev/null | cut -d',' -f4)
    backlight=$(printf "%.0f\n" $(echo "scale=0; $current * 100 / $max" | bc 2>/dev/null || echo 50))
    card=$(brightnessctl -l 2>/dev/null | head -n1 | cut -d',' -f1 | cut -d'/' -f3 || echo 'auto')
else
    backlight=50
    card="unknown"
fi

if [[ $backlight -ge 0 ]] && [[ $backlight -le 29 ]]; then
    level="Low"
elif [[ $backlight -ge 30 ]] && [[ $backlight -le 49 ]]; then
    level="Optimal"
elif [[ $backlight -ge 50 ]] && [[ $backlight -le 69 ]]; then
    level="High"
elif [[ $backlight -ge 70 ]] && [[ $backlight -le 100 ]]; then
    level="Peak"
fi

# Theme Elements
prompt="${backlight}%"
mesg="Device: ${card}, Level: $level"

if [[ "$theme" == *'type-1'* ]]; then
	list_col='1'
	list_row='4'
	win_width='400px'
elif [[ "$theme" == *'type-3'* ]]; then
	list_col='1'
	list_row='4'
	win_width='120px'
elif [[ "$theme" == *'type-5'* ]]; then
	list_col='1'
	list_row='4'
	win_width='425px'
elif [[ ( "$theme" == *'type-2'* ) || ( "$theme" == *'type-4'* ) ]]; then
	list_col='4'
	list_row='1'
	win_width='550px'
fi

# Options
layout=`cat ${theme} | grep 'USE_ICON' | cut -d'=' -f2`
if [[ "$layout" == 'NO' ]]; then
	option_1=" Increase"
	option_2=" Optimal"
	option_3=" Decrease"
	option_4=" Settings"
else
	option_1=""
	option_2=""
	option_3=""
	option_4=""
fi

# Rofi CMD
rofi_cmd() {
	rofi -theme-str "window {width: $win_width;}" \
		-theme-str "listview {columns: $list_col; lines: $list_row;}" \
		-theme-str 'textbox-prompt-colon {str: "";}' \
		-dmenu \
		-p "$prompt" \
		-mesg "$mesg" \
		-markup-rows \
		-theme ${theme}
}

# Pass variables to rofi dmenu
run_rofi() {
	echo -e "$option_1\n$option_2\n$option_3\n$option_4" | rofi_cmd
}

# Execute Command (try light, fallback to brightnessctl)
run_cmd() {
    if command -v light &>/dev/null; then
        _brightness_cmd() { light "$@"; }
    elif command -v brightnessctl &>/dev/null; then
        _brightness_cmd() { brightnessctl "$@"; }
    else
        notify-send -u critical "No brightness control found" "Install 'light' or 'brightnessctl'"
        return 1
    fi

	if [[ "$1" == '--opt1' ]]; then
		_brightness_cmd -A 5
	elif [[ "$1" == '--opt2' ]]; then
		_brightness_cmd -S 25%
	elif [[ "$1" == '--opt3' ]]; then
		_brightness_cmd -U 5%
	elif [[ "$1" == '--opt4' ]]; then
		xfce4-power-manager-settings
	fi
}

# Actions
chosen="$(run_rofi)"
case ${chosen} in
    $option_1)
		run_cmd --opt1
        ;;
    $option_2)
		run_cmd --opt2
        ;;
    $option_3)
		run_cmd --opt3
        ;;
    $option_4)
		run_cmd --opt4
        ;;
esac
