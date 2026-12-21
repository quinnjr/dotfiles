# Shared Nord fzf look for herdr popups. Sourced, not executed.
export FZF_DEFAULT_OPTS="--height=100% --layout=reverse --border=none --info=inline-right \
--prompt='❯ ' --pointer='▌' --marker='▏' --separator='─' --scrollbar='│' \
--preview-window='right,60%,border-left' \
--color=bg+:#2e3440,bg:#242933,spinner:#88c0d0,hl:#88c0d0,fg:#d8dee9,header:#616e88 \
--color=info:#81a1c1,pointer:#88c0d0,marker:#a3be8c,fg+:#eceff4,prompt:#88c0d0,hl+:#8fbcbb \
--color=border:#3b4252,preview-bg:#1f232b,gutter:#242933 ${FZF_DEFAULT_OPTS:-}"
