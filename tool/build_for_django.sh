#!/usr/bin/env bash
#
# Збирає Flutter web і розкладає результат у Django-проект new_v2:
#   - index.html   -> new_v2/templates/<HTML_NAME>
#   - решта файлів -> new_v2/static_dir/<STATIC_SUBDIR>/
#
# Ресурси всередині бандла (JS, canvaskit, AssetManifest) прив'язані до
# --base-href, бо Flutter сам генерує ці шляхи в десятках файлів і в бінарному
# AssetManifest.bin — вручну ({% static %}) це не повторити. Тому html лишаємо
# з <base href="<BASE_URL>">, а Django віддає статику зі static_dir.
#
# Базовий URL задається флагом --base-url або змінною BASE_URL (див. нижче).
set -euo pipefail

usage() {
  cat <<'EOF'
Збірка Flutter web і розкладка в Django-проєкт.

Використання:
  ./tool/build_for_django.sh [опції]

Опції:
  --base-url URL         Префікс, під яким віддаються ресурси збірки (у <base
                         href>). Шлях (/app/, /static/flutter/) або повний URL
                         (https://cdn.example.com/flutter/). Слеші додаються.
                         Дефолт: /static/<static-subdir>/
  --static-subdir NAME   Підпапка в static_dir. Дефолт: flutter
  --html-name NAME       Імʼя шаблону в templates. Дефолт: flutter_app.html
  --django-dir PATH      Шлях до Django-проєкту. Дефолт: ../new_v2
  --api-url URL          Адреса API (куди йдуть /api/... і WebSocket). Порожньо
                         (типово) — запити до того ж хоста, що й сторінка: так
                         працює за ngrok/проксі та в проді на одному домені.
                         Пробрасується у збірку як --dart-define=API_BASE_URL.
  -h, --help             Показати цю довідку

Значення також можна задати змінними оточення (BASE_URL, STATIC_SUBDIR,
HTML_NAME, DJANGO_DIR, API_BASE_URL). Аргумент має пріоритет над змінною.

Приклади:
  ./tool/build_for_django.sh
  ./tool/build_for_django.sh --base-url /app/
  ./tool/build_for_django.sh --static-subdir myapp --base-url /static/myapp/
  ./tool/build_for_django.sh --api-url http://127.0.0.1:8000
EOF
}

# ---- аргументи командного рядка (мають пріоритет над змінними оточення) ----
ARG_BASE_URL=""
ARG_STATIC_SUBDIR=""
ARG_HTML_NAME=""
ARG_DJANGO_DIR=""
ARG_API_URL=""

while [ $# -gt 0 ]; do
  case "$1" in
    --base-url)      ARG_BASE_URL="${2:?--base-url потребує значення}"; shift 2 ;;
    --static-subdir) ARG_STATIC_SUBDIR="${2:?--static-subdir потребує значення}"; shift 2 ;;
    --html-name)     ARG_HTML_NAME="${2:?--html-name потребує значення}"; shift 2 ;;
    --django-dir)    ARG_DJANGO_DIR="${2:?--django-dir потребує значення}"; shift 2 ;;
    --api-url)       ARG_API_URL="${2:?--api-url потребує значення}"; shift 2 ;;
    -h|--help)       usage; exit 0 ;;
    *) echo "!! Невідомий аргумент: $1" >&2; echo >&2; usage >&2; exit 2 ;;
  esac
done

# Корінь проєкту: скрипт лежить у <project>/tool/, тож це каталог на рівень вище.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# ---- налаштування: аргумент > змінна оточення > дефолт ----
STATIC_SUBDIR="${ARG_STATIC_SUBDIR:-${STATIC_SUBDIR:-flutter}}"
HTML_NAME="${ARG_HTML_NAME:-${HTML_NAME:-flutter_app.html}}"
DJANGO_DIR="${ARG_DJANGO_DIR:-${DJANGO_DIR:-$PROJECT_DIR/../new_v2}}"
# BASE_URL: якщо не задано ні аргументом, ні змінною — дефолт від STATIC_SUBDIR.
BASE_URL="${ARG_BASE_URL:-${BASE_URL:-/static/$STATIC_SUBDIR/}}"
# API_BASE_URL: адреса API для застосунку. Порожньо = той самий хост, що й
# сторінка (відносні запити) — саме те, що потрібно за ngrok і в проді.
API_BASE_URL="${ARG_API_URL:-${API_BASE_URL:-}}"
# --------------------------------------------------------

# Для API_URL прибираємо кінцевий слеш (шляхи в застосунку починаються з '/').
API_BASE_URL="${API_BASE_URL%/}"

# Нормалізуємо BASE_URL: додаємо провідний слеш (для шляху) і кінцевий.
case "$BASE_URL" in
  /*|*://*) : ;;            # уже починається з '/', або це повний URL
  *) BASE_URL="/$BASE_URL" ;;
esac
case "$BASE_URL" in
  */) : ;;
  *) BASE_URL="$BASE_URL/" ;;
esac

# Похідні каталоги.
TEMPLATES_DIR="$DJANGO_DIR/templates"
STATIC_ROOT_DIR="$DJANGO_DIR/static_dir"
STATIC_DIR="$STATIC_ROOT_DIR/$STATIC_SUBDIR"

BUILD_DIR="$PROJECT_DIR/build/web"

echo ">> Flutter project : $PROJECT_DIR"
echo ">> Django project  : $DJANGO_DIR"
echo ">> base url        : $BASE_URL"
echo ">> api url         : ${API_BASE_URL:-(той самий хост, що й сторінка)}"

# 0) Перевірки
if [ ! -d "$DJANGO_DIR" ]; then
  echo "!! Не знайдено Django-проект: $DJANGO_DIR" >&2
  exit 1
fi
if [ ! -d "$TEMPLATES_DIR" ] || [ ! -d "$STATIC_ROOT_DIR" ]; then
  echo "!! У Django-проєкті немає templates/ або static_dir/" >&2
  exit 1
fi

# 1) Чиста збірка web
echo ">> flutter build web ..."
cd "$PROJECT_DIR"
flutter build web --release \
  --base-href "$BASE_URL" \
  --dart-define=API_BASE_URL="$API_BASE_URL"

if [ ! -f "$BUILD_DIR/index.html" ]; then
  echo "!! Збірка не створила $BUILD_DIR/index.html" >&2
  exit 1
fi

# 2) index.html -> Django-шаблон
echo ">> index.html -> $TEMPLATES_DIR/$HTML_NAME"
cp "$BUILD_DIR/index.html" "$TEMPLATES_DIR/$HTML_NAME"

# 3) Уся статика (без index.html) -> static_dir/<subdir>/
echo ">> static -> $STATIC_DIR"
if command -v rsync >/dev/null 2>&1; then
  # --delete прибирає старі хешовані файли; index.html у static_dir не потрібен.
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

echo ">> Готово."
echo "   Шаблон : templates/$HTML_NAME"
echo "   Статика: static_dir/$STATIC_SUBDIR/"
echo "   URL    : ${BASE_URL}flutter_bootstrap.js"
