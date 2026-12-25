#!/usr/bin/env bash
# Copyright 2022 Ronny Trommer <ronny@no42.org>
# SPDX-License-Identifier: MIT
set -u -o pipefail

source ../base_images.sh

VCS_SOURCE="$(git remote get-url --push origin)"
VCS_REVISION="$(git describe --always)"
DATE="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
export VCS_SOURCE
export VCS_REVISION
export DATE
# Pleroma 2.11 locks cowlib 2.21, which uses Erlang's `maybe` expression and
# so needs OTP 27 to compile. LANG_ELIXIR in base_images.sh is still on OTP 26.
# The tag is rebuilt when its Alpine base moves, so the digest is the pin.
# Renovate moves it when the tag does.
export BASE_IMAGE_BUILD="elixir:1.20.5-otp-27-alpine@sha256:48c95e54f16bb2e0934ab65951f2a4f1c76d65c91ac994ad288dc8c9b0e338ba"
export BASE_IMAGE="alpine:3.25.1"
export PLEROMA_VERSION="v2.11.1"
# Pleroma 2.11 locks vix 0.36.0. Alpine 3.25 ships libvips 8.19, which vix
# supports from 0.44.1 on. Drop this once Pleroma locks vix >= 0.44.1.
export VIX_VERSION="0.46.0"

# arm64 disabled: the Elixir/Erlang `mix release` hangs indefinitely under
# QEMU emulation on amd64 runners, exceeding the 6h CI ceiling.
export PLATFORMS="linux/amd64"
