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
#                           C o n f i g   U n l i n k
# ============================================================================ #

# Unlinks config symlinks in $HOME - the inverse of link.sh

set -euo pipefail
[ -n "${DEBUG:-}" ] && set -x
srcdir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

conf_files=()
while IFS= read -r line; do
    conf_files+=("$line")
done < <(
    sed 's/^#.*//; /^[[:space:]]*$/d' "$srcdir/files.txt"
)

if grep -q Darwin <(uname -s); then
    readlink(){
        command greadlink "$@"
    }
fi

HOME="${HOME:-$(cd && pwd)}"
configdir="$(readlink -f "$srcdir/..")"

# resolve both live and dangling symlinks. -m canonicalizes missing path
# components too, which lets us safely remove links to deleted repo files.
canonicalize(){
    readlink -m "$1"
}

unlink_config(){
    local dest_rel="$1"
    local source_rel="${2:-$1}"
    local sourcepath="$configdir/$source_rel"
    local destpath="$HOME/$dest_rel"
    local linktarget
    local resolvedtarget
    local canonical_source

    [ -L "$destpath" ] || return 0

    linktarget="$(readlink "$destpath")"
    if [[ "$linktarget" = /* ]]; then
        resolvedtarget="$linktarget"
    else
        resolvedtarget="$(dirname "$destpath")/$linktarget"
    fi

    canonical_source="$(canonicalize "$sourcepath")"
    resolvedtarget="$(canonicalize "$resolvedtarget")"
    if [ "$resolvedtarget" = "$canonical_source" ]; then
        rm -fv -- "$destpath"
    else
        echo "Keeping unrelated symlink: $destpath -> $linktarget"
    fi
}

echo "Removing symlinks to dot files in HOME directory: $HOME"
echo

for filename in "${conf_files[@]}"; do
    if [[ "$filename" =~ \* ]]; then
        for expanded_filename in "$configdir"/$filename; do
            if [[ "$expanded_filename" =~ \* ]]; then
                echo "WARNING: failed to expand glob: $configdir/$filename" >&2
                continue
            fi
            unlink_config "${expanded_filename#"$configdir"/}"
        done
    else
        unlink_config "$filename"
    fi
done

unlink_config .gitignore_global .gitignore
# unlink my personal .gitconfig.local which is only dropped in by link.sh under this same condition
if [[ "${USER:-}" =~ ^(hari|harisekhon|hsekhon)$ ]]; then
    unlink_config .gitconfig.local
fi
