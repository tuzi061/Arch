if status is-interactive
    # Commands to run in interactive sessions can go here
end
set fish_greeting ""
fish_add_path ~/.local/bin
starship init fish | source
zoxide init fish --cmd cd | source

function y
	set tmp (mktemp -t "yazi-cwd.XXXXXX")
	yazi $argv --cwd-file="$tmp"
	if read -z cwd < "$tmp"; and [ -n "$cwd" ]; and [ "$cwd" != "$PWD" ]
		builtin cd -- "$cwd"
	end
	rm -f -- "$tmp"
end

function cat --wraps bat
	command bat --theme="base16" $argv
end

function ls --wraps eza
	command eza --icons=auto $argv
end

function lt --wraps eza
	command eza --icons=auto --tree $argv
end

function la --wraps eza
	command eza -la --icons=auto $argv
end
# fa运行fastfetch
abbr fa fastfetch
abbr reboot 'systemctl reboot'
function sl 
	command sl | lolcat	
end
function 滚
	sysup 
end
# >>> if wallpaper
function raw
	command ~/.local/bin/random-anime-wallpaper-noctalia $argv
end
# <<< end
