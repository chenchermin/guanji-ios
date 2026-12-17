#!/bin/bash
# 观己 · GitHub 仓库创建与推送辅助脚本
# 用法：
#   1) 先执行 gh auth login（浏览器授权）
#   2) bash scripts/setup_github.sh guanji-ios          # 私有仓库（默认）
#      bash scripts/setup_github.sh guanji-ios public   # 公开仓库
#
# 该脚本会：创建远端仓库 → 关联 remote → 推送当前分支 → 触发 Actions 打包

set -e

REPO_NAME="${1:-guanji-ios}"
VISIBILITY="${2:-private}"

cd "$(dirname "$0")/.."

echo "==> 检查 gh 登录状态"
gh auth status

echo "==> 检查本地提交"
git log --oneline -1

echo "==> 创建远端仓库: $REPO_NAME ($VISIBILITY)"
if [ "$VISIBILITY" = "public" ]; then
  gh repo create "$REPO_NAME" --public --source=. --remote=origin --push
else
  gh repo create "$REPO_NAME" --private --source=. --remote=origin --push
fi

echo "==> 推送完成，仓库地址："
gh repo view --json url -q .url

echo ""
echo "下一步：按 GITHUB_BUILD.md 配置 7 个 Secrets，然后去 Actions 页面手动 Run workflow 即可打包 IPA。"
