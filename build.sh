#!/usr/bin/env bash
# Compila el binario nativo de Next (la versión de NEXT_VERSION) con los parches
# de patches/ y lo deja en dist/. También imprime los nombres que usa el release.
#
#   ./build.sh           compila
#   ./build.sh id        imprime el id: <versión>-patched<hash de los parches>
#   ./build.sh asset     imprime el nombre del binario de esta plataforma
#
# Requiere git, node y rustup: el toolchain exacto lo fija el repo de Next.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

NEXT_VERSION="$(cat NEXT_VERSION)"

sha256() {
  if command -v sha256sum >/dev/null; then sha256sum; else shasum -a 256; fi
}

# El nombre de cada parche entra al hash: decide en qué plataforma se aplica.
id() {
  local patch hash
  hash="$(
    for patch in patches/*.patch; do
      basename "$patch"
      cat "$patch"
    done | sha256 | cut -c1-8
  )"
  echo "$NEXT_VERSION-patched$hash"
}

asset() {
  case "$(uname -s)-$(uname -m)" in
  Darwin-arm64) echo next-swc.darwin-arm64.node ;;
  Linux-x86_64) echo next-swc.linux-x64-gnu.node ;;
  Linux-aarch64) echo next-swc.linux-arm64-gnu.node ;;
  *)
    echo "Plataforma no soportada: $(uname -s) $(uname -m)" >&2
    exit 1
    ;;
  esac
}

build() {
  local patch name library=libnext_napi_bindings.so selected=()
  [ "$(uname -s)" = Darwin ] && library=libnext_napi_bindings.dylib
  rm -rf dist
  mkdir -p dist
  if [ ! -d src/.git ]; then
    git clone --quiet --depth 1 --branch "v$NEXT_VERSION" https://github.com/vercel/next.js.git src
  else
    git -C src fetch --quiet --depth 1 origin "refs/tags/v$NEXT_VERSION:refs/tags/v$NEXT_VERSION"
    git -C src checkout --quiet --force "v$NEXT_VERSION"
  fi
  for patch in patches/*.patch; do
    name="$(basename "$patch")"
    # Los `macos` son arreglos de compilación de esa plataforma.
    case "$name" in *macos*) [ "$(uname -s)" = Darwin ] || continue ;; esac
    selected+=("$PWD/$patch")
  done
  # Todos a la vez: o aplican todos o no se toca nada.
  git -C src apply --verbose "${selected[@]}"
  # Sin LTO y con más unidades de codegen: compila en una fracción del tiempo.
  (
    cd src
    CARGO_PROFILE_RELEASE_LTO=off CARGO_PROFILE_RELEASE_CODEGEN_UNITS=16 \
      cargo build -p next-napi-bindings --release \
      --features image-extended,tracing/release_max_level_trace \
      -j "${BUILD_JOBS:-4}"
  )
  cp "src/target/release/$library" "dist/$(asset)"
  # Un binario que no carga no se publica.
  node -e 'require(require("path").resolve(process.argv[1]))' "dist/$(asset)"
  echo "dist/$(asset) listo ($(id))"
}

case "${1:-build}" in
id) id ;;
asset) asset ;;
build) build ;;
*)
  echo "Uso: ./build.sh [build|id|asset]" >&2
  exit 1
  ;;
esac
