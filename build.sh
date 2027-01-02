#!/usr/bin/env bash
# Made by Sinfallas <sinfallas@gmail.com>
# SPDX-License-Identifier: MIT
# License: MIT

set -euo pipefail

if [[ "$EUID" -eq 0 ]]; then
  printf '\033[0;31mERROR: NO debe ejecutarse como root.\033[0m\n' >&2
  exit 1
fi

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

readonly IMAGE_NAME="sinfallas/base-java"
readonly BUILDER_NAME="${BUILDER_NAME:-container-builder}"
readonly BAKE_FILE="${SCRIPT_DIR}/docker-bake.hcl"
readonly DEFAULT_VERSIONS=(21 25)
readonly LATEST_VERSION="${LATEST_VERSION:-25}"
readonly PLATFORMS="${PLATFORMS:-linux/arm64,linux/amd64}"
readonly TRIVY_IMAGE="aquasec/trivy:0.76.2@sha256:8f6bb947dbc528902e11f2f5be52f7b519f6a39d5d148f41166f2040499768fb"
readonly TRIVY_DB_REPOS="public.ecr.aws/aquasecurity/trivy-db:2,ghcr.io/aquasecurity/trivy-db:2,mirror.gcr.io/aquasec/trivy-db:2"
readonly TRIVY_JAVA_DB_REPOS="public.ecr.aws/aquasecurity/trivy-java-db:1,ghcr.io/aquasecurity/trivy-java-db:1,mirror.gcr.io/aquasec/trivy-java-db:1"

LOCAL_ONLY=0
VALIDATE_ONLY=0
ARM64_CHECK=0
PRINT_ONLY=0
CHECK_ONLY=0
BAKE_JOBS="${BAKE_JOBS:-2}"
SELECTED_VERSIONS=()

usage() {
  cat <<EOF
Uso: ${BASH_SOURCE[0]} [opciones] [versiones...]

Opciones:
  --local          Compila en plataforma local, valida Maven + Gradle + FindSecBugs negativo + Trivy y etiqueta localmente sin publicar.
  --validate-only  Compila y valida example/ + example-gradle/ + Trivy sin etiquetar ni publicar.
  --arm64-check    Compila y valida linux/arm64 (JDK ${LATEST_VERSION}) sin publicar.
  --print          Muestra el plan resuelto de docker-bake.hcl y sale.
  --check          Ejecuta docker buildx bake --check y trivy config sobre Dockerfile.
  -j, --jobs N     Concurrencia máxima de Bake (por defecto: ${BAKE_JOBS}).
  -h, --help       Muestra esta ayuda.

Versiones soportadas (opcional, por defecto todas): ${DEFAULT_VERSIONS[*]}
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --local)
      LOCAL_ONLY=1
      shift
      ;;
    --validate-only)
      VALIDATE_ONLY=1
      shift
      ;;
    --arm64-check)
      ARM64_CHECK=1
      shift
      ;;
    --print)
      PRINT_ONLY=1
      shift
      ;;
    --check)
      CHECK_ONLY=1
      shift
      ;;
    -j | --jobs)
      if [[ $# -lt 2 || ! "$2" =~ ^[1-9][0-9]*$ ]]; then
        printf '\033[0;31mERROR: --jobs requiere un entero positivo.\033[0m\n' >&2
        exit 1
      fi
      BAKE_JOBS="$2"
      shift 2
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    21 | 25)
      SELECTED_VERSIONS+=("$1")
      shift
      ;;
    java-21 | java-25)
      SELECTED_VERSIONS+=("${1#java-}")
      shift
      ;;
    *)
      printf '\033[0;31mERROR: Opción o versión desconocida: %s\033[0m\n' "$1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

if [[ "${#SELECTED_VERSIONS[@]}" -eq 0 ]]; then
  SELECTED_VERSIONS=("${DEFAULT_VERSIONS[@]}")
fi

JAVA_VERSIONS_CSV="$(IFS=,; printf '%s' "${SELECTED_VERSIONS[*]}")"
readonly LOCAL_ONLY VALIDATE_ONLY ARM64_CHECK PRINT_ONLY CHECK_ONLY BAKE_JOBS JAVA_VERSIONS_CSV

