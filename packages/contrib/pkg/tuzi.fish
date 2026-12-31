complete -c tuzi -f
complete -c tuzi -a "(ls /usr/lib/tuzi-contrib/ 2>/dev/null; command -q pac; and echo pac; command -q pacr; and echo pacr)"
