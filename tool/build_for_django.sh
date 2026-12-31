#!/usr/bin/env bash
#
# Builds Flutter web and lays the result out into the Django project
# calendar-backend:
#   - index.html    -> calendar-backend/templates/<HTML_NAME>
#   - other files   -> calendar-backend/static_dir/<STATIC_SUBDIR>/
#
# The assets inside the bundle (JS, canvaskit, AssetManifest) are tied to
# --base-href, because Flutter generates those paths in dozens of files and in
# the binary AssetManifest.bin — replacing them by hand ({% static %}) cannot
# be reproduced. So the html keeps <base href="<BASE_URL>"> and Django serves
# the static files from static_dir.
#
# The base URL is set by the --base-url flag or the BASE_URL variable (below).
set -euo pipefail

usage() {
  cat <<'EOF'
Flutter web build laid out into a Django project.

Usage:
  ./tool/build_for_django.sh [options]

Options:
  --base-url URL         The prefix the build assets are served under (in
                         <base href>). A path (/app/, /static/flutter/) or a
                         full URL (https://cdn.example.com/flutter/). Slashes
                         are added. Default: /static/<static-subdir>/
  --static-subdir NAME   The subfolder inside static_dir. Default: flutter
  --html-name NAME       The template name inside templates.
                         Default: flutter_app.html
  --django-dir PATH      The path to the Django project. Default: ../calendar-backend
  --api-url URL          The API address (/api/... and the WebSocket go there).
                         Empty (the default) — requests to the same host as the
                         page: that is what works behind ngrok/a proxy and in
                         production on one domain. Passed into the build as
                         --dart-define=API_BASE_URL.
  -h, --help             Show this help

The values can also be set by environment variables (BASE_URL, STATIC_SUBDIR,
HTML_NAME, DJANGO_DIR, API_BASE_URL). An argument wins over a variable.

Examples:
  ./tool/build_for_django.sh
  ./tool/build_for_django.sh --base-url /app/
  ./tool/build_for_django.sh --static-subdir myapp --base-url /static/myapp/
  ./tool/build_for_django.sh --api-url http://127.0.0.1:8000
EOF
}

# ---- command line arguments (they win over environment variables) ----
ARG_BASE_URL=""
ARG_STATIC_SUBDIR=""
ARG_HTML_NAME=""
ARG_DJANGO_DIR=""
ARG_API_URL=""

while [ $# -gt 0 ]; do
  case "$1" in
    --base-url)      ARG_BASE_URL="${2:?--base-url needs a value}"; shift 2 ;;
    --static-subdir) ARG_STATIC_SUBDIR="${2:?--static-subdir needs a value}"; shift 2 ;;
    --html-name)     ARG_HTML_NAME="${2:?--html-name needs a value}"; shift 2 ;;
    --django-dir)    ARG_DJANGO_DIR="${2:?--django-dir needs a value}"; shift 2 ;;
    --api-url)       ARG_API_URL="${2:?--api-url needs a value}"; shift 2 ;;
    -h|--help)       usage; exit 0 ;;
    *) echo "!! Unknown argument: $1" >&2; echo >&2; usage >&2; exit 2 ;;
  esac
done

# The project root: the script lives in <project>/tool/, so it is the folder
# one level up.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# ---- settings: argument > environment variable > default ----
STATIC_SUBDIR="${ARG_STATIC_SUBDIR:-${STATIC_SUBDIR:-flutter}}"
HTML_NAME="${ARG_HTML_NAME:-${HTML_NAME:-flutter_app.html}}"
DJANGO_DIR="${ARG_DJANGO_DIR:-${DJANGO_DIR:-$PROJECT_DIR/../calendar-backend}}"
# BASE_URL: when set by neither an argument nor a variable, default from
# STATIC_SUBDIR.
BASE_URL="${ARG_BASE_URL:-${BASE_URL:-/static/$STATIC_SUBDIR/}}"
# API_BASE_URL: the app's API address. Empty = the same host as the page
# (relative requests) — exactly what is needed behind ngrok and in production.
API_BASE_URL="${ARG_API_URL:-${API_BASE_URL:-}}"
# --------------------------------------------------------

# Drop the trailing slash from API_URL (the app's paths start with '/').
API_BASE_URL="${API_BASE_URL%/}"

# Normalise BASE_URL: add the leading slash (for a path) and the trailing one.
case "$BASE_URL" in
  /*|*://*) : ;;            # already starts with '/', or is a full URL
  *) BASE_URL="/$BASE_URL" ;;
esac
case "$BASE_URL" in
  */) : ;;
  *) BASE_URL="$BASE_URL/" ;;
esac

# Derived folders.
TEMPLATES_DIR="$DJANGO_DIR/templates"
STATIC_ROOT_DIR="$DJANGO_DIR/static_dir"
STATIC_DIR="$STATIC_ROOT_DIR/$STATIC_SUBDIR"

BUILD_DIR="$PROJECT_DIR/build/web"

echo ">> Flutter project : $PROJECT_DIR"
echo ">> Django project  : $DJANGO_DIR"
echo ">> base url        : $BASE_URL"
echo ">> api url         : ${API_BASE_URL:-(same host as the page)}"

# 0) Checks
if [ ! -d "$DJANGO_DIR" ]; then
  echo "!! Django project not found: $DJANGO_DIR" >&2
  exit 1
fi
if [ ! -d "$TEMPLATES_DIR" ] || [ ! -d "$STATIC_ROOT_DIR" ]; then
  echo "!! The Django project has no templates/ or static_dir/" >&2
  exit 1
fi

# 1) A clean web build
echo ">> flutter build web ..."
cd "$PROJECT_DIR"
flutter build web --release \
  --base-href "$BASE_URL" \
  --dart-define=API_BASE_URL="$API_BASE_URL"

if [ ! -f "$BUILD_DIR/index.html" ]; then
  echo "!! The build did not produce $BUILD_DIR/index.html" >&2
  exit 1
fi

# 2) index.html -> the Django template
echo ">> index.html -> $TEMPLATES_DIR/$HTML_NAME"
cp "$BUILD_DIR/index.html" "$TEMPLATES_DIR/$HTML_NAME"

# 3) All static files (without index.html) -> static_dir/<subdir>/
echo ">> static -> $STATIC_DIR"
if command -v rsync >/dev/null 2>&1; then
  # --delete removes the old hashed files; index.html is not wanted in
  # static_dir.
  mkdir -p "$STATIC_DIR"
  rsync -a --delete --exclude 'index.html' "$BUILD_DIR/" "$STATIC_DIR/"
else
  rm -rf "$STATIC_DIR"
  mkdir -p "$STATIC_DIR"
  (cd "$BUILD_DIR" && find . -type f ! -name 'index.html' -print0 \
     | while IFS= read -r -d '' f; do
         mkdir -p "$STATIC_DIR/$(dirname "$f")"
         cp "$f" "$STATIC_DIR/$f"
       done)
fi

echo ">> Done."
echo "   Template: templates/$HTML_NAME"
echo "   Static  : static_dir/$STATIC_SUBDIR/"
echo "   URL    : ${BASE_URL}flutter_bootstrap.js"