case "$(uname -m)" in
  x86_64 | amd64) HOST_PLATFORM="linux/amd64" ;;
  aarch64 | arm64) HOST_PLATFORM="linux/arm64" ;;
  *)
    printf '\033[0;31mERROR: Arquitectura de host no soportada: %s.\033[0m\n' "$(uname -m)" >&2
    exit 1
    ;;
esac
readonly HOST_PLATFORM

CREATED_BUILDER=0
ACTIVE_TMP_DIR=""
limpiar_recursos_temporales() {
  local v
  for v in "${SELECTED_VERSIONS[@]}"; do
    docker image rm -f "${IMAGE_NAME}:validate-${v}" >/dev/null 2>&1 || true
  done
  docker image rm -f "${IMAGE_NAME}:validate-arm64-${LATEST_VERSION}" >/dev/null 2>&1 || true
  if [[ -n "$ACTIVE_TMP_DIR" && -d "$ACTIVE_TMP_DIR" ]]; then
    rm -rf "$ACTIVE_TMP_DIR" >/dev/null 2>&1 || true
  fi
  if [[ "$CREATED_BUILDER" -eq 1 ]]; then
    docker buildx rm -f "$BUILDER_NAME" >/dev/null 2>&1 || true
    CREATED_BUILDER=0
  fi
}
trap limpiar_recursos_temporales EXIT

if ! docker info >/dev/null 2>&1 || ! docker buildx version >/dev/null 2>&1; then
  printf '\033[0;31mERROR: Docker o docker buildx no están disponibles.\033[0m\n' >&2
  exit 1
fi

if [[ ! -f "${SCRIPT_DIR}/Dockerfile" || ! -f "$BAKE_FILE" || ! -f "${SCRIPT_DIR}/example/pom.xml" || ! -f "${SCRIPT_DIR}/example-gradle/build.gradle" ]]; then
  printf '\033[0;31mERROR: Faltan Dockerfile, docker-bake.hcl, example/ o example-gradle/ en %s.\033[0m\n' "$SCRIPT_DIR" >&2
  exit 1
fi

CURRENT_DATE="${BUILD_DATE:-$(date -u +'%Y-%m-%dT%H:%M:%SZ')}"
readonly CURRENT_DATE

auditar_trivy_config() {
  printf '\033[1;33m==> Auditando Dockerfile con Trivy config...\033[0m\n'
  docker run --rm --restart=no --network none \
    -v "${SCRIPT_DIR}:/src:ro" \
    "$TRIVY_IMAGE" config \
    --file-patterns 'dockerfile:^Dockerfile.*$' \
    --severity HIGH,CRITICAL \
    --exit-code 1 \
    /src
}

if [[ "$PRINT_ONLY" -eq 1 ]]; then
  env IMAGE_NAME="$IMAGE_NAME" BUILD_DATE="$CURRENT_DATE" HOST_PLATFORM="$HOST_PLATFORM" \
    PLATFORMS="$PLATFORMS" JAVA_VERSIONS="$JAVA_VERSIONS_CSV" LATEST_VERSION="$LATEST_VERSION" \
    docker buildx bake --file "$BAKE_FILE" --print validate validate-arm64 release
  exit 0
fi

if [[ "$CHECK_ONLY" -eq 1 ]]; then
  env IMAGE_NAME="$IMAGE_NAME" BUILD_DATE="$CURRENT_DATE" HOST_PLATFORM="$HOST_PLATFORM" \
    PLATFORMS="$PLATFORMS" JAVA_VERSIONS="$JAVA_VERSIONS_CSV" LATEST_VERSION="$LATEST_VERSION" \
    docker buildx bake --file "$BAKE_FILE" --check validate release
  auditar_trivy_config
  exit 0
fi

asegurar_builder() {
  local platforms_info
  if ! docker buildx inspect "$BUILDER_NAME" >/dev/null 2>&1; then
    docker buildx create --name "$BUILDER_NAME" --driver docker-container --bootstrap >/dev/null
    CREATED_BUILDER=1
  fi
  platforms_info="$(docker buildx inspect --bootstrap "$BUILDER_NAME")"
  if [[ "$platforms_info" != *"linux/arm64"* || "$platforms_info" != *"linux/amd64"* ]]; then
    docker run --privileged --rm tonistiigi/binfmt --install all
    docker buildx inspect --bootstrap "$BUILDER_NAME" >/dev/null
  fi
}

