# Read by every zsh, including non-interactive `zsh -c …` — which is how tmux
# runs a command in a new window (e.g. tools that launch `claude` there).
# Those shells never read .zshrc, so mise is never activated and PATH stays
# /usr/bin-only: mise-managed tools (ruby, ruby-lsp, node…) are invisible.
#
# Shims resolve the tool version per directory at exec time, so this is enough
# for non-interactive use. Interactive shells still run the full `mise activate`
# from .zshrc, which puts the real install dirs ahead of the shims.
typeset -U path
[[ -d "$HOME/.local/share/mise/shims" ]] && path=("$HOME/.local/share/mise/shims" $path)
