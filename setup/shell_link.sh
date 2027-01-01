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
#[ -n "${HOME:-}" ] || HOME=~
HOME="${HOME:-$(cd && pwd)}"

if grep -q Darwin <(uname -s); then
    readlink(){
        command greadlink "$@"
    }
fi

configdir="$(readlink -f "$srcdir/..")"

echo
echo "Symlinking dot files to \$HOME directory: $HOME"
echo

opts=""
if [ -n "${FORCE:-}" ]; then
    opts="-f"
fi

fix_link(){
    local path="$1"
    local target="$2"

    if [ -L "$path" ]; then
        local current
        current="$(readlink "$path")"

        if [ ! -e "$path" ] || [ "$current" != "$target" ]; then
            echo "WARNING: Removing stale symlink: $path"
            rm -f -- "$path"
        fi
    fi
}

#find_file(){
#    local filename="$1"
#    if [ -e "$filename" ]; then
#        echo "$filename"
#    else
#        root_filename="$configdir/$filename"
#        if [ -e "$root_filename" ]; then
#            echo "$root_filename"
#        else
#            echo "ERROR: cannot find source for $filename" >&2
#            exit 1
#        fi
#    fi
#}

if grep -q Darwin <(uname -s); then
    readlink(){
        command greadlink "$@"
    }
    export -f readlink
fi

symlink(){
    local path="$1"
    if [[ "$path" =~ / ]]; then
        filename="${path##*/}"
        configdir="${path%/*}"
        destdir="${configdir##/}"
        destdir="${destdir%%/}"
        sourcepath="$configdir${configdir+/$configdir}/$filename"  # if dirname, insert /dirname in middle
        destpath="$HOME${destdir+/"$destdir"/}"               # if dirname, append /dirname to dest
        # remove double slashes to clean the path
        sourcepath="${sourcepath/\/\//\/}"
        destpath="${destpath/\/\//\/}"
        destpath="${destpath%%/}"
        mkdir -pv "$destpath"
        sourcepath="$(readlink -f "$sourcepath")"
        fix_link "$destpath/$filename" "$sourcepath"
        # want opt expansion
        # shellcheck disable=SC2086
        ln -sv $opts -- "$sourcepath" "$destpath" || :
    else
        fix_link "$HOME/$filename" "$configdir/$filename"
        # want opt expansion
        # shellcheck disable=SC2086
        ln -sv $opts -- "$configdir/$filename" "$HOME/" || :
        # if we link .vimrc then run the vundle install and get plugins to prevent vim errors every startup
        if [ "$filename" = .vimrc ]; then
            "$configdir/../install/install_vundle.sh" || :
        fi
    fi
}

 for filename in "${conf_files[@]}"; do
     if [[ "$filename" =~ \* ]]; then
         for expanded_filename in "$configdir"/$filename; do
            if [[ "$expanded_filename" =~ \* ]]; then
                echo "ERROR: failed to expand glob: $configdir/$filename"
                exit 1
            fi
            # shellcheck disable=SC2295
            expanded_filename="${expanded_filename#$configdir/}"
            symlink "$expanded_filename"
         done
     else
         symlink "$filename"
     fi
 done

fix_link "$HOME/.gitignore_global" "$configdir/.gitignore"
# want opt expansion
# shellcheck disable=SC2086
ln -sv $opts -- "$configdir/.gitignore" "$HOME/.gitignore_global" || :

# drop my personal Git username and email local file in this repo into home dir
if [[ "${USER:-}" =~ ^hari$|harisekhon|hsekhon ]]; then
    fix_link "$HOME/.gitconfig.local" "$configdir/.gitconfig.local"
    ln -sv -- "$configdir/.gitconfig.local" "$HOME/" || :
fi
