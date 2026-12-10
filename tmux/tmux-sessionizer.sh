#!/usr/bin/env bash

# Function to switch to an existing session or attach if not in tmux
switch_to() {
    if [[ -z $TMUX ]]; then
        tmux attach-session -t "=$1"
    else
        tmux switch-client -t "=$1"
    fi
}

# Source the project startup file, falling back to the home default.
hydrate() {
    local startup="$2/.tmux-sessionizer"
    if [[ ! -f $startup ]]; then
        startup="$HOME/.tmux-sessionizer"
    fi
    if [[ -f $startup ]]; then
        local command
        printf -v command 'source %q' "$startup"
        tmux send-keys -t "$1:" -l "$command" &&
            tmux send-keys -t "$1:" Enter
    fi
}

# If a directory argument is passed, use it; otherwise, select with fzf
if [[ $# -eq 1 ]]; then
    selected=$1
    [[ $selected = /* ]] || selected="$PWD/$selected"
else
    selected=$(find ~/ ~/Personal ~/TUD ~/Documents ~/Downloads -mindepth 0 -maxdepth 3 \
        \( -name Library -o -path "$HOME/Music" -o -path "$HOME/Pictures" \) -prune -o \
        -type d ! -path "*/node_modules*" -print |
        fzf --layout=reverse --border=rounded --border-label=' tmux sessioniser ' \
            --prompt='Directory> ' --highlight-line)
fi

# Exit if no directory was selected
if [[ -z $selected ]]; then
    exit 0
fi

if [[ ! -d $selected ]]; then
    printf 'Not a directory: %s\n' "$selected" >&2
    exit 1
fi

# tmux reserves dots and colons in session targets.
selected_name=$(basename -- "$selected" | tr '.:' '__')

if ! tmux has-session -t "=$selected_name" 2>/dev/null; then
    session_id=$(tmux new-session -dP -F '#{session_id}' -s "$selected_name" -c "$selected") || exit
    hydrate "$session_id" "$selected" || exit
fi

switch_to "$selected_name"
