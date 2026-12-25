#!/usr/bin/env bash
# Download the pinned version of Butterscotch, the open-source GameMaker runner.
set -euo pipefail
cd "$(dirname "$0")/.."
commit=4ffed7f9e081764f79fbb213afed540ef158c4cf
if [ "$(git -C engine rev-parse HEAD 2>/dev/null)" != "$commit" ]; then
  rm -rf engine
  git init -q engine
  git -C engine fetch -q --depth 1 https://github.com/ButterscotchRunner/Butterscotch.git "$commit"
  git -C engine checkout -q FETCH_HEAD
fi
