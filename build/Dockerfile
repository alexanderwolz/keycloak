ARG KEYCLOAK_VERSION="26.8.4"
ARG METRICS_SPI_VERSION="7.0.0"
ARG REGISTRY_MAPPER_VERSION="1.10.0"
ARG ENABLE_OTEL=false
ARG DB_VENDOR="postgres"


# stage 1: downloads
FROM alexanderwolz/toolbox:3.24.1 AS downloader
LABEL maintainer="mail@alexanderwolz.de"
ARG KEYCLOAK_VERSION
ARG METRICS_SPI_VERSION
ARG REGISTRY_MAPPER_VERSION

WORKDIR /downloads

RUN curl -fsSLO https://repo1.maven.org/maven2/de/alexanderwolz/keycloak-registry-mapper/${REGISTRY_MAPPER_VERSION}/keycloak-registry-mapper-${REGISTRY_MAPPER_VERSION}.jar || exit 1
RUN curl -fsSLO https://github.com/aerogear/keycloak-metrics-spi/releases/download/${METRICS_SPI_VERSION}/keycloak-metrics-spi-${METRICS_SPI_VERSION}.jar || exit 1

# stage 2: keycloak build
FROM keycloak/keycloak:${KEYCLOAK_VERSION} AS builder
LABEL maintainer="mail@alexanderwolz.de"

ARG KEYCLOAK_VERSION
ARG METRICS_SPI_VERSION
ARG REGISTRY_MAPPER_VERSION
ARG ENABLE_OTEL
ARG DB_VENDOR

ENV KC_HEALTH_ENABLED=true
# KC_DB is a build-time option, so the image is bound to one DB vendor
ENV KC_DB=${DB_VENDOR}

COPY --from=downloader /downloads/ /opt/keycloak/providers/

RUN if [ "$ENABLE_OTEL" = "true" ]; then \
      KC_TRACING_ENABLED=true /opt/keycloak/bin/kc.sh build --features=docker,opentelemetry; \
    else \
      /opt/keycloak/bin/kc.sh build --features=docker; \
    fi

# stage 3: runtime
FROM keycloak/keycloak:${KEYCLOAK_VERSION} AS runtime
LABEL maintainer="mail@alexanderwolz.de"

ARG KEYCLOAK_VERSION
ENV KEYCLOAK_VERSION=${KEYCLOAK_VERSION}

ARG METRICS_SPI_VERSION
ENV METRICS_SPI_VERSION=${METRICS_SPI_VERSION}

ARG REGISTRY_MAPPER_VERSION
ENV REGISTRY_MAPPER_VERSION=${REGISTRY_MAPPER_VERSION}

ARG ENABLE_OTEL
ENV ENABLE_OTEL=${ENABLE_OTEL}

ENV KC_LOG_CONSOLE_OUTPUT=json

ARG DB_VENDOR
ENV KC_DB=${DB_VENDOR}

# JDBC URL is derived by Keycloak from KC_DB (default ports: postgres 5432, mariadb 3306)
ENV KC_DB_URL_HOST=database
ENV KC_DB_URL_DATABASE=keycloak

COPY --from=builder /opt/keycloak/ /opt/keycloak/
COPY themes /opt/keycloak/themes/

WORKDIR /opt/keycloak

ENTRYPOINT ["/opt/keycloak/bin/kc.sh"]
CMD ["start", "--optimized"]