validar_imagen() {
  local java_ver="$1"
  local test_tag="$2"
  local expected_arch="${3:-}"
  local host_uid host_gid source_label tmp_dir expected_major_bytecode
  host_uid="$(id -u)"
  host_gid="$(id -g)"
  expected_major_bytecode="$((java_ver + 44))"

  printf '\033[1;33m==> Validando %s (JDK %s, bytecode %s, Maven + Gradle + FindSecBugs negativo)...\033[0m\n' "$test_tag" "$java_ver" "$expected_major_bytecode"
  source_label="$(docker image inspect --format '{{index .Config.Labels "org.opencontainers.image.source"}}' "$test_tag")"
  if [[ "$source_label" != "https://github.com/tecno-consultores/base-java" ]]; then
    printf '\033[0;31mERROR: Label oci.source inesperado: %s\033[0m\n' "$source_label" >&2
    exit 1
  fi

  docker run --rm --restart=no --network none --read-only \
    --tmpfs /tmp:rw,exec,nosuid,nodev \
    -e "EXPECTED_JAVA=${java_ver}" \
    -e "EXPECTED_ARCH=${expected_arch}" \
    "$test_tag" bash -euo pipefail -c '
      [[ "$(id -u)" -eq 10001 ]]
      if [[ -n "${EXPECTED_ARCH}" ]]; then
        [[ "$(uname -m)" == "${EXPECTED_ARCH}" ]]
      fi
      java -version 2>&1 | grep -q "\"${EXPECTED_JAVA}\."
      mvn --version >/dev/null
      GRADLE_USER_HOME=/tmp/gradle gradle --version >/dev/null
      pmd --version >/dev/null
      checkstyle --version >/dev/null
      spotbugs -version >/dev/null
      spotbugs -textui -showPlugins | grep -q "com.h3xstream.findsecbugs"
    '

  tmp_dir="$(mktemp -d)"
  ACTIVE_TMP_DIR="$tmp_dir"
  mkdir -p "${tmp_dir}/work" "${tmp_dir}/m2" "${tmp_dir}/gradle-work" "${tmp_dir}/gradle-cache"
  cp -a "${SCRIPT_DIR}/example/." "${tmp_dir}/work/"
  cp -a "${SCRIPT_DIR}/example-gradle/." "${tmp_dir}/gradle-work/"

  # 1. Warm-up Maven cache online (compiled with target release == java_ver)
  docker run --rm --restart=no \
    -u "${host_uid}:${host_gid}" \
    -e HOME=/tmp \
    -e MAVEN_OPTS="-Duser.home=/tmp -Dmaven.repo.local=/m2/repository" \
    -v "${tmp_dir}/work:/workspace" \
    -v "${tmp_dir}/m2:/m2/repository" \
    -w /workspace \
    "$test_tag" \
    bash -euo pipefail -c "
      mvn -B -Dqa.java.release=${java_ver} dependency:go-offline test jacoco:report checkstyle:check pmd:check spotbugs:check \
        org.pitest:pitest-maven:mutationCoverage \
        org.cyclonedx:cyclonedx-maven-plugin:makeAggregateBom
      rm -rf /workspace/target
    "

  # 2. Air-gapped read-only Maven + SpotBugs (-exitcode) + FindSecBugs negative fixture
  docker run --rm --restart=no \
    --network none \
    --read-only \
    --tmpfs /tmp:rw,exec,nosuid,nodev \
    -u "${host_uid}:${host_gid}" \
    -e HOME=/tmp \
    -e MAVEN_OPTS="-Duser.home=/tmp -Dmaven.repo.local=/m2/repository" \
    -e "QA_JAVA_RELEASE=${java_ver}" \
    -e "EXPECTED_BYTECODE=${expected_major_bytecode}" \
    -e "HOST_ARCH=$(uname -m)" \
    -v "${tmp_dir}/work:/workspace" \
    -v "${tmp_dir}/m2:/m2/repository:ro" \
    -w /workspace \
    "$test_tag" \
    bash -euo pipefail -c '
      mvn -o -B "-Dqa.java.release=${QA_JAVA_RELEASE}" test jacoco:report
      [[ -s target/site/jacoco/jacoco.xml ]]
      grep -q "<report" target/site/jacoco/jacoco.xml
      javap -v target/classes/com/qa11x/smoke/DiscountCalculator.class | grep -q "major version: ${EXPECTED_BYTECODE}"
      mvn -o -B "-Dqa.java.release=${QA_JAVA_RELEASE}" checkstyle:check pmd:check spotbugs:check
      if [[ "$(uname -m)" == "${HOST_ARCH}" ]]; then
        mvn -o -B "-Dqa.java.release=${QA_JAVA_RELEASE}" org.pitest:pitest-maven:mutationCoverage
      fi
      # cyclonedx-maven-plugin declara @Mojo(requiresOnline=true) aunque ya estamos aislados en --network none
      mvn -B "-Dqa.java.release=${QA_JAVA_RELEASE}" org.cyclonedx:cyclonedx-maven-plugin:makeAggregateBom
      [[ -s target/bom.json ]]
      grep -q "CycloneDX" target/bom.json
      pmd check -d src/main/java -R category/java/bestpractices.xml --no-cache
      checkstyle -c checkstyle.xml src/main/java/com/qa11x/smoke/DiscountCalculator.java
      spotbugs -textui -exitcode target/classes

      # Prueba negativa FindSecBugs: código vulnerable debe fallar spotbugs -exitcode
      mkdir -p /tmp/neg-classes
      javac --release "${QA_JAVA_RELEASE}" -d /tmp/neg-classes negative_fixtures/VulnerableSample.java
      if spotbugs -textui -exitcode -effort:max -low /tmp/neg-classes >/dev/null 2>&1; then
        echo "ERROR: SpotBugs+FindSecBugs no falló con VulnerableSample.java" >&2
        exit 1
      fi
    '

  # 3. Warm-up Gradle 9 + air-gapped offline execution (example-gradle/)
  if [[ -z "$expected_arch" || "$expected_arch" == "$(uname -m)" ]]; then
    docker run --rm --restart=no \
      -u "${host_uid}:${host_gid}" \
      -e HOME=/tmp \
      -e GRADLE_USER_HOME=/gradle/cache \
      -v "${tmp_dir}/gradle-work:/workspace" \
      -v "${tmp_dir}/gradle-cache:/gradle/cache" \
      -w /workspace \
      "$test_tag" \
      gradle test jacocoTestReport --no-daemon "-PqaJavaRelease=${java_ver}"

    rm -rf "${tmp_dir}/gradle-work/build"
    docker run --rm --restart=no \
      --network none \
      --read-only \
      --tmpfs /tmp:rw,exec,nosuid,nodev \
      -u "${host_uid}:${host_gid}" \
      -e HOME=/tmp \
      -e GRADLE_USER_HOME=/gradle/cache \
      -v "${tmp_dir}/gradle-work:/workspace" \
      -v "${tmp_dir}/gradle-cache:/gradle/cache" \
      -w /workspace \
      "$test_tag" \
      bash -euo pipefail -c "
        gradle test jacocoTestReport --offline --no-daemon -PqaJavaRelease=${java_ver}
        [[ -s build/reports/jacoco/test/jacocoTestReport.xml ]]
        grep -q '<report' build/reports/jacoco/test/jacocoTestReport.xml
      "
  fi

  rm -rf "$tmp_dir"
  ACTIVE_TMP_DIR=""

  printf '\033[1;33m==> Auditando %s con Trivy + trivy-java-db (HIGH/CRITICAL = 0)...\033[0m\n' "$test_tag"
  docker run --rm --restart=no \
    -v /var/run/docker.sock:/var/run/docker.sock:ro \
    -v qa11x_trivy_cache:/root/.cache/trivy \
    "$TRIVY_IMAGE" image \
    --db-repository "$TRIVY_DB_REPOS" \
    --java-db-repository "$TRIVY_JAVA_DB_REPOS" \
    --severity HIGH,CRITICAL \
    --ignore-unfixed \
    --exit-code 1 \
    "$test_tag"
}

