#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

REPO_SLUG="chjam12301-sys/Airtodo"
SITE_URL="${AIRTodo_SITE_URL:-https://chjam12301-sys.github.io/Airtodo/}"
MODE="check"
MESSAGE=""
SKIP_TESTS=0
SKIP_ONLINE_E2E=0
FULL_ONLINE=0

usage() {
  cat <<'EOF'
用法：
  bash scripts/iteration-closeout.sh [--check|--release|--workspace|--all] [--message "说明"] [options]

默认 --check：只运行静态检查与本地 e2e。
--release：检查后提交公开仓库允许目录、推送 main，必要时等待 Pages 发布并验证线上。
--workspace：只提交并推送私有工作区。
--all：公开仓库收尾 + 私有工作区收尾。
--skip-tests：跳过静态检查与本地 e2e（仅改文档时通常会自动跳过）。
--skip-online-e2e：发布后只做线上 URL 健康检查，不跑线上 e2e。
--full-online：发布后运行线上完整 e2e（默认只跑线上冒烟回归）。
--help：显示本说明。
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --check) MODE="check"; shift ;;
    --release) MODE="release"; shift ;;
    --workspace) MODE="workspace"; shift ;;
    --all) MODE="all"; shift ;;
    --message) MESSAGE="${2:-}"; shift 2 ;;
    --skip-tests) SKIP_TESTS=1; shift ;;
    --skip-online-e2e) SKIP_ONLINE_E2E=1; shift ;;
    --full-online) FULL_ONLINE=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "未知参数：$1" >&2; usage; exit 2 ;;
  esac
done

if [[ -z "$MESSAGE" ]]; then
  MESSAGE="chore: iteration update $(date '+%Y-%m-%d %H:%M')"
fi

collect_changed_paths() {
  if git rev-parse --verify origin/main >/dev/null 2>&1; then
    git diff --name-only origin/main 2>/dev/null || true
  else
    git diff --name-only HEAD 2>/dev/null || true
    git diff --cached --name-only 2>/dev/null || true
  fi
  git ls-files --others --exclude-standard 2>/dev/null || true
}

changes_require_runtime_tests() {
  local changed
  changed="$(collect_changed_paths | sort -u)"
  grep -qE '^(web-experience/|e2e/|scripts/|\.github/workflows/|AGENTS\.md$)' <<<"$changed"
}

run_checks() {
  if [[ "$SKIP_TESTS" == "1" ]]; then
    echo "== 跳过测试（--skip-tests）"
    return 0
  fi
  if ! changes_require_runtime_tests; then
    echo "== 仅文档/资料变更，自动跳过静态检查与本地 e2e"
    return 0
  fi
  echo "== 静态检查"
  node web-experience/scripts/check.mjs
  echo "== 本地 e2e"
  if [[ ! -d "$ROOT/e2e/node_modules" ]]; then
    echo "e2e/node_modules 不存在，请先执行：cd e2e && npm ci" >&2
    exit 1
  fi
  (cd "$ROOT/e2e" && npm test)
}

wait_for_deploy() {
  local old_sha="$1"
  local new_sha="$2"
  local changed_web
  changed_web="$(git diff --name-only "$old_sha" "$new_sha" -- web-experience || true)"
  if [[ -z "$changed_web" ]]; then
    echo "== 仅工作流变更，等待 10 秒后校验线上 URL"
    sleep 10
    return 0
  fi

  local files=()
  while IFS= read -r line; do
    [[ -n "$line" ]] && files+=("$line")
  done <<< "$changed_web"
  local expected=()
  local f
  for f in "${files[@]}"; do
    expected+=("$(git rev-parse "$new_sha:$f")")
  done

  echo "== 等待 GitHub Pages 发布（校验 ${#files[@]} 个 web-experience 文件）"
  local ok=0
  local attempt rel actual
  for attempt in $(seq 1 80); do
    ok=1
    for i in "${!files[@]}"; do
      rel="${files[$i]#web-experience/}"
      actual="$(curl -fsS "${SITE_URL}${rel}" 2>/dev/null | git hash-object --stdin || true)"
      if [[ "$actual" != "${expected[$i]}" ]]; then
        ok=0
        break
      fi
    done
    if [[ "$ok" == "1" ]]; then
      echo "Pages 已发布：线上文件与提交 ${new_sha:0:8} 一致"
      return 0
    fi
    sleep 3
  done
  echo "等待 GitHub Pages 发布超时，线上文件仍与提交 ${new_sha:0:8} 不一致" >&2
  exit 1
}

