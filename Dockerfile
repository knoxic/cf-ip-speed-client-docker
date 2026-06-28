FROM alpine:3.20

ARG TARGETARCH
ARG TARGETVARIANT
ARG CFST_VERSION=v2.3.5

RUN apk add --no-cache \
    ca-certificates \
    curl \
    iproute2 \
    jq \
    python3 \
    tar \
    tzdata

RUN set -eux; \
    platform_arch="${TARGETARCH:-}"; \
    platform_variant="${TARGETVARIANT:-}"; \
    if [ -z "$platform_arch" ]; then \
      case "$(uname -m)" in \
        x86_64) platform_arch="amd64" ;; \
        aarch64) platform_arch="arm64" ;; \
        armv7*) platform_arch="arm"; platform_variant="v7" ;; \
        armv6*) platform_arch="arm"; platform_variant="v6" ;; \
        i386|i686) platform_arch="386" ;; \
        *) echo "Unsupported machine arch: $(uname -m)" >&2; exit 1 ;; \
      esac; \
    fi; \
    case "${platform_arch}${platform_variant}" in \
      amd64) cfst_arch="amd64" ;; \
      arm64*) cfst_arch="arm64" ;; \
      armv7) cfst_arch="armv7" ;; \
      armv6) cfst_arch="armv6" ;; \
      386) cfst_arch="386" ;; \
      *) echo "Unsupported TARGETARCH/TARGETVARIANT: ${platform_arch}${platform_variant}" >&2; exit 1 ;; \
    esac; \
    url="https://github.com/XIU2/CloudflareSpeedTest/releases/download/${CFST_VERSION}/cfst_linux_${cfst_arch}.tar.gz"; \
    mkdir -p /tmp/cfst; \
    curl -fsSL "$url" -o /tmp/cfst.tar.gz; \
    tar -xzf /tmp/cfst.tar.gz -C /tmp/cfst; \
    find /tmp/cfst -type f -name cfst -exec install -m 0755 {} /usr/local/bin/cfst \;; \
    rm -rf /tmp/cfst /tmp/cfst.tar.gz; \
    cfst -v || true

WORKDIR /app

COPY bin/cf-ip-speed-client /usr/local/bin/cf-ip-speed-client
COPY conf /app/conf

RUN chmod +x /usr/local/bin/cf-ip-speed-client \
    && mkdir -p /data

VOLUME ["/data"]

ENTRYPOINT ["cf-ip-speed-client"]
CMD ["daemon"]
