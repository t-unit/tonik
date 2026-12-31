#!/usr/bin/env bash
set -euo pipefail

BACKEND="dio"
SKIP_IMPOSTER=false
while [ "$#" -gt 0 ]; do
  case "$1" in
    --backend)
      if [ "$#" -lt 2 ]; then
        echo "Error: --backend requires dio or http." >&2
        exit 64
      fi
      BACKEND="$2"
      shift 2
      ;;
    --skip-imposter)
      SKIP_IMPOSTER=true
      shift
      ;;
    *)
      echo "Usage: $0 [--backend dio|http] [--skip-imposter]" >&2
      exit 64
      ;;
  esac
done

if [ "$BACKEND" != "dio" ] && [ "$BACKEND" != "http" ]; then
  echo "Error: backend must be either 'dio' or 'http'." >&2
  exit 64
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/integration_setup_utils.sh"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
INTEGRATION_TEST_DIR="$REPO_ROOT/integration_test"
TONIK_BINARY="$REPO_ROOT/.dart_tool/tonik_compiled"

if command -v nproc >/dev/null 2>&1; then
  SETUP_CPUS="$(nproc)"
elif command -v sysctl >/dev/null 2>&1; then
  SETUP_CPUS="$(sysctl -n hw.ncpu)"
else
  SETUP_CPUS=4
fi
configure_setup_workers "$SETUP_CPUS"

add_tonik_util_override() {
  local pubspec="$1"
  local relative_path="$2"

  if [ ! -f "$pubspec" ]; then
    echo "Error: package pubspec not found: $pubspec" >&2
    return 1
  fi
  if ! grep -q '^dependency_overrides:' "$pubspec"; then
    printf '\ndependency_overrides:\n  tonik_util:\n    path: %s\n' \
      "$relative_path" >>"$pubspec"
  fi
}

GENERATED_DIRS=(
  datadog/datadog_api
  elasticsearch/elasticsearch_api
  digitalocean/digitalocean_api
  box/box_api
  adyen/adyen_api
  additional_properties/additional_properties_api
  defaulted/defaulted_api
  petstore/petstore_api
  petstore_config/petstore_api
  petstore_config/petstore_filtering_api
  petstore_config/petstore_overrides_api
  petstore_config/petstore_deprecation_api
  music_streaming/music_streaming_api
  gov/gov_api
  simple_encoding/simple_encoding_api
  fastify_type_provider_zod/fastify_type_provider_zod_api
  composition/composition_api
  query_parameters/query_parameters_api
  allow_reserved/allow_reserved_api
  path_encoding/path_encoding_api
  binary_models/binary_models_api
  structured_syntax_suffix/structured_syntax_suffix_api
  form_urlencoded/form_urlencoded_api
  boolean_schemas/boolean_schemas_api
  type_arrays/type_arrays_api
  medama/medama_api
  inference/inference_api
  ref_siblings/ref_siblings_api
  defs/defs_api
  server_variables/server_variables_api
  cookies/cookies_api
  content_parameters/content_parameters_api
  content_parameters/content_parameters_3_0_api
  read_write_only/read_write_only_api
  nullable_bodies/nullable_bodies_api
  multipart/multipart_api
  multipart/multipart_3_1_api
  multipart/multipart_3_2_api
  adversarial_strings/adversarial_strings_api
  figma/figma_api
  stripe/stripe_api
  github/github_api
  openai/openai_full_api
  asana/asana_api
  twilio/twilio_api
  shopify/shopify_api
  kubernetes/kubernetes_api
  cloudflare/cloudflare_api
  totem/totem_api
  immutable_collections/immutable_collections_api
  naming/naming_api
  streaming_response/streaming_response_api
  recursive_map/recursive_map_api
  tuples/tuples_api
  pattern_properties/pattern_properties_api
  conditional_schemas/conditional_schemas_api
  const_schemas/const_schemas_api
)

