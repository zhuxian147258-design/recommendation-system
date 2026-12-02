#!/usr/bin/env bash
# 映刻本地容器编排入口（Windows + WSL2 Ubuntu 下使用）。
#
# 用法（在 Windows PowerShell 里执行）：
#   wsl -d Ubuntu -u root -- bash /mnt/c/deep\ seek/rec/scripts/stack.sh up
#   wsl -d Ubuntu -u root -- bash .../scripts/stack.sh status
#   wsl -d Ubuntu -u root -- bash .../scripts/stack.sh logs app
#   wsl -d Ubuntu -u root -- bash .../scripts/stack.sh down
#
# 说明：WSL 下 systemd 会周期性停启 docker.service，导致所有容器被带走，
# 因此这里不用 systemd 托管 docker，而是自己拉起 dockerd 并保持后台运行。
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

ensure_dockerd() {
  if docker info >/dev/null 2>&1; then
    return 0
  fi
  if systemctl list-unit-files 2>/dev/null | grep -q '^docker.service'; then
    systemctl stop docker.socket docker 2>/dev/null || true
    systemctl mask docker.service docker.socket >/dev/null 2>&1 || true
  fi
  pkill -x dockerd >/dev/null 2>&1 || true
  sleep 1
  mkdir -p /var/log
  nohup /usr/bin/dockerd --host=unix:///var/run/docker.sock >/var/log/dockerd-manual.log 2>&1 &
  for _ in $(seq 1 40); do
    docker info >/dev/null 2>&1 && return 0
    sleep 1
  done
  echo "dockerd 启动失败，见 /var/log/dockerd-manual.log" >&2
  return 1
}

wait_healthy() {
  for _ in $(seq 1 60); do
    local k m a
    k=$(docker inspect -f '{{.State.Health.Status}}' yingke-kafka-1 2>/dev/null || echo none)
    m=$(docker inspect -f '{{.State.Health.Status}}' yingke-mysql-1 2>/dev/null || echo none)
    a=$(docker inspect -f '{{.State.Status}}' yingke-app-1 2>/dev/null || echo none)
    if [ "$k" = healthy ] && [ "$m" = healthy ] && [ "$a" = running ]; then
      return 0
    fi
    sleep 3
  done
  echo "等待健康状态超时，请查看 docker compose ps" >&2
  return 1
}

running_jobs() {
  curl -s -m 3 http://127.0.0.1:8081/jobs/overview 2>/dev/null | grep -o '"state":"RUNNING"' 2>/dev/null | wc -l
}

submit_job() {
  echo "== 提交 Flink 作业 =="
  local out job
  out=$(docker compose run --rm --no-deps flink-submit 2>&1)
  echo "$out" | grep -E 'Job ID|successfully submitted|ERROR|Could not' || true
  job=$(echo "$out" | sed -n 's/.*Job ID: \([0-9a-f]\{32\}\).*/\1/p' | head -1)
  if [ -n "$job" ]; then
    # 写回 .env，并同步到 app 容器，控制台即可显示作业运行状态
    sed -i "s/^FLINK_JOB_ID=.*/FLINK_JOB_ID=$job/" .env
    export FLINK_JOB_ID="$job"
    docker compose up -d --no-deps app >/dev/null 2>&1 || true
    echo "FLINK_JOB_ID=$job 已写入 .env"
  fi
}

cmd="${1:-up}"
case "$cmd" in
  up)
    ensure_dockerd || exit 1
    echo "== 启动容器 =="
    docker compose up -d --remove-orphans
    wait_healthy || true
    if [ "$(running_jobs)" = "0" ]; then
      submit_job
    else
      echo "已有实时作业在运行，跳过提交"
    fi
    docker compose ps
    echo
    echo "前端      http://127.0.0.1:8000"
    echo "接口文档  http://127.0.0.1:8000/docs"
    echo "Flink UI  http://127.0.0.1:8081"
    ;;
  status)
    ensure_dockerd || exit 1
    docker compose ps
    echo "-- Flink 作业 --"
    curl -s -m 3 http://127.0.0.1:8081/jobs/overview || echo "（Flink 未就绪）"
    echo
    echo "-- 接口健康 --"
    curl -s -m 3 http://127.0.0.1:8000/api/health || echo "（API 未就绪）"
    echo
    ;;
  logs)
    ensure_dockerd || exit 1
    docker compose logs --tail 80 --no-color "${2:-app}"
    ;;
  down)
    ensure_dockerd || exit 1
    docker compose down
    ;;
  submit)
    ensure_dockerd || exit 1
    submit_job
    ;;
  *)
    echo "用法: $0 {up|status|logs [服务]|down|submit}" >&2
    exit 2
    ;;
esac
