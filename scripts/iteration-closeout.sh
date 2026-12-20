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

usage() {
  cat <<'EOF'
用法：
  bash scripts/iteration-closeout.sh [--check|--release|--workspace|--all] [--message "说明"] [options]

默认 --check：只运行静态检查与本地 e2e。
--release：检查后提交公开仓库允许目录、推送 main，必要时等待 Pages 发布并验证线上。
--workspace：只提交并推送私有工作区。
--all：公开仓库收尾 + 私有工作区收尾。
--skip-tests：跳过静态检查与本地 e2e（仅文档/资料变更）。
--skip-online-e2e：发布后只做线上 URL 健康检查，不跑完整线上 e2e。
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
    -h|--help) usage; exit 0 ;;
    *) echo "未知参数：$1" >&2; usage; exit 2 ;;
  esac
done

if [[ -z "$MESSAGE" ]]; then
  MESSAGE="chore: iteration update $(date '+%Y-%m-%d %H:%M')"
fi

run_checks() {
  if [[ "$SKIP_TESTS" == "1" ]]; then
    echo "== 跳过测试（--skip-tests）"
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

wait_for_pages() {
  local sha="$1"
  echo "== 等待 GitHub Actions 发布（$sha 前 8 位：${sha:0:8}）"
  python3 - "$REPO_SLUG" "$sha" <<'PY'
import json
import sys
import time
import urllib.request

slug, sha = sys.argv[1], sys.argv[2]
deadline = time.time() + 240
last = None
while time.time() < deadline:
    url = f"https://api.github.com/repos/{slug}/actions/runs?head_sha={sha}&per_page=20"
    req = urllib.request.Request(url, headers={"User-Agent": "airtodo-closeout"})
    try:
        with urllib.request.urlopen(req, timeout=15) as resp:
            data = json.load(resp)
    except Exception as exc:
        print(f"查询 Actions 失败，重试：{exc}", flush=True)
        time.sleep(5)
        continue
    runs = data.get("workflow_runs") or []
    if not runs:
        if last != "none":
            print("等待 workflow 触发…", flush=True)
            last = "none"
        time.sleep(5)
        continue
    run = runs[0]
    state = f"{run.get('name')} | {run.get('status')} | {run.get('conclusion') or '-'}"
    if state != last:
        print(state, flush=True)
        last = state
    if run.get("status") == "completed":
        if run.get("conclusion") == "success":
            print(f"发布成功：{run.get('html_url')}", flush=True)
            sys.exit(0)
        print(f"发布未成功：{run.get('html_url')}", flush=True)
        sys.exit(1)
    time.sleep(5)
print("等待 GitHub Actions 超时", flush=True)
sys.exit(1)
PY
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
    echo "== 线上 e2e"
    if [[ ! -d "$ROOT/e2e/node_modules" ]]; then
      echo "e2e/node_modules 不存在，跳过线上 e2e；请先执行 cd e2e && npm ci" >&2
      exit 1
    fi
    (cd "$ROOT/e2e" && TEST_BASE_URL="$SITE_URL" node test.js && node storage-guard.js)
  fi
}

release_public() {
  run_checks

  echo "== 提交公开仓库"
  git fetch origin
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
  changed="$(git show --pretty='' --name-only "$sha")"
  if grep -qE '^(web-experience/|\.github/workflows/)' <<<"$changed"; then
    wait_for_pages "$sha"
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