GENERATION_COMMANDS=(
  "$TONIK_BINARY --config datadog/tonik.yaml --backend $BACKEND"
  "$TONIK_BINARY --config elasticsearch/tonik.yaml --backend $BACKEND"
  "$TONIK_BINARY --config digitalocean/tonik.yaml --backend $BACKEND"
  "$TONIK_BINARY --config box/tonik.yaml --backend $BACKEND"
  "$TONIK_BINARY --config adyen/tonik.yaml --backend $BACKEND"
  "$TONIK_BINARY --config cloudflare/tonik.yaml --backend $BACKEND"
  "$TONIK_BINARY --config github/tonik.yaml --backend $BACKEND"
  "$TONIK_BINARY --config stripe/tonik.yaml --backend $BACKEND"
  "$TONIK_BINARY --config shopify/tonik.yaml --backend $BACKEND"
  "$TONIK_BINARY --config asana/tonik.yaml --backend $BACKEND"
  "$TONIK_BINARY --config kubernetes/tonik.yaml --backend $BACKEND"
  "$TONIK_BINARY --config twilio/tonik.yaml --backend $BACKEND"
  "$TONIK_BINARY --config openai/tonik_full.yaml --backend $BACKEND"
  "$TONIK_BINARY -p additional_properties_api -s additional_properties/openapi.yaml -o additional_properties --backend $BACKEND"
  "$TONIK_BINARY -p defaulted_api -s defaulted/openapi.yaml -o defaulted --backend $BACKEND"
  "$TONIK_BINARY --config petstore/tonik.yaml --backend $BACKEND"
  "$TONIK_BINARY -p petstore_api -s petstore_config/openapi.yaml -o petstore_config --backend $BACKEND"
  "$TONIK_BINARY --config petstore_config/tonik_filtering.yaml --backend $BACKEND"
  "$TONIK_BINARY --config petstore_config/tonik_overrides.yaml --backend $BACKEND"
  "$TONIK_BINARY --config petstore_config/tonik_deprecation.yaml --backend $BACKEND"
  "$TONIK_BINARY -p music_streaming_api -s music_streaming/openapi.yaml -o music_streaming --backend $BACKEND"
  "$TONIK_BINARY -p gov_api -s gov/openapi.yaml -o gov --backend $BACKEND"
  "$TONIK_BINARY -p simple_encoding_api -s simple_encoding/openapi.yaml -o simple_encoding --backend $BACKEND"
  "$TONIK_BINARY -p fastify_type_provider_zod_api -s fastify_type_provider_zod/openapi.json -o fastify_type_provider_zod --backend $BACKEND"
  "$TONIK_BINARY -p composition_api -s composition/openapi.yaml -o composition --backend $BACKEND"
  "$TONIK_BINARY -p query_parameters_api -s query_parameters/openapi.yaml -o query_parameters --backend $BACKEND"
  "$TONIK_BINARY -p allow_reserved_api -s allow_reserved/openapi.yaml -o allow_reserved --backend $BACKEND"
  "$TONIK_BINARY -p path_encoding_api -s path_encoding/openapi.yaml -o path_encoding --backend $BACKEND"
  "$TONIK_BINARY --config binary_models/tonik.yaml -p binary_models_api -s binary_models/openapi.yaml -o binary_models --backend $BACKEND"
  "$TONIK_BINARY --config structured_syntax_suffix/tonik.yaml --backend $BACKEND"
  "$TONIK_BINARY --config form_urlencoded/tonik_custom.yaml --backend $BACKEND"
  "$TONIK_BINARY -p boolean_schemas_api -s boolean_schemas/openapi.yaml -o boolean_schemas --backend $BACKEND"
  "$TONIK_BINARY -p type_arrays_api -s type_arrays/openapi.yaml -o type_arrays --backend $BACKEND"
  "$TONIK_BINARY -p medama_api -s medama/openapi.yaml -o medama --backend $BACKEND"
  "$TONIK_BINARY -p inference_api -s inference/openapi.json -o inference --backend $BACKEND"
  "$TONIK_BINARY -p ref_siblings_api -s ref_siblings/openapi.yaml -o ref_siblings --backend $BACKEND"
  "$TONIK_BINARY -p defs_api -s defs/openapi.yaml -o defs --backend $BACKEND"
  "$TONIK_BINARY -p server_variables_api -s server_variables/openapi.yaml -o server_variables --backend $BACKEND"
  "$TONIK_BINARY -p cookies_api -s cookies/openapi.yaml -o cookies --backend $BACKEND"
  "$TONIK_BINARY -p content_parameters_api -s content_parameters/openapi.yaml -o content_parameters --backend $BACKEND"
  "$TONIK_BINARY -p content_parameters_3_0_api -s content_parameters/openapi_3_0.yaml -o content_parameters --backend $BACKEND"
  "$TONIK_BINARY -p read_write_only_api -s read_write_only/openapi.yaml -o read_write_only --backend $BACKEND"
  "$TONIK_BINARY -p nullable_bodies_api -s nullable_bodies/openapi.yaml -o nullable_bodies --backend $BACKEND"
  "$TONIK_BINARY --config multipart/tonik.yaml --backend $BACKEND"
  "$TONIK_BINARY --config multipart/tonik_3_1.yaml --backend $BACKEND"
  "$TONIK_BINARY --config multipart/tonik_3_2.yaml --backend $BACKEND"
  "$TONIK_BINARY -p adversarial_strings_api -s adversarial_strings/openapi.yaml -o adversarial_strings --backend $BACKEND"
  "$TONIK_BINARY --config figma/tonik.yaml --backend $BACKEND"
  "$TONIK_BINARY --config totem/tonik.yaml --backend $BACKEND"
  "$TONIK_BINARY --config immutable_collections/tonik.yaml --backend $BACKEND"
  "$TONIK_BINARY --config naming/tonik.yaml --backend $BACKEND"
  "$TONIK_BINARY --config streaming_response/tonik.yaml --backend $BACKEND"
  "$TONIK_BINARY -p recursive_map_api -s recursive_map/openapi.yaml -o recursive_map --backend $BACKEND"
  "$TONIK_BINARY -p tuples_api -s tuples/openapi.yaml -o tuples --backend $BACKEND"
  "$TONIK_BINARY -p pattern_properties_api -s pattern_properties/openapi.yaml -o pattern_properties --backend $BACKEND"
  "$TONIK_BINARY -p conditional_schemas_api -s conditional_schemas/openapi.yaml -o conditional_schemas --backend $BACKEND"
  "$TONIK_BINARY -p const_schemas_api -s const_schemas/openapi.yaml -o const_schemas --backend $BACKEND"
)

