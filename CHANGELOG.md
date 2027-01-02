# Changelog

All notable changes to `sinfallas/base-java` are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.1.1] - 2027-01-02

### Changed
- Relicensed repository definitions, `Dockerfile`, `build.sh`, `README.md`, and `DOCKERHUB.md` from `GPL-2.0-only` to `MIT` (`org.opencontainers.image.licenses="MIT"`).
- Added explicit **Third-Party Image Software Notice** documenting upstream Eclipse Temurin (`GPL-2.0-with-classpath-exception`), Maven/Gradle/Guava (`Apache-2.0`), PMD (BSD-style), Checkstyle/SpotBugs (`LGPL-2.1`), and FindSecBugs (`LGPL-3.0`) licenses.

## [1.1.0] - 2026-12-31

### Added
- Added standalone Docker Hub overview (`DOCKERHUB.md`).

### Changed
- Bumped `GRADLE_VERSION` `9.9.3` → `9.9.4` with verified official SHA-256 in `Dockerfile`.
- Restored executable mode (`+x`) on `build.sh`.
- Migrated legacy `changelog` to Keep a Changelog format (`CHANGELOG.md`).

## [2026-12-02]

### Changed
- Unified `Dockerfile-21` and `Dockerfile-25` into a single parameterized `Dockerfile` + `docker-bake.hcl` matrix (`21`, `25`, `latest`).

### Added
- Added FindSecBugs negative fixture validation, Gradle 9 offline smoke suite (`example-gradle/`), and `linux/arm64` validation.

## [2026-12-01]

### Added
- Initial hardened non-root (`10001:10001`) Eclipse Temurin JDK `21`/`25` LTS QA-11X v3.0 images with SHA-512/SHA-256 verified Maven `3.9`, Gradle `9`, PMD, Checkstyle, and SpotBugs + FindSecBugs.
- Added `build.sh` with `--local` mode, Maven warm-up, air-gapped read-only smoke test over `example/`, and Trivy `0.76.2` (`trivy-java-db`, `HIGH,CRITICAL = 0`) gate.
