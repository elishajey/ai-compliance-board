#!/usr/bin/env bash
# 배포 전 콘텐츠 안전 검증 — 이 저장소는 데이터 파일에서 빌드된 정적 사이트다.
# 빌드 스크립트가 필드 값을 이스케이프해 만들지만, 발송 직전 마지막 방어선으로
# 위험 패턴이 하나라도 있으면 배포를 막는다. 여기서 걸리면 deploy 잡이 실행되지
# 않아 Pages에 반영되지 않는다.
set -euo pipefail

shopt -s nullglob
TARGETS=(board.html index.html news.html items/*.html)
for f in privacy.html security.html; do [ -f "$f" ] && TARGETS+=("$f"); done
# 영어판(en/) — 한국어판과 같은 구조
TARGETS+=(en/*.html en/items/*.html)
FOUND=0

# 허용하는 스크립트는 언어 선택 파일 하나뿐이다: 이 모양 그대로의 태그만, 그리고 파일 내용은 아래 해시와 같아야 한다.
# 데이터에서 만들어진 문장에는 여전히 <script> 가 하나도 있으면 안 된다. lang.js 를 고치면 해시도 같이 바꾼다.
ALLOWED_SCRIPT='<script src="(items/)?assets/lang\.js"></script>'
LANG_JS_SHA256="50f2ec05d198c51d4fc4af4c132cfe4cd30462b14ea01ade10a10dbce4e56923"

check_pattern() {
  local label="$1" pattern="$2"
  local hits
  hits=$(grep -lriE "$pattern" "${TARGETS[@]}" 2>/dev/null || true)
  if [ -n "$hits" ]; then
    echo "[FATAL] ${label} 발견:"
    echo "$hits" | sed 's/^/  - /'
    FOUND=1
  fi
}

hits=""
for f in "${TARGETS[@]}"; do
  if sed -E "s#${ALLOWED_SCRIPT}##g" "$f" | grep -qiE '<script[[:space:]>]'; then hits+="$f"$'\n'; fi
done
if [ -n "$hits" ]; then
  echo "[FATAL] <script> 태그 발견(허용된 언어 선택 태그 외):"
  printf '%s' "$hits" | sed 's/^/  - /'
  FOUND=1
fi
sha256_of() { if command -v sha256sum >/dev/null; then sha256sum "$1" | cut -d' ' -f1; else shasum -a 256 "$1" | cut -d' ' -f1; fi; }
for js in items/assets/lang.js en/items/assets/lang.js; do
  [ -f "$js" ] || continue
  if [ "$(sha256_of "$js")" != "$LANG_JS_SHA256" ]; then
    echo "[FATAL] $js 내용이 허용된 해시와 다릅니다."
    FOUND=1
  fi
done
check_pattern "인라인 이벤트 핸들러(on*=)"                  '[[:space:]]on[a-zA-Z0-9]+[[:space:]]*='
check_pattern "javascript:/data:/vbscript: 링크"            '(href|src)[[:space:]]*=[[:space:]]*"[[:space:]]*(javascript|data|vbscript):'
check_pattern "<iframe>/<object>/<embed>"                    '<(iframe|object|embed)[[:space:]>]'

if [ "$FOUND" -ne 0 ]; then
  echo ""
  echo "콘텐츠 안전 검증 실패 — 배포를 중단합니다."
  exit 1
fi

echo "콘텐츠 안전 검증 통과 (${#TARGETS[@]}개 파일 스캔, 상세 페이지 $(ls items/*.html 2>/dev/null | wc -l | tr -d ' ')개 포함)."
