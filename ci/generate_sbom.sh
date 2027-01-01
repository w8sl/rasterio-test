#!/usr/bin/env bash
# Generate a CycloneDX SBOM describing the C libraries compiled into the wheel.
# Reads version variables from ci/config.sh (sourced, not executed) and writes
# rasterio/sbom.json which is shipped inside every wheel via package-data.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG="${SCRIPT_DIR}/config.sh"

# Source only the version-variable block (everything before BUILD_PREFIX=)
eval "$(sed -n '/^PROJ_VERSION=/,/^BUILD_PREFIX=/p' "$CONFIG" | grep -v '^BUILD_PREFIX=')"

TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
SERIAL=$(git -C "${SCRIPT_DIR}/.." rev-parse --short HEAD 2>/dev/null || echo "unknown")

cat > "${SCRIPT_DIR}/../rasterio/sbom.json" <<EOF
{
  "bomFormat": "CycloneDX",
  "specVersion": "1.6",
  "serialNumber": "urn:uuid:${SERIAL}",
  "version": 1,
  "metadata": {
    "timestamp": "${TIMESTAMP}",
    "tools": [{ "vendor": "rasterio", "name": "generate_sbom.sh", "version": "1.0" }],
    "component": {
      "type": "library",
      "name": "rasterio",
      "description": "Bundled C dependencies compiled into this wheel"
    }
  },
  "components": [
EOF

# Helper: emit one component entry
emit() {
  local name="$1" version="$2" purl_extra="${3:-}"
  cat <<ENTRY
    {
      "type": "library",
      "name": "${name}",
      "version": "${version}",
      "purl": "pkg:generic/${name}@${version}${purl_extra}"
    },
ENTRY
}

emit "gdal"        "${GDAL_VERSION}"
emit "proj"        "${PROJ_VERSION}"
emit "geos"        "${GEOS_VERSION}"
emit "sqlite3"     "${SQLITE_VERSION}"
emit "openssl"     "${OPENSSL_VERSION}"
emit "curl"        "${CURL_VERSION}"
emit "zlib"        "${ZLIB_VERSION}"
emit "tiff"        "${TIFF_VERSION}"
emit "nghttp2"     "${NGHTTP2_VERSION}"
emit "lerc"        "${LERC_VERSION}"
emit "libwebp"     "${LIBWEBP_VERSION}"
emit "zstd"        "${ZSTD_VERSION}"
emit "libpng"      "${LIBPNG_VERSION}"
emit "openjpeg"    "${OPENJPEG_VERSION}"
emit "giflib"      "${GIFLIB_VERSION}"
emit "json-c"      "${JSONC_VERSION}"
emit "xz"          "${XZ_VERSION}"
emit "lcms2"       "${LCMS2_VERSION}"
emit "hdf5"        "${HDF5_VERSION}"
emit "libaec"      "${LIBAEC_VERSION}"
emit "netcdf-c"    "${NETCDF_VERSION}"
emit "blosc"       "${BLOSC_VERSION}"
emit "pcre2"       "${PCRE_VERSION}"
emit "expat"       "${EXPAT_VERSION}"
emit "libdeflate"  "${LIBDEFLATE_VERSION}"
emit "libjpeg-turbo" "${JPEGTURBO_VERSION}"

# Remove trailing comma from last entry and close JSON
sed -i '$ s/,$//' "${SCRIPT_DIR}/../rasterio/sbom.json"
echo "  ]" >> "${SCRIPT_DIR}/../rasterio/sbom.json"
echo "}"   >> "${SCRIPT_DIR}/../rasterio/sbom.json"

echo "SBOM written to rasterio/sbom.json ($(wc -l < "${SCRIPT_DIR}/../rasterio/sbom.json") lines)"
