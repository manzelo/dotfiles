#!/bin/bash
set -e

tests_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
for test_script in "$tests_dir"/lib/*.sh "$tests_dir"/install/*.sh "$tests_dir"/zsh/*.sh; do
  if ! bash "$test_script"; then
    printf 'Failed: %s\n' "${test_script#"$tests_dir"/}" >&2
    exit 1
  fi
done