asegurar_builder
auditar_trivy_config

if [[ "$ARM64_CHECK" -eq 1 ]]; then
  printf '\033[1;34m==> [ARM64] Compilando y validando JDK %s (linux/arm64)...\033[0m\n' "$LATEST_VERSION"
  env IMAGE_NAME="$IMAGE_NAME" BUILD_DATE="$CURRENT_DATE" HOST_PLATFORM="$HOST_PLATFORM" \
    PLATFORMS="$PLATFORMS" JAVA_VERSIONS="$JAVA_VERSIONS_CSV" LATEST_VERSION="$LATEST_VERSION" \
    docker buildx bake --builder "$BUILDER_NAME" --file "$BAKE_FILE" --jobs "$BAKE_JOBS" validate-arm64
  validar_imagen "$LATEST_VERSION" "${IMAGE_NAME}:validate-arm64-${LATEST_VERSION}" "aarch64"
  printf '\033[1;32m✔ Validación linux/arm64 completada con éxito.\033[0m\n'
  exit 0
fi

printf '\033[1;34m==> [1/3] Compilando JDK %s en %s con docker buildx bake (jobs=%s)...\033[0m\n' "${SELECTED_VERSIONS[*]}" "$HOST_PLATFORM" "$BAKE_JOBS"
env IMAGE_NAME="$IMAGE_NAME" BUILD_DATE="$CURRENT_DATE" HOST_PLATFORM="$HOST_PLATFORM" \
  PLATFORMS="$PLATFORMS" JAVA_VERSIONS="$JAVA_VERSIONS_CSV" LATEST_VERSION="$LATEST_VERSION" \
  docker buildx bake --builder "$BUILDER_NAME" --file "$BAKE_FILE" --jobs "$BAKE_JOBS" validate

