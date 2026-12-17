# syntax=docker/dockerfile:1.7

ARG PYTHON_VERSION=3.12

FROM python:${PYTHON_VERSION}-slim-bookworm AS builder

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PIP_NO_CACHE_DIR=1

WORKDIR /build

COPY pyproject.toml ./
COPY src ./src

RUN --mount=type=cache,target=/root/.cache/pip \
    python -m pip install --upgrade pip \
    && PIP_NO_CACHE_DIR=0 python -m pip wheel --no-deps --wheel-dir /dist .

FROM python:${PYTHON_VERSION}-slim-bookworm AS runtime

ARG VERSION=0.4.0

LABEL org.opencontainers.image.title="macos-fleet-matrix" \
      org.opencontainers.image.description="Ephemeral Apple Silicon macOS CI fleet control-plane reference implementation" \
      org.opencontainers.image.source="https://github.com/gerardrecinto/macos-fleet-matrix" \
      org.opencontainers.image.version="${VERSION}" \
      org.opencontainers.image.licenses="MIT"

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PIP_NO_CACHE_DIR=1

# Pick up Debian security fixes (apt CVE-2026-109518, linux-pam CVE-2025-6020, zstd CVE-2026-124851, zlib CVE-2026-85091, util-linux CVE-2026-53613, glibc CVE-2026-136270, shadow CVE-2026-150246) until the base image ships them.
RUN apt-get update \
    && apt-get install -y --no-install-recommends --only-upgrade apt libapt-pkg6.0 libpam-modules libpam-modules-bin libpam-runtime libpam0g libzstd1 zlib1g \
       bsdutils libblkid1 libmount1 libsmartcols1 libuuid1 mount util-linux util-linux-extra libc-bin libc6 login passwd \
    && rm -rf /var/lib/apt/lists/*

RUN groupadd --system --gid 10001 mfm \
    && useradd --system --uid 10001 --gid 10001 --no-create-home mfm

COPY --from=builder /dist/*.whl /tmp/
RUN python -m pip install /tmp/*.whl \
    && rm -f /tmp/*.whl \
    && python -m compileall -q "$(python -c 'import site; print(site.getsitepackages()[0])')/mfm"

USER 10001:10001

ENTRYPOINT ["mfm"]
CMD ["--help"]
