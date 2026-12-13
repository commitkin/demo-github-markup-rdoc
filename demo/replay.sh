#!/usr/bin/env bash
# Run from the demo-github-markup-rdoc checkout with Docker, Bash, git and curl.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
name=markup-rdoc-$$
cleanup() {
  docker rm -f "$name" >/dev/null 2>&1 || true
  docker image rm "$name" >/dev/null 2>&1 || true
  rm -rf "$work"
}
trap cleanup EXIT
snapshot=52f97343e9585e147853ac7bce58ab64e718c22b
image=ruby:3.4.8-bookworm@sha256:414d93f64867bcb587aefa61cb77141a2464f0bb9cff30a05044c6341c0a9450
git archive --prefix=markup/ "$snapshot" > "$work/source.tar"
git clone --quiet https://github.com/commitkin/demo-rdoc.git "$work/producer"
curl -fsSL https://raw.githubusercontent.com/commitkin/commitkin/32f5f1957b18933bc6724caf0a66d422539b148d/runner/assets/suite.rb -o "$work/suite.rb"
check() {
  echo "$1  $2" | (cd "$work" && shasum -a 256 -c -)
}
check b4712fba230fb5871d257662fa06ee4629056d5a59610cad393c26689899ff59 suite.rb
for v in 7.2.0 8.0.0; do
  curl -fsSL "https://rubygems.org/gems/rdoc-$v.gem" -o "$work/$v.gem"
done
check 8650f76cd4009c3b54955eb5d7e3a075c60a57276766ebf36f9085e8c9f23192 7.2.0.gem
check 03bf8c08a9639658855a0cfd77c0abca8325c227693f7f33f82957811348c469 8.0.0.gem
run=(docker run --platform linux/amd64 -v "$work/suite.rb:/suite.rb:ro" -v "$work/source.tar:/inputs/source.tar:ro")
"${run[@]}" --name "$name" "$image" bash -ec 'ruby /suite.rb prepare Gemfile.lock && rm -rf /work'
docker commit "$name" "$name"
run+=(--rm --network none)
build() {
  git -C "$work/producer" archive --prefix=rdoc/ "$2" > "$work/source.tar"
  "${run[@]}" -v "$work:/output" "$name" ruby /suite.rb build rdoc.gemspec rdoc
  mv "$work/change.gem" "$work/$1.gem"
}
build base 8ae97c26867d35720fcd2c3169c429464978abd8
build candidate 4615382a569cb29e3f1859fbb1e095b97456d45b
attempt() {
  local arm=$1 patch=$2 expected=$3 status=0
  echo "RDoc $arm, renderer patch $patch, expected exit $expected"
  git archive --prefix=markup/ "$snapshot" | tar xf - -C "$work"
  if [[ "$patch" != none ]]; then
    (cd "$work/markup" && git apply "demo/$patch.patch")
  fi
  if [[ "$arm" == 8.0.0 ]]; then
    sed 's/~> 7.2.0/= 8.0.0/' "$work/markup/Gemfile" > "$work/updated"
    mv "$work/updated" "$work/markup/Gemfile"
  fi
  (cd "$work/markup" && shasum -a 256 lib/github/markup/rdoc.rb test/markup_test.rb test/markups/README.rdoc*)
  COPYFILE_DISABLE=1 tar cf "$work/source.tar" -C "$work" markup
  "${run[@]}" -v "$work/$arm.gem:/inputs/change.gem:ro" \
    -e 'COMMITKIN_COMMAND=["bundle","exec","rake","test","TESTOPTS=--name=test_rdoc"]' \
    "$name" ruby /suite.rb test Gemfile.lock rdoc > "$work/log" 2>&1 || status=$?
  cat "$work/log"
  echo "Exit $status"
  test "$status" = "$expected"
  grep -q 'default=false' "$work/log"
  if [[ "$expected" == 1 ]]; then
    grep -q 'MarkupTest#test_rdoc:' "$work/log"
    grep -q 'ArgumentError: wrong number of arguments (given 1, expected 0)' "$work/log"
  else
    grep -q '1 runs, 2 assertions, 0 failures, 0 errors, 0 skips' "$work/log"
  fi
}
attempt base none 0
attempt candidate none 1
attempt candidate none 1
attempt candidate zero 0
attempt candidate merged 1
attempt 7.2.0 none 0
attempt 8.0.0 none 1
attempt 7.2.0 merged 0
attempt 8.0.0 merged 0
