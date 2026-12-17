#!/usr/bin/env bash
# Allotbook versioning.
#
# The app version lives in app/pubspec.yaml as `version: X.Y.Z+BUILD`, where
# BUILD = X*10000 + Y*100 + Z, so build numbers always rise with the version
# (1.0.0 -> 10000, 1.2.3 -> 10203). Tags are `vX.Y.Z`.
#
#   tool/version.sh current          print X.Y.Z+BUILD
#   tool/version.sh bump X.Y.Z       set the version (and build number)
#   tool/version.sh check vX.Y.Z     fail unless the tag matches pubspec.yaml
#   tool/version.sh notes X.Y.Z      print that version's CHANGELOG.md section
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
pubspec="$root/app/pubspec.yaml"
changelog="$root/CHANGELOG.md"

die() { echo "error: $*" >&2; exit 1; }

semver() {
  [[ "$1" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)$ ]] || die "not a version: $1 (want X.Y.Z)"
  local major="${BASH_REMATCH[1]}" minor="${BASH_REMATCH[2]}" patch="${BASH_REMATCH[3]}"
  (( minor < 100 && patch < 100 )) || die "minor and patch must be below 100"
  echo $(( 10#$major * 10000 + 10#$minor * 100 + 10#$patch ))
}

current() { sed -n 's/^version: *//p' "$pubspec" | head -n1; }

case "${1:-}" in
  current)
    current
    ;;
  bump)
    version="${2:?usage: version.sh bump X.Y.Z}"
    build="$(semver "$version")"
    sed -i.bak -E "s/^version: .*/version: $version+$build/" "$pubspec"
    rm -f "$pubspec.bak"
    echo "app/pubspec.yaml -> $version+$build"
    grep -q "^## \[$version\]" "$changelog" ||
      echo "note: add a '## [$version]' section to CHANGELOG.md" >&2
    ;;
  check)
    tag="${2:?usage: version.sh check vX.Y.Z}"
    version="${tag#v}"
    build="$(semver "$version")"
    [[ "$(current)" == "$version+$build" ]] ||
      die "tag $tag needs app/pubspec.yaml 'version: $version+$build', found '$(current)'"
    grep -q "^## \[$version\]" "$changelog" ||
      die "CHANGELOG.md has no '## [$version]' section"
    echo "ok: $tag = $(current)"
    ;;
  notes)
    version="${2:?usage: version.sh notes X.Y.Z}"
    version="${version#v}"
    awk -v v="$version" '
      $0 ~ "^## \\[" v "\\]" { found = 1; next }
      found && /^## \[/ { exit }
      found && /^\[[^]]+\]: / { next }
      found { print }
    ' "$changelog" | sed -e '/./,$!d'
    ;;
  *)
    sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'
    exit 2
    ;;
esac
