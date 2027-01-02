# sinfallas/base-java

[![Docker Pulls](https://img.shields.io/docker/pulls/sinfallas/base-java?style=flat&logo=docker&color=blue)](https://hub.docker.com/r/sinfallas/base-java)
[![Multi-Arch](https://img.shields.io/badge/Arch-linux%2Famd64%20%7C%20linux%2Farm64-informational)](https://hub.docker.com/r/sinfallas/base-java)
[![Non-Root](https://img.shields.io/badge/User-10001%3A10001%20non--root-brightgreen)](https://hub.docker.com/r/sinfallas/base-java)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://github.com/tecno-consultores/base-java/blob/main/LICENSE)
[![Docs](https://img.shields.io/badge/Docs-EN%20%7C%20ES-0db7ed)](https://docs-11x.tecnoconsultores.net/qa-11x/docker-images/)

A ready-to-use, non-root, multi-architecture **Java (Eclipse Temurin LTS)** container image preloaded with **Apache Maven `3.9`**, **Gradle `9`**, and standalone static analysis CLIs (**Checkstyle**, **PMD**, **SpotBugs + FindSecBugs**) — so you can compile, lint, test, and audit Java / Spring Boot projects without installing JDK, Maven, or Gradle on your host.

**Works 100% standalone** in any local project or CI/CD pipeline. It is also used as an official execution image by the [QA-11X](https://docs-11x.tecnoconsultores.net/qa-11x/) ecosystem, though **no QA-11X setup is required**.

---

## Quick Start (Standalone Usage)

### 1. Build and test a Maven project

```bash
docker run --rm \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e MAVEN_OPTS="-Duser.home=/tmp -Dmaven.repo.local=/m2/repository" \
  -v "$(pwd):/workspace" \
  -v "${HOME}/.m2/repository:/m2/repository" \
  -w /workspace \
  sinfallas/base-java:25 \
  mvn -B test
```

### 2. Build and test a Gradle project

```bash
docker run --rm \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e GRADLE_USER_HOME=/gradle/cache \
  -v "$(pwd):/workspace" \
  -v "${HOME}/.gradle:/gradle/cache" \
  -w /workspace \
  sinfallas/base-java:25 \
  gradle test --no-daemon
```

### 3. Optional: Air-gapped offline QA run (`--network none --read-only`)

After warming up your local Maven cache (`mvn dependency:go-offline test-compile`), run fully offline:

```bash
docker run --rm --restart=no --network none --read-only \
  --cap-drop=ALL --security-opt=no-new-privileges:true \
  --tmpfs /tmp:rw,exec,nosuid,nodev \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e MAVEN_OPTS="-Duser.home=/tmp -Dmaven.repo.local=/m2/repository" \
  -v "$(pwd):/workspace" \
  -v "${HOME}/.m2/repository:/m2/repository:ro" \
  -w /workspace \
  sinfallas/base-java:25 \
  mvn -o -B test jacoco:report
```

---

## Supported Tags & Architectures

| Tag | Temurin JDK / Base OS | Architectures | Channel |
| :--- | :--- | :--- | :--- |
| `latest`, `25` | Eclipse Temurin JDK `25` LTS (`noble`) | `linux/amd64`, `linux/arm64` | Current default LTS |
| `21` | Eclipse Temurin JDK `21` LTS (`noble`) | `linux/amd64`, `linux/arm64` | Previous LTS |

---

## What's Included

- **JDK & Build Systems:** Eclipse Temurin JDK `21` / `25` LTS, SHA-verified Apache Maven `3.9.16` (`/opt/maven`), SHA-verified Gradle `9.9.4` (`/opt/gradle`).
- **Standalone SAST & Style CLIs (`/opt/qa11x-java`):** `Checkstyle`, `PMD`, `SpotBugs`, and `FindSecBugs` (verified against `trivy-java-db` with 0 HIGH/CRITICAL CVEs).
- **Ecosystem Ready:** Works smoothly with JUnit 5, JaCoCo, PITest mutation testing, Flyway/Liquibase, and CycloneDX Maven/Gradle plugins.
- **Container Defaults:** `USER 10001:10001` (`appuser`), `WORKDIR /workspace`, `HOME=/tmp`, compatible with arbitrary `-u "$(id -u):$(id -g)"` and `--read-only`.

---

## Documentation, Source & Support

- **Full Standalone Guide, CI/CD & PITest Recipes:** [English](https://docs-11x.tecnoconsultores.net/qa-11x/docker-images/) · [Español](https://docs-11x.tecnoconsultores.net/es/qa-11x/docker-images/)
- **Docker Troubleshooting (UID/GID, caches & read-only tips):** [docs-11x.tecnoconsultores.net/qa-11x/docker-troubleshooting/](https://docs-11x.tecnoconsultores.net/qa-11x/docker-troubleshooting/)
- **Source Code, Dockerfile & Local Build Guide:** [github.com/tecno-consultores/base-java](https://github.com/tecno-consultores/base-java)
- **License:** [MIT](https://github.com/tecno-consultores/base-java/blob/main/LICENSE) — Copyright (C) 2026 Jesus Palencia (Tecno Consultores). Bundled OS packages and tools (`Temurin JDK` GPL-2.0-CE, `Maven`/`Gradle`/`Guava` Apache-2.0, `PMD` BSD-style, `Checkstyle`/`SpotBugs` LGPL-2.1, `FindSecBugs` LGPL-3.0) retain their respective upstream licenses; executing the container imposes no copyleft on your source code or outputs.
