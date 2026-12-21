# Hermes (https://github.com/supaeasy/Hermes) as a container image,
# built at the commit of one release tag.

ARG HERMES_COMMIT
FROM scratch AS source
ARG HERMES_COMMIT
ADD https://github.com/supaeasy/Hermes.git#${HERMES_COMMIT} /

FROM node:24-alpine AS web
COPY --from=source /frontend /src
WORKDIR /src
RUN npm ci --ignore-scripts && npm run build

FROM golang:1.27-alpine AS server
ENV CGO_ENABLED=0 GOTOOLCHAIN=auto
COPY --from=source /backend /src
COPY --from=web /src/dist /src/cmd/library/webdist
WORKDIR /src
RUN go build -tags hermes_web -trimpath -ldflags="-s -w" -o /out/hermes-library ./cmd/library \
 && go build -trimpath -ldflags="-s -w" -o /out/hermes-admin ./cmd/admin

FROM alpine:3.23
# jq: safe JSON for the admin setup; setpriv: drop root; djpeg: faster covers;
# tesseract: reads the original issues from contents pages; poppler and fonts: PDF pages
RUN apk add --no-cache ca-certificates jq libjpeg-turbo-utils setpriv tzdata \
    font-urw-base35 poppler-utils tesseract-ocr tesseract-ocr-data-deu
COPY --from=server /out/ /usr/local/bin/
COPY --from=source /LICENSE /usr/share/licenses/hermes/LICENSE
COPY --chmod=755 entrypoint.sh /usr/local/bin/entrypoint.sh
ARG HERMES_VERSION
ENV HERMES_VERSION=${HERMES_VERSION} \
    HERMES_ADDR=0.0.0.0:8100 \
    HERMES_ALLOWED_ROOTS=/comics \
    HERMES_CACHE_DIR=/data/cache \
    HERMES_ARTWORK_DIR=/data/artwork \
    HERMES_RAR_INDEX_DIR=/data/rar-index \
    HERMES_INTEGRATION_KEY_FILE=/data/secrets/integration.key \
    HERMES_COVER_DECODER=turbo
EXPOSE 8100
VOLUME /data
# Hermes rejects unknown Host headers, so send the configured one.
HEALTHCHECK --interval=30s --timeout=5s --start-period=30s \
  CMD wget -qO /dev/null --header "Host: ${HERMES_PUBLIC_ORIGIN#*://}" http://127.0.0.1:8100/api/health || exit 1
ENTRYPOINT ["entrypoint.sh"]
