# SPDX-License-Identifier: GPL-2.0-only
# Copyright (C) 2026 Jesus Palencia <sinfallas@gmail.com> (Creado en Tecno Consultores)

ARG JAVA_VERSION=25

FROM --platform=$BUILDPLATFORM debian:trixie-slim AS tools-downloader

SHELL ["/bin/bash", "-euo", "pipefail", "-c"]

ARG MAVEN_VERSION="3.9.16"
ARG MAVEN_SHA512="831a8591fe20c8243b1dbe7d71e3244f31d1665b0804b2e825e38cbbe5ce0cafb8338851f90780735568773e0a6cd07bbec107cda0b896b008b861075358b6f6"
ARG GUAVA_VERSION="33.8.0-jre"
ARG GUAVA_SHA256="97b79ec3f2c0a6313a0c2df51ce1abdf8907e6531803467b81efcaaf99b35161"

ARG GRADLE_VERSION="9.9.3"
ARG GRADLE_SHA256="4f2135b741f272acc88c168a52202a0a63fceee0cd61ee753da79694cd2b1e4b"

ARG PMD_VERSION="7.30.0"
ARG PMD_SHA256="14fbf34dbcb51e895e27c33898cd6d7e9d028b1cc22ae23a5e8b100f7538446e"

ARG CHECKSTYLE_VERSION="14.5.0"
ARG CHECKSTYLE_SHA256="7c0244e749b5265b0ee0c5af17b9eedfe89cb67224b7b25403953d0fa98f2b01"

ARG SPOTBUGS_VERSION="4.10.5"
ARG SPOTBUGS_SHA256="cce3244900cc215ccd9f5a8db29ed9468fc47824faf662f4fad005343d96007e"

ARG FINDSECBUGS_VERSION="1.14.0"
ARG FINDSECBUGS_SHA256="6fa340344fa433ff46c2985dab1010e8bc739f9395c983594a5240095e92abc8"

