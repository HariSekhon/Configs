#!/usr/bin/env bash
#  vim:ts=4:sts=4:sw=4:et
#
#  Author: Hari Sekhon
#  Date: 2019-09-18 23:21:50 +0100 (Wed, 18 Sep 2019)
#
#  https://github.com/HariSekhon/Configs
#
#  License: see accompanying Hari Sekhon LICENSE file
#
#  If you're using my code you're welcome to connect with me on LinkedIn
#  and optionally send me feedback
#
#  https://www.linkedin.com/in/HariSekhon
#

# Checks if .bashrc and .bash_profile are sourced, otherwise injects source lines in to the $HOME directory equivalents

set -euo pipefail
[ -n "${DEBUG:-}" ] && set -x
srcdir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

conf_files=()
while IFS= read -r line; do
    conf_files+=("$line")
done < <(
    sed 's/^#.*//; /^[[:space:]]*$/d' "$srcdir/files.txt"
)

# unreliable that HOME is set, ensure shell evaluates to the right thing before we use it
[ -n "${HOME:-}" ] || HOME=~

echo "removing symlinks to dot files in \$HOME directory: $HOME"
echo

for filename in "${conf_files[@]}" .gitignore_global; do
    filename="${filename#configs}"
    filename="${filename#/}"
    if [ -L ~/"$filename" ]; then
        rm -fv -- ~/"$filename" || :
    fi
done

echo
