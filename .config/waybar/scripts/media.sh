#!/usr/bin/env bash

MAX_PLAYERS=4
TRACK_LIMIT=48

# Font Awesome / Nerd Font icons.
PLAY_ICON=""
PAUSE_ICON=""

# Truncate by Unicode characters; jq is also used for Waybar's JSON output.
truncate_text() {
    jq -rn --arg value "$1" --argjson limit "$2" \
        '$value | if length > $limit then .[0:($limit - 1)] + "…" else . end'
}

status=$(playerctl status 2>/dev/null || true)

case "$status" in
    Playing)
        icon="$PAUSE_ICON"
        class="playing"
        ;;
    Paused)
        icon="$PLAY_ICON"
        class="paused"
        ;;
    *)
        icon="$PLAY_ICON"
        class="stopped"
        ;;
esac

artist=$(playerctl metadata artist 2>/dev/null || true)
title=$(playerctl metadata title 2>/dev/null || true)

if [[ -n "$artist" && -n "$title" ]]; then
    track="$artist — $title"
elif [[ -n "$title" ]]; then
    track="$title"
elif [[ -n "$artist" ]]; then
    track="$artist"
else
    track="Unknown track"
fi

if [[ -n "$status" ]]; then
    text="$icon  $track"
else
    text="No media"
fi

active_players=()
active_count=0

while IFS= read -r player; do
    [[ -n "$player" ]] || continue

    player_status=$(playerctl -p "$player" status 2>/dev/null || true)

    case "$player_status" in
        Playing)
            state_icon="$PLAY_ICON"
            ;;
        Paused)
            state_icon="$PAUSE_ICON"
            ;;
        *)
            continue
            ;;
    esac

    ((active_count += 1))

    # Replace instance IDs with readable names.
    case "${player,,}" in
        brave*)         player_name="Brave" ;;
        spotify*)       player_name="Spotify" ;;
        firefox*)       player_name="Firefox" ;;
        chromium*)      player_name="Chromium" ;;
        google-chrome*) player_name="Chrome" ;;
        *)
            player_name="${player%%.*}"
            player_name="${player_name^}"
            ;;
    esac

    player_artist=$(playerctl -p "$player" metadata artist 2>/dev/null || true)
    player_title=$(playerctl -p "$player" metadata title 2>/dev/null || true)

    if [[ -n "$player_artist" && -n "$player_title" ]]; then
        player_track="$player_artist — $player_title"
    elif [[ -n "$player_title" ]]; then
        player_track="$player_title"
    elif [[ -n "$player_artist" ]]; then
        player_track="$player_artist"
    else
        player_track="Unknown track"
    fi

    player_name=$(truncate_text "$player_name" 16)
    player_track=$(truncate_text "$player_track" "$TRACK_LIMIT")

    if ((active_count <= MAX_PLAYERS)); then
        active_players+=("$state_icon  $player_name — $player_track")
    fi
done < <(playerctl --list-all 2>/dev/null)

if ((${#active_players[@]})); then
    tooltip=$(printf '%s\n' "${active_players[@]}")

    if ((active_count > MAX_PLAYERS)); then
        tooltip+=$'\n'"… and $((active_count - MAX_PLAYERS)) more"
    fi
else
    tooltip="No playing or paused media"
fi

jq -cn \
    --arg text "$text" \
    --arg tooltip "$tooltip" \
    --arg class "$class" \
    '{text:$text, tooltip:$tooltip, class:$class}'
