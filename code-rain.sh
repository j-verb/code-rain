#!/usr/bin/env bash
# Code Rain v5 — a continuously scrolling, green-on-black code display.
# Source files in samples/ are read as text, never executed.
set -u

delay=""
mode=scroll
once=0
fullscreen=0
direction=up
font_size=""

usage() {
    printf '%s\n' \
        'Usage: code-rain.sh [--type] [--delay SECONDS] [--direction up|down] [--once] [--fullscreen] [--font-size POINTS]' \
        '  --type        Type code character by character' \
        '  --delay       Seconds per line (scroll: 0.075) or character (type: 0.02)' \
        '  --direction   Scroll up or down (default: up)' \
        '  --once        Display one pass, then exit' \
        '  --fullscreen  Open a full-screen Alacritty window' \
        '  --font-size   Set Alacritty font size in points (with --fullscreen)' \
        '  --version     Show the program version' \
        '  --help        Show this help' \
        'Keys: Up/Down = direction, +/- = speed, Space = pause, Q = quit.' \
        'Alacritty: Ctrl+Plus / Ctrl+Minus = change font size.'
}

while (( $# )); do
    case "$1" in
        --delay)
            if (( $# < 2 )) || [[ ! $2 =~ ^[0-9]+([.][0-9]+)?$ ]]; then
                printf 'Error: --delay requires a nonnegative number.\n' >&2
                exit 2
            fi
            delay=$2
            shift 2
            ;;
        --type) mode=type; shift ;;
        --mode)
            if (( $# < 2 )) || [[ $2 != scroll && $2 != type ]]; then
                printf 'Error: --mode must be scroll or type.\n' >&2
                exit 2
            fi
            mode=$2
            shift 2
            ;;
        --direction)
            if (( $# < 2 )) || [[ $2 != up && $2 != down ]]; then
                printf 'Error: --direction must be up or down.\n' >&2
                exit 2
            fi
            direction=$2
            shift 2
            ;;
        --font-size)
            if (( $# < 2 )) || [[ ! $2 =~ ^[0-9]+([.][0-9]+)?$ ]] ||
                ! awk -v n="$2" 'BEGIN { exit !(n >= 4 && n <= 100) }'; then
                printf 'Error: --font-size must be between 4 and 100 points.\n' >&2
                exit 2
            fi
            font_size=$2
            shift 2
            ;;
        --once) once=1; shift ;;
        --fullscreen) fullscreen=1; shift ;;
        --version|-V) printf "Code Rain v5\n"; exit 0 ;;
        --help|-h) usage; exit 0 ;;
        *) printf 'Unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
    esac
done

if [[ -z $delay ]]; then
    if [[ $mode == type ]]; then delay=0.02; else delay=0.075; fi
fi

if [[ -n $font_size ]] && (( ! fullscreen )); then
    printf 'Use --font-size with --fullscreen, or change your terminal font directly.\n' >&2
    exit 2
fi

if (( fullscreen )); then
    if ! command -v alacritty >/dev/null 2>&1; then
        printf 'Alacritty is not installed. Run without --fullscreen.\n' >&2
        exit 1
    fi
    script=$(readlink -f -- "${BASH_SOURCE[0]}") || exit 1
    args=(--delay "$delay" --direction "$direction" --mode "$mode")
    (( once )) && args+=(--once)
    font_options=()
    if [[ -n $font_size ]]; then
        font_options=(--option "font.size=$font_size")
    fi
    exec alacritty \
        "${font_options[@]}" \
        --option 'window.startup_mode="Fullscreen"' \
        --option 'font.normal.family="JetBrainsMono Nerd Font"' \
        --option 'colors.primary.background="#000000"' \
        --option 'colors.primary.foreground="#00FF41"' \
        --option 'window.padding.x=0' \
        --option 'window.padding.y=0' \
        -e bash "$script" "${args[@]}"
fi

if [[ ! -t 1 ]] && (( ! once )); then
    printf 'Output is not a terminal. Use --once to redirect the code.\n' >&2
    exit 1
fi

