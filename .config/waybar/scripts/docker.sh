#!/usr/bin/env bash

containers_output=$(docker ps --format '{{.Names}}' 2>/dev/null) || containers_output=""

if [[ -z "$containers_output" ]]; then
    printf '{"text":"","tooltip":""}\n'
    exit 0
fi

mapfile -t containers <<< "$containers_output"
count=${#containers[@]}
tooltip=$(printf '%s\n' "${containers[@]}")

jq -cn \
    --arg text "🐳 $count" \
    --arg tooltip "$tooltip" \
    '{text: $text, tooltip: $tooltip}'
