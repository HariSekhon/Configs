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

# ============================================================================ #
#                             C o n f i g   L i n k
# ============================================================================ #

# Links config files list in setup/files.txt to $HOME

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
    local current
    local canonical_current

    if [ -L "$path" ]; then
        current="$(readlink "$path")"
        canonical_current="$(readlink -f "$path" 2>/dev/null || :)"
        if [ "$canonical_current" = "$target" ]; then
            return 0
        fi
        echo "WARNING: Replacing symlink with noncanonical target: $path -> $current"
        rm -f -- "$path"
    fi
    return 1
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

link_config(){
    local dest_rel="$1"
    local source_rel="${2:-$1}"
    local sourcepath="$configdir/$source_rel"
    local destpath="$HOME/$dest_rel"
    local destdir

    if [ ! -e "$sourcepath" ]; then
        echo "WARNING: Config source does not exist, skipping: $sourcepath" >&2
        return 0
    fi

    destdir="$(dirname "$destpath")"
    mkdir -p "$destdir"
    sourcepath="$(readlink -f "$sourcepath")"
    if fix_link "$destpath" "$sourcepath"; then
        echo "Symlink already correct: $destpath -> $sourcepath"
        return 0
    fi
    # want opt expansion
    # shellcheck disable=SC2086
    ln -sv $opts -- "$sourcepath" "$destpath" || :

    # if we link .vimrc then run the vundle install and get plugins to prevent vim errors every startup
    if [ "$dest_rel" = .vimrc ]; then
        install_vundle="$configdir/../bash-tools/install/install_vundle.sh"
        if [ -x "$install_vundle" ]; then
            "$install_vundle" || :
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
            link_config "$expanded_filename"
         done
     else
         link_config "$filename"
     fi
 done

link_config .gitignore_global .gitignore

# drop my personal Git username and email local file in this repo into home dir
if [[ "${USER:-}" =~ ^hari$|harisekhon|hsekhon ]]; then
    link_config .gitconfig.local
fi
