#!/usr/bin/env bash
set -euo pipefail

if [ "${1:-}" = "" ]; then
  echo "用法: bash ./scripts/install.sh <目标技能目录>" >&2
  exit 1
fi

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS="$ROOT/skills"
CATALOG="$ROOT/catalog.json"
TARGET="$1"

if [ ! -d "$SKILLS" ]; then
  echo "找不到 skills 目录: $SKILLS" >&2
  exit 1
fi
if [ ! -f "$CATALOG" ]; then
  echo "找不到 catalog.json: $CATALOG" >&2
  exit 1
fi

mkdir -p "$TARGET"
TARGET="$(cd "$TARGET" && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="$TARGET/.backup-$STAMP"
COUNT=0

for SRC in "$SKILLS"/*; do
  [ -d "$SRC" ] || continue
  NAME="$(basename "$SRC")"
  DEST="$TARGET/$NAME"

  if [ -e "$DEST" ]; then
    mkdir -p "$BACKUP"
    cp -a "$DEST" "$BACKUP/$NAME"
    rm -rf "$DEST"
  fi

  cp -a "$SRC" "$DEST"
  if [ ! -f "$DEST/SKILL.md" ]; then
    echo "部署后缺少 SKILL.md: $DEST" >&2
    exit 1
  fi
  COUNT=$((COUNT + 1))
  echo "[OK] $NAME"
done

cp "$CATALOG" "$TARGET/AGNET_SKILLS_CATALOG.json"
{
  echo "# 本地 Agnet 技能索引"
  echo
  echo "部署时间：$(date '+%Y-%m-%d %H:%M:%S')"
  echo
  echo "| 技能 | 分类 | 功能简介 | 来源/类型 | 本地路径 |"
  echo "|---|---|---|---|---|"
  if command -v python3 >/dev/null 2>&1; then
    python3 - "$CATALOG" "$TARGET" <<'PY'
import json
import sys

catalog_path, target = sys.argv[1], sys.argv[2]
with open(catalog_path, encoding="utf-8") as f:
    data = json.load(f)
for item in data.get("skills", []):
    path = f"{target}/{item['name']}"
    print(f"| `{item['name']}` | {item.get('category','未分类')} | {item.get('summary','')} | {item.get('source','未标注')} | `{path}` |")
PY
  else
    echo "| （未安装 python3，完整简介见 AGNET_SKILLS_CATALOG.json） | - | - | - | - |"
  fi
  echo
  echo "本文件由 install.sh 生成。若技能列表不完整，请重新运行部署脚本。"
} > "$TARGET/AGNET_SKILLS_INDEX.md"

if [ -d "$BACKUP" ]; then
  echo "同名技能备份: $BACKUP"
fi
echo
echo "部署完成: $COUNT 个技能 -> $TARGET"
echo "技能简介索引: $TARGET/AGNET_SKILLS_INDEX.md"
echo "请重启或刷新本地 Agnet，然后让它列出技能并说明每个技能是做什么的。"