RUN DEBIAN_FRONTEND=noninteractive apt-get update -qq \
    && DEBIAN_FRONTEND=noninteractive apt-get -y install --no-install-recommends --no-install-suggests \
        ca-certificates curl unzip tar gzip \
    && rm -rf /var/lib/apt/lists/*

RUN mkdir -p /opt/maven /opt/gradle /opt/qa11x-java/checkstyle /tmp/dl \
    && curl -fsSL "https://downloads.apache.org/maven/maven-3/${MAVEN_VERSION}/binaries/apache-maven-${MAVEN_VERSION}-bin.tar.gz" -o /tmp/dl/maven.tar.gz \
    && printf '%s  %s\n' "${MAVEN_SHA512}" "/tmp/dl/maven.tar.gz" | sha512sum -c - \
    && tar -xzf /tmp/dl/maven.tar.gz --strip-components=1 -C /opt/maven \
    && rm -f /opt/maven/lib/guava-*.jar \
    && curl -fsSL "https://repo1.maven.org/maven2/com/google/guava/guava/${GUAVA_VERSION}/guava-${GUAVA_VERSION}.jar" -o "/opt/maven/lib/guava-${GUAVA_VERSION}.jar" \
    && printf '%s  %s\n' "${GUAVA_SHA256}" "/opt/maven/lib/guava-${GUAVA_VERSION}.jar" | sha256sum -c - \
    && printf '<?xml version="1.0" encoding="UTF-8"?>\n<settings xmlns="http://maven.apache.org/SETTINGS/1.2.0" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:schemaLocation="http://maven.apache.org/SETTINGS/1.2.0 https://maven.apache.org/xsd/settings-1.2.0.xsd">\n</settings>\n' > /opt/maven/conf/settings.xml \
    && curl -fsSL "https://services.gradle.org/distributions/gradle-${GRADLE_VERSION}-bin.zip" -o /tmp/dl/gradle.zip \
    && printf '%s  %s\n' "${GRADLE_SHA256}" "/tmp/dl/gradle.zip" | sha256sum -c - \
    && unzip -q /tmp/dl/gradle.zip -d /tmp/dl/gradle-unpack \
    && mv "/tmp/dl/gradle-unpack/gradle-${GRADLE_VERSION}"/* /opt/gradle/ \
    && curl -fsSL "https://github.com/pmd/pmd/releases/download/pmd_releases/${PMD_VERSION}/pmd-dist-${PMD_VERSION}-bin.zip" -o /tmp/dl/pmd.zip \
    && printf '%s  %s\n' "${PMD_SHA256}" "/tmp/dl/pmd.zip" | sha256sum -c - \
    && unzip -q /tmp/dl/pmd.zip -d /tmp/dl/pmd-unpack \
    && mv "/tmp/dl/pmd-unpack/pmd-bin-${PMD_VERSION}" /opt/qa11x-java/pmd \
    && curl -fsSL "https://github.com/checkstyle/checkstyle/releases/download/checkstyle-${CHECKSTYLE_VERSION}/checkstyle-${CHECKSTYLE_VERSION}-all.jar" -o /opt/qa11x-java/checkstyle/checkstyle.jar \
    && printf '%s  %s\n' "${CHECKSTYLE_SHA256}" "/opt/qa11x-java/checkstyle/checkstyle.jar" | sha256sum -c - \
    && curl -fsSL "https://github.com/spotbugs/spotbugs/releases/download/${SPOTBUGS_VERSION}/spotbugs-${SPOTBUGS_VERSION}.tgz" -o /tmp/dl/spotbugs.tgz \
    && printf '%s  %s\n' "${SPOTBUGS_SHA256}" "/tmp/dl/spotbugs.tgz" | sha256sum -c - \
    && mkdir -p /opt/qa11x-java/spotbugs \
    && tar -xzf /tmp/dl/spotbugs.tgz --strip-components=1 -C /opt/qa11x-java/spotbugs \
    && curl -fsSL "https://repo1.maven.org/maven2/com/h3xstream/findsecbugs/findsecbugs-plugin/${FINDSECBUGS_VERSION}/findsecbugs-plugin-${FINDSECBUGS_VERSION}.jar" -o "/opt/qa11x-java/spotbugs/plugin/findsecbugs-plugin-${FINDSECBUGS_VERSION}.jar" \
    && printf '%s  %s\n' "${FINDSECBUGS_SHA256}" "/opt/qa11x-java/spotbugs/plugin/findsecbugs-plugin-${FINDSECBUGS_VERSION}.jar" | sha256sum -c - \
    && rm -rf /tmp/dl

FROM eclipse-temurin:${JAVA_VERSION}-jdk-noble

ARG JAVA_VERSION=25

SHELL ["/bin/bash", "-euo", "pipefail", "-c"]

ENV HOME="/tmp" \
    MAVEN_HOME="/opt/maven" \
    GRADLE_HOME="/opt/gradle" \
    GRADLE_USER_HOME="/gradle/cache" \
    MAVEN_OPTS="-Duser.home=/tmp -Dmaven.repo.local=/m2/repository" \
    JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75.0 -Djava.io.tmpdir=/tmp" \
    PATH="/opt/maven/bin:/opt/gradle/bin:/usr/local/bin:$PATH"

WORKDIR /workspace

RUN DEBIAN_FRONTEND=noninteractive apt-get update -qq \
    && DEBIAN_FRONTEND=noninteractive apt-get -y dist-upgrade \
    && DEBIAN_FRONTEND=noninteractive apt-get -y install --no-install-recommends --no-install-suggests \
        ca-certificates tzdata curl git bash \
    && apt-get clean \
    && DEBIAN_FRONTEND=noninteractive apt-get -y autoremove --purge \
    && rm -rf /var/lib/apt/lists/* /var/cache/apt/archives/* /root/.cache /tmp/*

COPY --from=tools-downloader /opt/maven /opt/maven
COPY --from=tools-downloader /opt/gradle /opt/gradle
COPY --from=tools-downloader /opt/qa11x-java /opt/qa11x-java

RUN printf '#!/usr/bin/env bash\nexec /opt/qa11x-java/pmd/bin/pmd "$@"\n' > /usr/local/bin/pmd \
    && printf '#!/usr/bin/env bash\nexec java -jar /opt/qa11x-java/checkstyle/checkstyle.jar "$@"\n' > /usr/local/bin/checkstyle \
    && printf '#!/usr/bin/env bash\nexec /opt/qa11x-java/spotbugs/bin/spotbugs "$@"\n' > /usr/local/bin/spotbugs \
    && chmod 0755 /usr/local/bin/pmd /usr/local/bin/checkstyle /usr/local/bin/spotbugs \
    && groupadd -g 10001 appgroup \
    && useradd -u 10001 -g appgroup -m -d /home/appuser -s /usr/sbin/nologin appuser \
    && mkdir -p /workspace /m2/repository /gradle/cache \
    && chmod -R a+rX /opt/maven /opt/gradle /opt/qa11x-java /usr/local/bin /m2 /gradle \
    && chown -R 10001:10001 /workspace /m2 /gradle /home/appuser \
    && rm -rf /root/.cache \
    && find /tmp -mindepth 1 -delete

HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD java -version >/dev/null 2>&1 && mvn --version >/dev/null && GRADLE_USER_HOME=/tmp/gradle gradle --version >/dev/null || exit 1

ARG BUILD_DATE=""
LABEL org.opencontainers.image.authors="Jesus Palencia <sinfallas@gmail.com> (Creado en Tecno Consultores)" \
      org.opencontainers.image.title="sinfallas/base-java" \
      org.opencontainers.image.description="Hardened non-root Temurin JDK ${JAVA_VERSION} LTS QA-11X v3.0 runner with Maven 3.9, Gradle 9, PMD, Checkstyle, and SpotBugs+FindSecBugs" \
      org.opencontainers.image.source="https://github.com/tecno-consultores/base-java" \
      org.opencontainers.image.url="https://hub.docker.com/r/sinfallas/base-java" \
      org.opencontainers.image.licenses="GPL-2.0-only" \
      org.opencontainers.image.version="${JAVA_VERSION}" \
      org.opencontainers.image.created="${BUILD_DATE}"

USER 10001:10001
CMD ["/bin/bash"]