# Resolve the sample directory relative to this script, not the shell's
# working directory. This also works when launched through a symlink.
script_path=$(readlink -f -- "${BASH_SOURCE[0]}") || exit 1
sample_dir="${script_path%/*}/samples"

# Only source-code extensions are included; HTML is intentionally excluded.
shopt -s nullglob
export LC_COLLATE=C

find_samples() {
    samples=()
    local path
    for path in "$sample_dir"/*; do
        case "$path" in
            *.c|*.cpp|*.cc|*.cxx|*.h|*.hpp|*.go|*.rs|*.sh|*.py|*.java)
                if [[ -f $path && -r $path && -s $path ]]; then
                    samples+=("$path")
                fi
                ;;
        esac
    done
    if (( ${#samples[@]} == 0 )); then
        printf 'No readable source files found in %s\n' "$sample_dir" >&2
        return 1
    fi
}

# Millisecond precision makes speed adjustments simple and predictable.
delay_ms=$(awk -v d="$delay" 'BEGIN {
    if (d < 0 || d > 60) exit 1
    printf "%d", d * 1000 + 0.5
}') || { printf 'Error: delay must be between 0 and 60 seconds.\n' >&2; exit 2; }

load_lines() {
    find_samples || return 1
    lines=()
    local sample line
    for sample in "${samples[@]}"; do
        while IFS= read -r line || [[ -n $line ]]; do
            line=${line%$'\r'}
            # Strip escape characters so sample text cannot send terminal commands.
            line=${line//$'\e'/}
            lines+=("$line")
        done < "$sample"
        lines+=("")
    done
    count=${#lines[@]}
}

load_lines || exit 1

# Redirected --once output remains normal, uncolored text.
if [[ ! -t 1 ]]; then
    for line in "${lines[@]}"; do
        printf '%s\n' "$line"
        if (( delay_ms > 0 )) && [[ $mode == scroll ]]; then
            printf -v interval '%d.%03d' "$((delay_ms/1000))" "$((delay_ms%1000))"
            sleep "$interval" || exit 1
        fi
    done
    exit 0
fi

exec {size_fd}>&1
saved_tty=""
cleanup() {
    printf '\033[0m\033[?7h\033[?25h\033[?1049l'
    if [[ -n $saved_tty ]]; then
        stty "$saved_tty" <&0
    fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP
trap 'resized=1' WINCH

interactive=0
if [[ -t 0 ]]; then
    saved_tty=$(stty -g <&0) || exit 1
    stty -echo -icanon min 1 time 0 <&0 || exit 1
    interactive=1
fi

# Alternate screen, no cursor, no wrapping, green on black.
printf '\033[?1049h\033[?6l\033[r\033[?25l\033[?7l\033[48;2;0;0;0m\033[38;2;0;255;65m\033[2J'
(( delay_ms < 1 )) && delay_ms=1
paused=0
resized=1
rows=0
cols=0
top=0
steps=0

# Typing mode uses logical line numbers so it can grow from an empty
# display and then scroll without reversing the text within each line.
type_cursor=0
type_min=0
type_max=0
type_chars=0
type_completed=0

type_index() {
    # Modulo must handle negative positions when scrolling down.
    index=$(( ($1 % count + count) % count ))
}

type_fit() {
    # Keep the active line on screen and recover history on enlargement.
    if [[ $direction == up ]]; then
        top=$((type_cursor-rows+1))
        if (( top < type_min )); then top=$type_min; fi
    else
        top=$((type_cursor))
        if (( top+rows-1 > type_max )); then top=$((type_max-rows+1)); fi
    fi
}

get_size() {
    local size new_rows new_cols
    # Inside $(...), fd 1 points at a pipe, not the terminal. Use the
    # preserved terminal descriptor to obtain the true rows and columns.
    if size=$(stty size <&"$size_fd" 2>/dev/null); then
        read -r new_rows new_cols <<< "$size"
        if [[ $new_rows =~ ^[0-9]+$ && $new_cols =~ ^[0-9]+$ ]] &&
           (( new_rows > 0 && new_cols > 0 )); then
            if (( rows != new_rows || cols != new_cols )); then
                rows=$new_rows
                cols=$new_cols
                resized=1
            fi
        fi
    fi
    # Only use fallback dimensions if the terminal has not reported any.
    (( rows > 0 )) || rows=24
    (( cols > 0 )) || cols=80
}

# Redraw one viewport. Moving the starting index by one keeps the code
# in normal top-to-bottom order even when the scroll direction is reversed.
render() {
    local row index frame="" fragment line logical
    for ((row=0; row<rows; row++)); do
        logical=$((top+row))
        if [[ $mode == type ]]; then
            line=""
            if (( logical >= type_min && logical <= type_max )); then
                type_index "$logical"
                line=${lines[index]}
                line=${line//$'\t'/    }
                if (( logical == type_cursor )); then
                    line=${line:0:type_chars}
                fi
            fi
        else
            index=$(((logical%count+count)%count))
            line=${lines[index]}
        fi
        # Keep normal indentation while preventing long lines from wrapping.
        line=${line//$'\t'/    }
        line=${line:0:cols}
        printf -v fragment '\033[%d;1H\033[2K%s' "$((row+1))" "$line"
        frame+=$fragment
    done
    printf '%s' "$frame"
}

advance_type() {
    local index full
    type_index "$type_cursor"
    full=${lines[index]}
    full=${full//$'\t'/    }

    # Type one character per tick; blank lines advance in one tick.
    if (( type_chars < ${#full} )); then
        ((type_chars+=1))
        return 0
    fi

    ((type_completed+=1))
    if (( once && type_completed >= count )); then return 1; fi

    # On a direction change, add the next line at the opposite end
    # of the existing text instead of overwriting the previous line.
    if [[ $direction == up ]]; then
        type_cursor=$((type_max+1))
        type_max=$type_cursor
    else
        type_cursor=$((type_min-1))
        type_min=$type_cursor
    fi
    type_chars=0
    # Refresh sample files after each complete pass.
    if (( type_completed % count == 0 )); then
        load_lines || exit 1
    fi
    type_fit
    return 0
}

handle_key() {
    local key=$1 suffix=""
    case "$key" in
        $'\e')
            # Recognize both common terminal arrow-key encodings.
            IFS= read -rsn1 -t 0.06 suffix || return 0
            if [[ $suffix == "[" || $suffix == "O" ]]; then
                IFS= read -rsn1 -t 0.06 suffix || return 0
                case "$suffix" in
                    A) direction=up ;;
                    B) direction=down ;;
                esac
            fi
            ;;
        '+'|'=') delay_ms=$((delay_ms*3/4)); ((delay_ms<1)) && delay_ms=1 ;;
        '-'|'_') delay_ms=$((delay_ms*4/3+1)); ((delay_ms>60000)) && delay_ms=60000 ;;
        ' ') paused=$((1-paused)) ;;
        q|Q) exit 0 ;;
    esac
    return 0
}

# Poll the actual terminal size at intervals no longer than 100 ms.
# This also detects font zoom and resize events when SIGWINCH is unavailable.
remaining=$delay_ms
while true; do
    get_size
    if (( resized )); then
        resized=0
        if [[ $mode == type ]]; then type_fit; fi
        printf '\033[2J'
        render
    fi

    slice=100
    if (( ! paused && remaining < slice )); then
        slice=$remaining
    fi
    (( slice < 1 )) && slice=1
    printf -v interval '%d.%03d' "$((slice/1000))" "$((slice%1000))"

    if (( interactive )); then
        if IFS= read -rsn1 -t "$interval" key; then
            handle_key "$key"
            remaining=$delay_ms
            continue
        fi
    else
        sleep "$interval" || exit 1
    fi

    (( resized || paused )) && continue
    (( remaining-=slice ))
    (( remaining > 0 )) && continue
    remaining=$delay_ms

    if [[ $mode == type ]]; then
        advance_type || break
        render
        continue
    fi

    if [[ $direction == up ]]; then
        top=$(((top+1)%count))
    else
        top=$(((top+count-1)%count))
    fi
    ((steps+=1))
    if (( once && steps >= count )); then
        break
    fi
    if (( steps % count == 0 )); then
        load_lines || exit 1
        top=$((top%count))
    fi
    render
done