verify_online() {
  echo "== 校验线上 URL：$SITE_URL"
  local ok=0
  local html="/tmp/airtodo-online-check-$$.html"
  for _ in $(seq 1 30); do
    local code
    code="$(curl -sS -o "$html" -w '%{http_code}' "$SITE_URL" || true)"
    if [[ "$code" == "200" ]] && grep -q 'Airtodo' "$html"; then
      ok=1
      break
    fi
    sleep 3
  done
  rm -f "$html"
  if [[ "$ok" != "1" ]]; then
    echo "线上 URL 校验失败" >&2
    exit 1
  fi
  echo "线上 URL 可访问（HTTP 200）"

  if [[ "$SKIP_ONLINE_E2E" == "0" ]]; then
    local e2e_label="冒烟"
    local e2e_cmd=(bash ./run.sh smoke)
    if [[ "$FULL_ONLINE" == "1" ]]; then
      e2e_label="完整"
      e2e_cmd=(bash ./run.sh)
    fi
    echo "== 线上 ${e2e_label} e2e"
    if [[ ! -d "$ROOT/e2e/node_modules" ]]; then
      echo "e2e/node_modules 不存在，跳过线上 e2e；请先执行 cd e2e && npm ci" >&2
      exit 1
    fi
    local attempt ok=0
    for attempt in 1 2 3; do
      if (cd "$ROOT/e2e" && TEST_BASE_URL="$SITE_URL" "${e2e_cmd[@]}"); then
        ok=1
        break
      fi
      echo "线上 ${e2e_label} e2e 第 $attempt 次失败，10 秒后重试" >&2
      sleep 10
    done
    if [[ "$ok" != "1" ]]; then
      echo "线上 ${e2e_label} e2e 连续失败" >&2
      exit 1
    fi
  fi
}

release_public() {
  git fetch origin
  local old_remote
  old_remote="$(git rev-parse origin/main)"

  run_checks

  echo "== 提交公开仓库"
  local allowed=(web-experience docs/development e2e scripts AGENTS.md .github/workflows)
  git add -A -- "${allowed[@]}"
  if git diff --cached --quiet; then
    if [[ -z "$(git log origin/main..HEAD --oneline 2>/dev/null)" ]]; then
      echo "公开仓库没有需要提交的变更"
      return 0
    fi
    echo "公开仓库有已提交但未推送的本地提交，继续推送"
  else
    git commit -m "$MESSAGE"
  fi

  git push origin main
  local sha
  sha="$(git rev-parse HEAD)"
  echo "已推送公开仓库：$sha $(git log -1 --pretty=%s)"

  local changed
  changed="$(git diff --name-only "$old_remote" "$sha")"
  if grep -qE '^(web-experience/|\.github/workflows/)' <<<"$changed"; then
    wait_for_deploy "$old_remote" "$sha"
    verify_online
  else
    echo "本次变更不包含 web-experience/ 或工作流文件，未触发 Pages 发布"
  fi
}

push_workspace() {
  local dir="${WORKSPACE_DIR:-}"
  if [[ -z "$dir" ]]; then
    for candidate in /home/user/Airtodo-workspace /Users/sunnycao/Airtodo-workspace; do
      if [[ -d "$candidate/.git" ]]; then
        dir="$candidate"
        break
      fi
    done
  fi
  if [[ -z "$dir" || ! -d "$dir/.git" ]]; then
    echo "未找到私有工作区；可设置 WORKSPACE_DIR 环境变量" >&2
    exit 1
  fi

  echo "== 提交私有工作区：$dir"
  cd "$dir"
  git add -A
  if git diff --cached --quiet; then
    echo "私有工作区没有需要提交的变更"
    cd "$ROOT"
    return 0
  fi
  git commit -m "$MESSAGE"
  git push origin main
  echo "已推送私有工作区：$(git log -1 --oneline)"
  cd "$ROOT"
}

case "$MODE" in
  check)
    run_checks
    ;;
  release)
    release_public
    ;;
  workspace)
    push_workspace
    ;;
  all)
    release_public
    push_workspace
    ;;
esac

echo "== 收尾完成：$MODE"