#!/bin/sh
#
# Get the version of the ROM image from git, for this repository and for all the
# sub-repos it is built from. Used by the Makefile, see "Version" in README.md
#
#	mkversion.sh state <file> <sub-repo>...
#		write the commits, tags and "+" flags to <file>, but only if something
#		has changed there. So make only builds a new image when it is needed.
#	mkversion.sh build <include file> <log file> <sub-repo>...
#		write the version string for the boot menu, and the build log
#
# The version is "[<tag> ]<commit>[+] <date>-<time>", with at most 31 characters.
# A "+" means that there are changes that are not committed.

LC_ALL=C
export LC_ALL

mode="$1"
out="$2"
shift 2

# Files that do not count as a change, as they are not part of the image, or are
# modified by the build itself (the build copies its own config to edit.asm).
# All other files that git knows count, and new files if they look like a source.
excludes() {
	case "$1" in
	.)		echo ":(exclude)spiimg :(exclude)spiimg.log :(exclude)*.md :(exclude)images" ;;
	cbm-edit-rom)	echo ":(exclude)edit.asm :(exclude)cpetrom.bin" ;;
	esac
}
SOURCES='\.(a65|i65|asm|s|inc|c|h|sh|cfgtpl)$'

# the file mode is ignored, as it is not reliable on shared folders
rgit() {
	dir="$1"
	shift
	git -C "$dir" -c core.fileMode=false -c core.quotePath=false "$@"
}

# list the modified files in a repo
changes() {
	(
	set -f		# the excludes are patterns for git, not for the shell
	rgit "$1" diff --name-only --no-renames HEAD -- . `excludes "$1"`
	rgit "$1" ls-files --others --exclude-standard -- . `excludes "$1"` \
		| grep -v '^build/' | grep -E "$SOURCES"
	) | sort -u
}

# set commit, tag, plus and files for a repo
getversion() {
	tag=""
	plus=""
	files=""
	# a sub-folder that is not a repo itself would give the version of its parent
	if test ! -e "$1/.git" || ! rgit "$1" rev-parse -q --verify HEAD >/dev/null; then
		echo "$0: cannot read the git version of '$1'" >&2
		commit="unknown"
		return
	fi
	if test "$1" = "."; then
		# a commit with only a new image is not a new version. Otherwise
		# the image would be outdated as soon as it is committed
		id=`rgit . log -1 --format=%H -- . ':(exclude)spiimg' ':(exclude)spiimg.log'`
	else
		id=`rgit "$1" rev-parse HEAD`
	fi
	commit=`rgit "$1" rev-parse --short=7 "$id"`
	tag=`rgit "$1" tag --points-at "$id" | head -n 1`
	files=`changes "$1"`
	test -z "$files" || plus="+"
}

# date and time of the last change in $files. Deleted files have none
lastchange() {
	echo "$files" | while IFS= read -r f; do
		test ! -e "$1/$f" || date -r "$1/$f" +%Y%m%d-%H%M
	done | sort | tail -n 1
}

case "$mode" in
state)
	for r in . "$@"; do
		getversion "$r"
		echo "$r $commit$plus $tag"
	done > "$out.new"
	if cmp -s "$out.new" "$out"; then
		rm -f "$out.new"
	else
		mv -f "$out.new" "$out"
	fi
	;;
build)
	log="$1"
	shift
	now=`date +%Y%m%d-%H%M`
	getversion .
	romcommit="$commit"
	romtag="$tag"
	romplus="$plus"

	{
	for r in . "$@"; do
		getversion "$r"
		name="$r"
		test "$r" != "." || name="(this repo)"
		changed=""
		if test -n "$plus"; then
			changed=`lastchange "$r"`
			changed="changed ${changed:-(files deleted)}"
		fi
		printf '%-18s %-9s %-26s %s\n' "$name" "$commit$plus" "${tag:--}" "$changed" \
			| sed -e 's/ *$//'
		test -z "$files" || echo "$files" | sed -e 's/^/    M /'
	done
	} > "$log.new"

	# a change in any of the sub-repos is also a change of the image
	if grep -q '^    M ' "$log.new"; then
		romplus="+"
	fi
	# only what the boot menu can show
	shorttag=`printf '%s' "$romtag" | tr -cd 'A-Za-z0-9.+_-' | tr '_' '-' | cut -c 1-8`
	version=`echo "${shorttag:+$shorttag }$romcommit$romplus $now" | tr 'a-z' 'A-Z'`

	{
	echo "spiimg $version"
	echo
	cat "$log.new"
	} > "$log"
	rm -f "$log.new"

	echo "	.asc \"$version\"" > "$out"
	echo "ROM version: $version"
	;;
*)
	echo "Usage: $0 state <file> <sub-repo>..." >&2
	echo "       $0 build <include file> <log file> <sub-repo>..." >&2
	exit 1
	;;
esac