if [ "${#GENERATED_DIRS[@]}" -ne 57 ] || [ "${#GENERATION_COMMANDS[@]}" -ne 57 ]; then
  echo "Error: integration fixture inventory must contain exactly 57 entries." >&2
  exit 1
fi

echo "Integration backend: $BACKEND"
echo "Compiling Tonik..."
dart compile exe "$REPO_ROOT/packages/tonik/bin/tonik.dart" -o "$TONIK_BINARY"

cd "$INTEGRATION_TEST_DIR"
echo "Cleaning 57 generated API packages..."
for directory in "${GENERATED_DIRS[@]}"; do
  # Finder can write a new .DS_Store while rm runs, so try again.
  for attempt in 1 2 3 4 5; do
    rm -rf "$directory" 2>/dev/null && break
    sleep 0.2
  done
  if [ -e "$directory" ]; then
    echo "Error: could not delete $directory" >&2
    exit 1
  fi
done

echo "Generating 57 API packages for $BACKEND (max $SETUP_JOBS jobs, TONIK_WORKERS=$TONIK_WORKERS)..."
run_commands "$SETUP_JOBS" "${GENERATION_COMMANDS[@]}"

generated_count=0
for directory in "${GENERATED_DIRS[@]}"; do
  if [ ! -f "$directory/pubspec.yaml" ]; then
    echo "Error: generation did not create $directory/pubspec.yaml" >&2
    exit 1
  fi
  generated_count=$((generated_count + 1))
done

TEST_DIRS=()
while IFS= read -r directory; do
  TEST_DIRS+=("$directory")
done < <(find . -mindepth 2 -maxdepth 2 -type d -name '*_test' -print | sort)

if [ "${#TEST_DIRS[@]}" -ne 51 ]; then
  echo "Error: expected 51 checked-in test packages, found ${#TEST_DIRS[@]}." >&2
  exit 1
fi

PUB_GET_COMMANDS=()
for directory in "${GENERATED_DIRS[@]}"; do
  add_tonik_util_override "$directory/pubspec.yaml" "../../../packages/tonik_util"
  PUB_GET_COMMANDS+=("cd '$directory' && dart pub get")
done
for directory in "${TEST_DIRS[@]}"; do
  add_tonik_util_override "$directory/pubspec.yaml" "../../../packages/tonik_util"
  PUB_GET_COMMANDS+=("cd '$directory' && dart pub get")
done
PUB_GET_COMMANDS+=("cd 'test_helpers' && dart pub get")

echo "Resolving dependencies for 57 generated, 51 test, and 1 helper package..."
run_commands "$SETUP_JOBS" "${PUB_GET_COMMANDS[@]}"

if [ "$SKIP_IMPOSTER" = false ]; then
  bash "$SCRIPT_DIR/setup_imposter.sh"
fi

echo "Setup complete: backend=$BACKEND generated=$generated_count tests=${#TEST_DIRS[@]}"
