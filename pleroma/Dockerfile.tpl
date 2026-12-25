###
# Do not edit the generated Dockerfile
###

# hadolint ignore=DL3006
FROM "${BASE_IMAGE_BUILD}" AS build

ENV MIX_ENV=prod
ENV VIX_COMPILATION_MODE=PLATFORM_PROVIDED_LIBVIPS

# vips-heif is needed at build time too. Vix generates its functions from the
# operations libvips offers then, and AVIF previews need heifsave.
RUN apk add --no-cache git gcc g++ musl-dev make cmake file-dev vips-dev vips-heif && \
    git clone -b ${PLEROMA_VERSION} --depth 1 https://git.pleroma.social/pleroma/pleroma.git /usr/src/pleroma

WORKDIR /usr/src/pleroma

# Pleroma locks vix 0.36.0, which does not compile against libvips 8.19.
# Replace it with VIX_VERSION. The grep fails the build if upstream changes
# the mix.exs line and the sed stops matching.
RUN sed -i 's/{:vix, "~> 0.36"}/{:vix, "${VIX_VERSION}"}/' mix.exs && \
    grep -q '{:vix, "${VIX_VERSION}"}' mix.exs && \
    mix deps.unlock vix && \
    echo "import Config" > config/prod.secret.exs && \
    mix local.hex --force && \
    mix local.rebar --force && \
    mix deps.get --only prod && \
    mkdir /release && \
    mix release --path /release

###
# Runtime image
###
FROM "${BASE_IMAGE}"

# Pleroma passes untrusted media to libvips. Block the loaders libvips marks
# as untrusted, as the upstream image does.
ENV VIPS_BLOCK_UNTRUSTED=1

RUN apk add --no-cache ffmpeg vips vips-heif libmagic ncurses postgresql-client && \
    addgroup -g 911 pleroma && \
    adduser -h /pleroma -s /bin/false -D -G pleroma -u 911 pleroma && \
    mkdir -p /etc/pleroma && \
    chown -R pleroma /etc/pleroma && \
    mkdir -p /var/lib/pleroma/uploads && \
    mkdir -p /var/lib/pleroma/static && \
    chown -R pleroma /var/lib/pleroma

COPY --from=build --chown=pleroma:0 /release /pleroma
COPY --from=build --chown=pleroma:0 --chmod=640 /usr/src/pleroma/config/docker.exs /etc/pleroma/config.exs
COPY --from=build --chown=pleroma:0 /usr/src/pleroma/docker-entrypoint.sh /pleroma

WORKDIR /pleroma

USER pleroma

ENTRYPOINT ["/pleroma/docker-entrypoint.sh"]

EXPOSE 4000

LABEL org.opencontainers.image.created="${DATE}" \
      org.opencontainers.image.source="${VCS_SOURCE}" \
      org.opencontainers.image.revision="${VCS_REVISION}" \
      org.opencontainers.image.vendor="Labmonkeys Space" \
      org.opencontainers.image.authors="ronny@no42.org" \
      org.opencontainers.image.licenses="MIT"
