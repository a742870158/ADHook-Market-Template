#!/usr/bin/env bash
# 重建 index.json：校验 plugins/ 下所有插件包（签名/清单/哈希），再生成商店索引。
#   ./scripts/build-index.sh
#   ./scripts/build-index.sh http://127.0.0.1:8000      # 本地预览，不要提交
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

if [ -f scripts/dev-env.sh ]; then . scripts/dev-env.sh; fi

override_base="${1:-}"

[ -f store.properties ] || { echo "缺少 store.properties" >&2; exit 1; }

name="" base=""
while IFS= read -r line || [ -n "$line" ]; do
  trimmed="$(printf '%s' "$line" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
  [ -z "$trimmed" ] && continue
  case "$trimmed" in \#*) continue ;; esac
  case "$trimmed" in *=*) ;; *) echo "store.properties 行格式错误：$line" >&2; exit 1 ;; esac
  key="${trimmed%%=*}"; value="${trimmed#*=}"
  key="$(printf '%s' "$key" | sed 's/[[:space:]]*$//')"
  value="$(printf '%s' "$value" | sed 's/^[[:space:]]*//')"
  case "$key" in
    name) name="$value" ;;
    base-url) base="$value" ;;
  esac
done < store.properties

[ -n "$name" ] || { echo "store.properties 缺少 name" >&2; exit 1; }
if [ -n "$override_base" ]; then base="$override_base"; fi
[ -n "$base" ] || { echo "store.properties 缺少 base-url" >&2; exit 1; }
case "$base" in
  *YOUR-NAME*|*example.com*|*"<"*|*">"*)
    echo "store.properties 的 base-url 还是占位地址：$base" >&2
    echo "改成你的真实站点地址（GitHub Pages 形如 https://<账号>.github.io/<仓库>）。" >&2
    exit 1 ;;
  *"?"*|*"#"*) echo "base-url 不能包含查询串或片段：$base" >&2; exit 1 ;;
  */) echo "base-url 不要带结尾斜杠：$base" >&2; exit 1 ;;
esac

resolve_python() {
  local candidates=()
  [ -n "${PYTHON:-}" ] && candidates+=("$PYTHON")
  if [ -n "${LOCALAPPDATA:-}" ]; then
    candidates+=("$LOCALAPPDATA/Programs/Python/Python311/python.exe"
                 "$LOCALAPPDATA/Programs/Python/Python312/python.exe")
  fi
  candidates+=(python3.11 python3.12 python3 python)
  local candidate
  for candidate in "${candidates[@]}"; do
    if ! command -v "$candidate" >/dev/null 2>&1 && [ ! -x "$candidate" ]; then
      continue
    fi
    if "$candidate" -c 'import sys; raise SystemExit(0 if sys.version_info >= (3, 11) else 1)' >/dev/null 2>&1; then
      printf '%s' "$candidate"
      return 0
    fi
  done
  return 1
}

python="$(resolve_python)" || { echo "找不到 Python 3.11+（可用 PYTHON=<路径> 指定）。" >&2; exit 1; }
[ -f tools/plugin_package.py ] || { echo "缺少工具链 tools/plugin_package.py" >&2; exit 1; }

# 让 updatedAt 与提交时间绑定，重复构建同一提交得到同一索引。
if epoch="$(git log -1 --format=%ct 2>/dev/null)" && [ -n "$epoch" ]; then
  export SOURCE_DATE_EPOCH="$epoch"
fi

count=$(find plugins -maxdepth 1 -name '*.zip' -type f | wc -l | tr -d ' ')
if [ "$count" = "0" ]; then echo "提示：plugins/ 里还没有插件，将生成空商店索引。"; fi

echo "校验并生成索引：$count 个插件包…"
"$python" tools/plugin_package.py index --dir plugins --base-url "$base" --name "$name" --out index.json

echo
echo "索引已更新 -> index.json"
echo
echo "在 ADHook 里添加来源："
echo "  ${base%/}/index.json"
echo
echo "提交时请把 index.json 与 plugins/ 一起提交（CI 会用同一份内容重新校验并部署）。"
