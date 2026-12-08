#!/usr/bin/env bash

set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

JEMALLOC_VERSION=5.3.1
JEMALLOC_SHA256=3826bc80232f22ed5c4662f3034f799ca316e819103bdc7bb99018a421706f92
JEMALLOC_URL="https://github.com/jemalloc/jemalloc/releases/download/${JEMALLOC_VERSION}/jemalloc-${JEMALLOC_VERSION}.tar.bz2"

: "${CC:=gcc}"
: "${MAKE:=make}"

TARGET="$(${CC} -dumpmachine)"
ARCH="${TARGET%%-*}"
CONFIGURE_FLAGS=(--disable-shared --disable-cxx)
if [[ "${ARCH}" != "$(uname -m)" ]]; then
  CONFIGURE_FLAGS+=(--host="${TARGET}")
fi
if [[ "${ARCH}" == aarch64 ]]; then
  CONFIGURE_FLAGS+=(--with-lg-page=16)
fi

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "${WORK_DIR}"' EXIT

curl -sSfL --retry 3 -o "${WORK_DIR}/jemalloc.tar.bz2" "${JEMALLOC_URL}"
echo "${JEMALLOC_SHA256}  ${WORK_DIR}/jemalloc.tar.bz2" | sha256sum -c --quiet
tar -xjf "${WORK_DIR}/jemalloc.tar.bz2" -C "${WORK_DIR}"

SRC_DIR="${WORK_DIR}/jemalloc-${JEMALLOC_VERSION}"
(
  cd "${SRC_DIR}"
  CC="${CC}" ./configure "${CONFIGURE_FLAGS[@]}" > /dev/null
  ${MAKE} include/jemalloc/internal/private_namespace.h > /dev/null
)

mkdir -p include/jemalloc/internal "include_linux_${ARCH}/jemalloc/internal"
cp "${SRC_DIR}/include/jemalloc/jemalloc.h" include/jemalloc/
cp "${SRC_DIR}/include/jemalloc/internal/jemalloc_preamble.h" include/jemalloc/internal/
cp "${SRC_DIR}/include/jemalloc/internal/private_namespace.h" include/jemalloc/internal/
cp "${SRC_DIR}/include/jemalloc/internal/jemalloc_internal_defs.h" "include_linux_${ARCH}/jemalloc/internal/"
