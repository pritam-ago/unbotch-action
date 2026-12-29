#!/usr/bin/env bash
# Installs the unbotch release named in UNBOTCH_VERSION for this runner, after checking the
# download against the release's SHA256SUMS, and puts it on the PATH for the next step.
set -euo pipefail

repo=pritam-ago/unbotch
tag=${UNBOTCH_VERSION:?}
case "$tag" in
v[0-9]*) ;;
[0-9]*) tag=v$tag ;;
*) echo "::error title=unbotch::version should look like v0.7.0, not '$tag'"; exit 2 ;;
esac

case "${RUNNER_OS:-$(uname -s)}" in
Linux) os=linux ;;
macOS | Darwin) os=darwin ;;
*)
	echo "::error title=unbotch::the unbotch action runs on Linux and macOS runners for now, not ${RUNNER_OS:-this one}"
	exit 2
	;;
esac
case "${RUNNER_ARCH:-$(uname -m)}" in
X64 | x86_64 | amd64) arch=amd64 ;;
ARM64 | arm64 | aarch64) arch=arm64 ;;
*) echo "::error title=unbotch::no unbotch download for ${RUNNER_ARCH:-$(uname -m)}"; exit 2 ;;
esac

name=unbotch-$tag-$os-$arch
dir=${RUNNER_TOOL_CACHE:-${RUNNER_TEMP:-/tmp}}/unbotch/$tag/$arch
if [ ! -x "$dir/unbotch" ]; then
	tmp=$(mktemp -d)
	trap 'rm -rf "$tmp"' EXIT
	base=https://github.com/$repo/releases/download/$tag
	curl -fsSL --retry 3 -o "$tmp/$name.tar.gz" "$base/$name.tar.gz" ||
		{ echo "::error title=unbotch::couldn't download unbotch $tag. Is it a release on https://github.com/$repo/releases?"; exit 1; }
	curl -fsSL --retry 3 -o "$tmp/SHA256SUMS" "$base/SHA256SUMS"
	want=$(awk -v f="$name.tar.gz" '$2 == f || $2 == "*" f { print $1 }' "$tmp/SHA256SUMS")
	if command -v sha256sum >/dev/null; then
		got=$(sha256sum "$tmp/$name.tar.gz" | awk '{ print $1 }')
	else
		got=$(shasum -a 256 "$tmp/$name.tar.gz" | awk '{ print $1 }')
	fi
	if [ -z "$want" ] || [ "$want" != "$got" ]; then
		echo "::error title=unbotch::the download doesn't match the release's SHA256SUMS, so it wasn't installed"
		exit 1
	fi
	tar -xzf "$tmp/$name.tar.gz" -C "$tmp"
	mkdir -p "$dir"
	mv "$tmp/$name/unbotch" "$dir/unbotch"
fi
echo "$dir" >>"${GITHUB_PATH:-/dev/null}"
"$dir/unbotch" -v
