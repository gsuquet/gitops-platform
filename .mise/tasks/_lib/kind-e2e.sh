# shellcheck shell=bash

use_the_tools_of_infra() {
  local infra="$1" bin_paths
  bin_paths="$(cd "$infra" && MISE_TRUSTED_CONFIG_PATHS="$infra" mise bin-paths terraform kubectl yq | paste -sd: -)"
  [ -n "$bin_paths" ] || fail "$infra has no terraform, kubectl or yq installed: run kind-e2e:infra first"
  PATH="$bin_paths:$PATH"
  export PATH
}
