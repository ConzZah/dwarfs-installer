#!/usr/bin/env sh

### /// dwarfs-installer.sh // ConzZah // 2026-12-27 04:15 ///

### simple dwarfs installer / updater ###

## check dependenices
deps="sha256sum grep curl tar rev tr"
missing_deps=""
for dep in $deps; do
! command -v "$dep" >/dev/null && \
missing_deps="$missing_deps $dep"
done

## check if we can access the internet
! ping -c 1 'github.com' >/dev/null 2>&1 && \
printf '\n%s\n\n' "--> ERROR: NO INTERNET CONNECTION, CAN'T CHECK FOR UPDATES" && exit 1


check_if_dwarfs_is_installed () {
installed_dwarfs="$(dwarfs| grep -o 'dwarfs (v.*\['| tr -d '(['| cut -d ' ' -f 2)"

## if $installed_dwarfs and $latest_tag are the same, notify the user and exit.
[ "$installed_dwarfs" = "$latest_tag" ] && \
printf '\n%s\n\n' "--> DWARFS IS INSTALLED, AND ON THE LATEST VERSION ($installed_dwarfs)" && exit 0
}


## if $missing_deps is nonzero, tell the user which are missing & exit
[ -n "$missing_deps" ] && printf '\n%s\n%s\n\n' "--> ERROR: THE FOLLOWING DEPENDENCIES ARE MISSING:" "$missing_deps" && exit 1

## get $arch
arch="$(uname -m)"

case $arch in
'arm'*) arch="arm" ;;
'i686'|'i586'|'i486') arch="i386" ;;
esac

## set $tmp and $bin (mostly because of termux)
bin="/usr/bin"
tmp="/tmp"
[ -n "$TERMUX__HOME" ] && {
bin="$PREFIX/bin"
tmp="$TMPDIR"
}

## get $latest_tag
latest_tag="$(curl -sL 'https://github.com/mhx/dwarfs/tags'| grep -m1 -o '/dwarfs/releases/tag.*"'| cut -d ' ' -f 1| tr '/' '"'| rev | cut -d '"' -f 2| rev)"

## check if the user already has dwarfs installed & which version it is
installed_dwarfs=""
command -v "dwarfs" >/dev/null && {
check_if_dwarfs_is_installed
}

## strip 'v' from $latest_tag
latest_rel="$(printf '%s' "$latest_tag"| tr -d 'v')"

## get $sha256_remote for $arch
sha256_remote="$(curl -sL "https://github.com/mhx/dwarfs/releases/tag/${latest_tag}"| grep -m1 ".*dwarfs-${latest_rel}-Linux-${arch}.tar.xz"| cut -d ' ' -f 1)"

## create tmpdir and download the latest release of dwarfs
mkdir -p "$tmp/dwarfsdl"
printf '\n%s\n\n' "--> DOWNLOADING: 'dwarfs-${latest_rel}-Linux-${arch}'"
curl -Lo "$tmp/dwarfsdl/dwarfs-${latest_rel}-Linux-${arch}.tar.xz" "https://github.com/mhx/dwarfs/releases/download/${latest_tag}/dwarfs-${latest_rel}-Linux-${arch}.tar.xz"

## get the $sha256_local and compare it with $sha256_remote
sha256_local="$(sha256sum < "$tmp/dwarfsdl/dwarfs-${latest_rel}-Linux-${arch}.tar.xz"| cut -d ' ' -f 1)"
[ "$sha256_local" != "$sha256_remote" ] && printf '\n%s\n' "--> ERROR SHA256SUMS DON'T MATCH" && {
rm -rf "$tmp/dwarfsdl/"
exit 1
}

## extract dwarfs
printf '\n%s\n' "--> EXTRACTING: 'dwarfs-${latest_rel}-Linux-${arch}.tar.xz'"
tar xf "$tmp/dwarfsdl/dwarfs-${latest_rel}-Linux-${arch}.tar.xz" -C "$tmp/dwarfsdl"
cd "$tmp/dwarfsdl/dwarfs-${latest_rel}-Linux-${arch}" || exit 1

## set $doso
doso=""
[ "$(id -u)" = "1000" ] && {
command -v "sudo" >/dev/null && doso="sudo"
[ -f "/etc/alpine-release" ] && \
command -v "doas" >/dev/null && doso="doas"
}

## install dwarfs
printf '\n%s\n' "--> INSTALLING: 'dwarfs-${latest_rel}-Linux-${arch}'"
[ -z "$TERMUX__HOME" ] && $doso install -m 755 'sbin/'* '/sbin'
$doso install -m 755 'bin/'* "$bin"
mkdir -p "$HOME/.local/share"
cp -r 'share/'* "$HOME/.local/share"

## verify that dwarfs has been installed
check_if_dwarfs_is_installed
