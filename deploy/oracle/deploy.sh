#!/usr/bin/env bash
# 서버에서 실행한다. ~/release/ 에 올린 파일을 적용하고 서버가 뜰 때까지 기다린다.
# 상용(runnershi, 8080)을 먼저 올리고, 뜬 다음에 개발(runnershi-dev, 8081)을 올린다.
# 개발 서버가 실패해도 상용 배포는 실패로 치지 않는다.
set -euo pipefail
cd ~/release

ENV_FILE="${ENV_FILE:-/srv/runnershi/env}"

# 파일을 바꾸기 전에 상용 설정부터 본다. 모자라면 지금 도는 서버를 그대로 두고 멈춘다. 값은 출력하지 않는다.
env_value() {
  sudo sed -n "s/^$1=//p" "$ENV_FILE" | tail -n1 | sed -e 's/\r$//' -e 's/^"\(.*\)"$/\1/' -e "s/^'\(.*\)'$/\1/"
}
secret="$(env_value JWT_SECRET)"
if [ "$(printf %s "$secret" | wc -c)" -lt 32 ]; then
  echo "STOP: JWT_SECRET is missing or shorter than 32 bytes in $ENV_FILE" >&2
  exit 1
fi
if [ "$secret" = "default-secret-key-for-development-only-change-in-production" ]; then
  echo "STOP: JWT_SECRET in $ENV_FILE is the public development value" >&2
  exit 1
fi
case ",$(env_value SPRING_PROFILES_ACTIVE)," in
  *,prod,*) ;;
  *) echo "STOP: SPRING_PROFILES_ACTIVE in $ENV_FILE does not include prod" >&2; exit 1 ;;
esac
unset secret
if [ "${1:-}" = "--check" ]; then
  echo "env ok"
  exit 0
fi

# 새 버전이 안 뜨면 되돌릴 수 있게 지금 파일을 남긴다
if [ -f /srv/runnershi/app.jar ]; then
  sudo cp /srv/runnershi/app.jar /srv/runnershi/app.jar.prev
fi
sudo cp app.jar /srv/runnershi/app.jar
sudo cp -r pages/. /srv/runnershi/pages/
sudo cp Caddyfile /etc/caddy/Caddyfile
sudo cp runnershi.service /etc/systemd/system/runnershi.service
sudo cp runnershi-dev.service /etc/systemd/system/runnershi-dev.service
sudo systemctl daemon-reload
sudo systemctl restart runnershi
sudo systemctl reload caddy

wait_up() {
  for _ in $(seq 1 60); do
    if curl -fs -o /dev/null --max-time 5 "http://localhost:$1/actuator/health"; then
      return 0
    fi
    sleep 5
  done
  return 1
}

if ! wait_up 8080; then
  sudo journalctl -u runnershi -n 40 --no-pager
  if [ -f /srv/runnershi/app.jar.prev ]; then
    echo "rolling back to the previous jar" >&2
    sudo cp /srv/runnershi/app.jar.prev /srv/runnershi/app.jar
    sudo systemctl restart runnershi
    if wait_up 8080; then echo "previous version is up" >&2; else echo "previous version did not come up either" >&2; fi
  fi
  exit 1
fi
echo "server is up"

# 개발 서버: 환경 파일이 있을 때만 올린다
if [ -f /srv/runnershi-dev/env ]; then
  sudo systemctl enable runnershi-dev >/dev/null 2>&1 || true
  sudo systemctl restart runnershi-dev
  if wait_up 8081; then
    echo "dev server is up"
  else
    echo "WARN: dev server did not come up" >&2
    sudo journalctl -u runnershi-dev -n 40 --no-pager || true
  fi
fi
