# Netrunner starship prompt, rendered from the active theme's colors.toml.
#
# THIS FILE IS THE TEMPLATE. Omarchy renders it to
#   ~/.local/state/omarchy/current/theme/starship.toml
# on every `omarchy theme set`, substituting every {{ key }} below. Edit this
# file, then re-apply the theme; editing the rendered copy is pointless, it is
# overwritten on the next theme switch.
#
# Nothing here is a colour. Every value is a role name resolved from whichever
# theme is active, so the prompt follows `omarchy theme set <other>` instead of
# staying crimson on a theme that is not.
#
# The chip is closed with U+E0BA and U+E0BC, the Powerline triangles that cut
# the corner at 45 degrees -- the prompt's echo of ChamferBox.qml and of
# Hyprland's decoration:rounding_power = 1.0. Both glyphs sit in the Unicode
# private use area, and a badly configured editor will silently turn them into
# an empty string, leaving `[](fg:...)` with nothing between the brackets. That
# is still valid TOML and starship reports no error -- if your chip comes out
# square, that is what happened.
#
# Colour roles:
#   bright_yellow  the repository root -- the one thing worth finding at a glance
#   cyan           the branch, and the cursor at rest
#   bright_red     the cursor after a non-zero exit
#   yellow         a git state that wants a look
#
# The accent ({{ accent }}) is chrome only. On this theme it lands at 3.29:1
# against the background, so running text sits on {{ selection_foreground }}, a
# lighter tint of the same family. Keep that split if you edit this.

add_newline = true
command_timeout = 200

format = """
[](fg:{{ selection }})\
$directory\
[](fg:{{ selection }})\
$git_branch\
$git_status\
$line_break\
$character"""

[directory]
truncation_length = 2
truncation_symbol = "…/"
style = "fg:{{ selection_foreground }} bg:{{ selection }}"
format = "[ ]($style)[$path]($style)[$read_only]($read_only_style)[ ]($style)"
repo_root_style = "bold fg:{{ bright_yellow }} bg:{{ selection }}"
repo_root_format = "[ ]($style)[$repo_root]($repo_root_style)[$path]($style)[$read_only]($read_only_style)[ ]($style)"
read_only = " 󰌾"
read_only_style = "fg:{{ bright_red }} bg:{{ selection }}"

[git_branch]
symbol = " "
format = "[ $symbol$branch]($style)"
style = "italic fg:{{ cyan }}"

[git_status]
# The separating space is carried by each symbol rather than by the format
# string: put it in the format and a clean tree leaves a dead space at the end
# of the line. up_to_date is empty on purpose -- silence means nothing to
# report, which keeps yellow for what actually wants a look.
format = "[$all_status]($style)"
style = "fg:{{ yellow }}"
ahead      = " ⇡${count}"
behind     = " ⇣${count}"
diverged   = " ⇕⇡${ahead_count}⇣${behind_count}"
conflicted = " "
untracked  = " ?"
modified   = " "
up_to_date = ""
stashed    = ""
staged     = ""
renamed    = ""
deleted    = ""

[character]
success_symbol = "[❯](bold fg:{{ cyan }})"
error_symbol = "[❯](bold fg:{{ bright_red }})"
vimcmd_symbol = "[❮](bold fg:{{ yellow }})"
