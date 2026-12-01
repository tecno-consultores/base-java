# sinfallas/base-java

**Non-Root Ephemeral Java & Spring Boot QA / DevSecOps Docker Image for [`QA-11X`](https://github.com/tecno-consultores/qa-11x) (`Rule Zero` Compliant).**

[![License: GPL v2](https://img.shields.io/badge/License-GPL--2.0--only-blue.svg)](LICENSE)
[![Docker Pulls](https://img.shields.io/docker/pulls/sinfallas/base-java)](https://hub.docker.com/r/sinfallas/base-java)
[![Rule Zero: Ephemeral Docker](https://img.shields.io/badge/Rule%20Zero-Non--Root%20%7C%20Offline--Ready-0db7ed)](https://github.com/tecno-consultores/qa-11x)
[![Multi-Arch](https://img.shields.io/badge/Arch-linux%2Famd64%20%7C%20linux%2Farm64-informational)](#supported-tags--architectures)
[![Trivy Scan](https://img.shields.io/badge/Trivy-HIGH%2FCRITICAL%20%3D%200-brightgreen)](#security--rule-zero-guarantees)

`sinfallas/base-java` is the official zero-host-contamination Java & Spring Boot execution environment for the **QA-11X** standard. It packages Eclipse Temurin LTS JDKs alongside Apache Maven 3.9, Gradle 9, standalone SAST/style CLIs verified against `trivy-java-db`, strict compiler/style gates, JaCoCo XML coverage, incremental PITest mutation testing, database migration verification, and CycloneDX SBOM generation—engineered to run deterministically under arbitrary non-root UIDs (`-u "$(id -u):$(id -g)"`) and air-gapped networks (`--network none`).

---

## 📦 Pre-Baked Tooling Matrix

| Layer (QA-11X Pyramid) | Tool / Component | Purpose in `FULL_11X` / `standard` |
| :--- | :--- | :--- |
| **JDK & Build Systems** | `Temurin JDK` (`21`, `25`), `Maven 3.9`, `Gradle 9` | Strict compilation (`javac -Xlint:all -Werror`) and offline builds (`mvn -o` / `gradle --offline`) |
| **L1–L2: SAST & Complexity** | Standalone CLIs (`/opt/qa11x-java`) + Maven/Gradle plugins (`Checkstyle`, `PMD`, `SpotBugs` + `FindSecBugs`) | Enforces code style, OWASP/STIG bytecode vulnerability scanning, and `CognitiveComplexity` gates (retaining only standalone components passing `trivy-java-db = 0`) |
| **L3: Coverage (`>= 95%`)** | `JUnit 5`, `Mockito`, `JaCoCo` (project plugin) | Generates `jacoco.xml` for QA-11X Cobertura normalization (`normalize_jacoco_cobertura.py`) and `>= 95%` gates |
| **L4: DB Parity (Optional)** | `Flyway` / `Liquibase` + `Hibernate Validate` | Schema migration parity & entity validation against `postgres:17-alpine` RLS policies |
| **L5: SCA & Supply Chain** | `cyclonedx-maven-plugin` / `cyclonedx-gradle-plugin` | Deterministic dependency graph auditing and CycloneDX `bom.json` generation |
| **L8: Mutation (`MSI >= 80%`)** | `PITest` (`pitest-maven` / JUnit 5 plugin) | Incremental AST/SCM diff-scoped bytecode mutation testing (`scmMutation` / filtered `targetClasses`) |

---

## 🏷️ Supported Tags & Architectures

Built for **`linux/amd64`** and **`linux/arm64`** with continuous vulnerability gating (`Trivy HIGH/CRITICAL = 0`, including `trivy-java-db`):

* `sinfallas/base-java:25` / `sinfallas/base-java:latest` (`Dockerfile-25`) — Eclipse Temurin JDK 25 LTS (supported through Sep 2030) + Maven 3.9 + Gradle 9 + QA-11X tooling.
* `sinfallas/base-java:21` (`Dockerfile-21`) — Eclipse Temurin JDK 21 LTS (supported through Sep 2029) + Maven 3.9 + Gradle 9 + QA-11X tooling.

---

## ⚡ Quickstart (`Rule Zero` Ephemeral Execution)

Nothing is installed on your workstation. Mount your workspace, map your host UID/GID so `target/` or `build/` artifacts never pollute permissions, and execute hermetically:

### 1. Pre-Fetch Dependencies & Plugins (Online Warm-Up)

Populate a local Maven or Gradle cache once before switching to `--network none`:

```bash
# Maven warm-up
docker run --rm --restart=no \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e MAVEN_OPTS="-Duser.home=/tmp -Dmaven.repo.local=/m2/repository" \
  -v "$(pwd):/workspace" \
  -v "${HOME}/.cache/qa-11x-m2:/m2/repository" \
  -w /workspace \
  sinfallas/base-java:25 \
  mvn dependency:go-offline test-compile

# Gradle warm-up
docker run --rm --restart=no \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e GRADLE_USER_HOME=/gradle/cache \
  -v "$(pwd):/workspace" \
  -v "${HOME}/.cache/qa-11x-gradle:/gradle/cache" \
  -w /workspace \
  sinfallas/base-java:25 \
  gradle classes testClasses --no-daemon
```

### 2. Air-Gapped SAST, Checkstyle, PMD & SpotBugs (`--network none`)

```bash
docker run --rm --restart=no --network none --read-only \
  --tmpfs /tmp:rw,exec,nosuid,nodev \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e MAVEN_OPTS="-Duser.home=/tmp -Dmaven.repo.local=/m2/repository" \
  -v "$(pwd):/workspace" \
  -v "${HOME}/.cache/qa-11x-m2:/m2/repository:ro" \
  -w /workspace \
  sinfallas/base-java:25 \
  mvn -o -B checkstyle:check pmd:check spotbugs:check
```

### 3. Unit Tests & JaCoCo Coverage (`>= 95%` Gate)

```bash
# Maven offline test + JaCoCo XML report
docker run --rm --restart=no --network none --read-only \
  --tmpfs /tmp:rw,exec,nosuid,nodev \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e MAVEN_OPTS="-Duser.home=/tmp -Dmaven.repo.local=/m2/repository" \
  -v "$(pwd):/workspace" \
  -v "${HOME}/.cache/qa-11x-m2:/m2/repository:ro" \
  -w /workspace \
  sinfallas/base-java:25 \
  mvn -o -B test jacoco:report

# Gradle offline alternative (with writable copied or volume cache)
docker run --rm --restart=no --network none --read-only \
  --tmpfs /tmp:rw,exec,nosuid,nodev \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e GRADLE_USER_HOME=/gradle/cache \
  -v "$(pwd):/workspace" \
  -v "${HOME}/.cache/qa-11x-gradle:/gradle/cache" \
  -w /workspace \
  sinfallas/base-java:25 \
  gradle test jacocoTestReport --offline --no-daemon
```

### 4. Incremental Mutation Testing (`PITest` SCM / Blast-Radius Mode)

Prevent CI bottlenecks on large enterprise services by mutating only modified classes in the current diff (`MSI >= 80%`):

```bash
docker run --rm --restart=no --network none --read-only \
  --tmpfs /tmp:rw,exec,nosuid,nodev \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e MAVEN_OPTS="-Duser.home=/tmp -Dmaven.repo.local=/m2/repository" \
  -v "$(pwd):/workspace" \
  -v "${HOME}/.cache/qa-11x-m2:/m2/repository:ro" \
  -w /workspace \
  sinfallas/base-java:25 \
  mvn -o -B org.pitest:pitest-maven:scmMutationCoverage \
    -DoriginBranch=origin/main \
    -DmutationThreshold=80
```

### 5. Supply-Chain Audit & CycloneDX SBOM

```bash
docker run --rm --restart=no --network none --read-only \
  --tmpfs /tmp:rw,exec,nosuid,nodev \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e MAVEN_OPTS="-Duser.home=/tmp -Dmaven.repo.local=/m2/repository" \
  -v "$(pwd):/workspace" \
  -v "${HOME}/.cache/qa-11x-m2:/m2/repository:ro" \
  -w /workspace \
  sinfallas/base-java:25 \
  mvn -B -nsu org.cyclonedx:cyclonedx-maven-plugin:makeAggregateBom
```

---

## 🔧 Critical Environment Variables for Offline & Non-Root Mode

To guarantee smooth execution under `-u "$(id -u):$(id -g)"` with `--network none` and workstation anti-freeze constraints (`QA_MAX_CONCURRENT_CONTAINERS=1`), the image standardizes the following variables:

| Variable | Recommended Value | Rationale |
| :--- | :--- | :--- |
| `HOME` | `/tmp` | Prevents JVM/Maven/Gradle user-home lookup failures under arbitrary unprivileged host UIDs. |
| `MAVEN_HOME` / `GRADLE_HOME` | `/opt/maven` / `/opt/gradle` | World-readable tool distributions pinned with cryptographic SHA-512/SHA-256 verification. |
| `MAVEN_OPTS` | `"-Duser.home=/tmp -Dmaven.repo.local=/m2/repository"` | Redirects Maven settings/locks to `/tmp` and points dependency resolution to a pre-warmed `:ro` cache for `mvn -o`. |
| `GRADLE_USER_HOME` | `/gradle/cache` | Isolates Gradle wrapper, lockfiles, and dependency cache for deterministic `gradle --offline --no-daemon` runs. |
| `JAVA_TOOL_OPTIONS` | `"-XX:MaxRAMPercentage=75.0 -Djava.io.tmpdir=/tmp"` | Bounds JVM heap consumption inside container memory limits and directs temp files to `/tmp` in `--read-only` containers. |

---

## 🛡️ Security & Rule Zero Guarantees

* **Zero Host Pollution:** No local JDKs, Maven installations, Gradle daemons, or global `~/.m2` clutter left running on developer machines.
* **Non-Root by Design:** Runs by default as `10001:10001` (`appuser`). World-readable JDK and build tool distributions under `/opt` execute cleanly under any host UID/GID without root escalation.
* **STIG / OWASP SAST Ready:** Built to enforce `FindSecBugs` and QA-11X static gates blocking unsafe deserialization (`ObjectInputStream`), concatenated SQL (`JdbcTemplate`), XXE, and Spring actuator misconfigurations.
* **Zero High/Critical CVEs:** Continuously scanned with Aqua Trivy (`HIGH,CRITICAL = 0`, including `trivy-java-db`) as a blocking gate before image publication.

---

## 🛠️ Local Build & Trivy Certification

```bash
# Build, run offline/read-only smoke validation, and run Trivy gate locally without pushing
./build.sh --local

# Or build a specific Dockerfile manually (e.g., Temurin JDK 25)
DOCKER_BUILDKIT=1 docker build -f Dockerfile-25 -t sinfallas/base-java:25 -t sinfallas/base-java:latest .

# Certify zero HIGH/CRITICAL vulnerabilities (Rule Zero gate)
docker run --rm \
  -v /var/run/docker.sock:/var/run/docker.sock:ro \
  -v qa11x_trivy_cache:/root/.cache/trivy \
  aquasec/trivy:0.76.2@sha256:8f6bb947dbc528902e11f2f5be52f7b519f6a39d5d148f41166f2040499768fb image \
  --severity HIGH,CRITICAL \
  --ignore-unfixed \
  --exit-code 1 \
  sinfallas/base-java:latest
```

---

## 📄 Author, Copyright & License

* **Author:** Jesus Palencia (`<sinfallas@gmail.com>`)
* **Copyright:** `Copyright (C) 2026 Jesus Palencia <sinfallas@gmail.com> (Creado en Tecno Consultores)`
* **License:** Distributed under the [GNU General Public License v2.0 (`GPL-2.0-only`)](LICENSE).