printf '\033[1;34m==> [2/3] Validando JDK %s...\033[0m\n' "${SELECTED_VERSIONS[*]}"
for ver in "${SELECTED_VERSIONS[@]}"; do
  validar_imagen "$ver" "${IMAGE_NAME}:validate-${ver}"
done

if [[ "$LOCAL_ONLY" -eq 1 ]]; then
  for ver in "${SELECTED_VERSIONS[@]}"; do
    docker tag "${IMAGE_NAME}:validate-${ver}" "${IMAGE_NAME}:${ver}"
    if [[ "$ver" == "$LATEST_VERSION" ]]; then
      docker tag "${IMAGE_NAME}:validate-${ver}" "${IMAGE_NAME}:latest"
    fi
  done
  printf '\033[1;32m✔ Imágenes locales certificadas y etiquetadas (%s).\033[0m\n' "${SELECTED_VERSIONS[*]}"
  exit 0
fi

if [[ "$VALIDATE_ONLY" -eq 1 ]]; then
  printf '\033[1;32m✔ Validación local completada (--validate-only).\033[0m\n'
  exit 0
fi

printf '\033[1;34m==> [2.5/3] Validación previa linux/arm64 (JDK %s) antes de publicar...\033[0m\n' "$LATEST_VERSION"
env IMAGE_NAME="$IMAGE_NAME" BUILD_DATE="$CURRENT_DATE" HOST_PLATFORM="$HOST_PLATFORM" \
  PLATFORMS="$PLATFORMS" JAVA_VERSIONS="$JAVA_VERSIONS_CSV" LATEST_VERSION="$LATEST_VERSION" \
  docker buildx bake --builder "$BUILDER_NAME" --file "$BAKE_FILE" --jobs "$BAKE_JOBS" validate-arm64
validar_imagen "$LATEST_VERSION" "${IMAGE_NAME}:validate-arm64-${LATEST_VERSION}" "aarch64"

printf '\033[1;34m==> [3/3] Publicando JDK %s multi-arch (%s)...\033[0m\n' "${SELECTED_VERSIONS[*]}" "$PLATFORMS"
env IMAGE_NAME="$IMAGE_NAME" BUILD_DATE="$CURRENT_DATE" HOST_PLATFORM="$HOST_PLATFORM" \
  PLATFORMS="$PLATFORMS" JAVA_VERSIONS="$JAVA_VERSIONS_CSV" LATEST_VERSION="$LATEST_VERSION" \
  docker buildx bake --builder "$BUILDER_NAME" --file "$BAKE_FILE" --jobs "$BAKE_JOBS" --push release

printf '\033[1;32mfinalizado...\033[0m\n'
exit 0
