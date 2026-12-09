#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CSV_FILE="${ROOT_DIR}/failure_results.csv"

if [ -S /var/run/docker.sock ]; then
  export DOCKER_HOST="unix:///var/run/docker.sock"
elif [ -S /mnt/wsl/docker-desktop/shared-sockets/guest-services/docker.proxy.sock ]; then
  export DOCKER_HOST="unix:///mnt/wsl/docker-desktop/shared-sockets/guest-services/docker.proxy.sock"
fi

MODE="all"
if [ "${1:-}" = "--app" ]; then
  MODE="app"
elif [ "${1:-}" = "--db" ]; then
  MODE="db"
fi

# Ensure failed services are always restarted if script aborts mid-test
cleanup() {
  docker exec web1 supervisorctl start flask_app >/dev/null 2>&1 || true
  docker exec db1 service postgresql start >/dev/null 2>&1 || true
}
trap cleanup EXIT

init_csv() {
  if [ ! -f "$CSV_FILE" ]; then
    echo "Test Case,Failure Time,Detection Time,Alert Time,Recovery Time,Result" > "$CSV_FILE"
  fi
}

get_mailhog_count() {
  curl -sS "http://127.0.0.1:8025/api/v2/messages" | python3 -c "import sys, json; print(json.load(sys.stdin).get('total', 0))"
}

wait_for_nagios_log() {
  local min_epoch="$1"
  local pattern="$2"
  local timeout_sec="$3"
  local deadline=$(( $(date +%s) + timeout_sec ))

  while [ "$(date +%s)" -le "$deadline" ]; do
    local match
    match=$(docker exec nagios1 awk -v min_ts="$min_epoch" -v pat="$pattern" '
      /^\[[0-9]+\]/ {
        ts = substr($1, 2, length($1) - 2) + 0;
        if (ts >= min_ts && $0 ~ pat) {
          print ts "|" $0;
          exit 0;
        }
      }
    ' /var/log/nagios4/nagios.log 2>/dev/null || true)

    if [ -n "$match" ]; then
      echo "$match"
      return 0
    fi
    sleep 2
  done
  return 1
}

wait_for_mailhog_email() {
  local prev_count="$1"
  local subject_substr="$2"
  local min_epoch="$3"
  local timeout_sec="$4"
  local deadline=$(( $(date +%s) + timeout_sec ))

  while [ "$(date +%s)" -le "$deadline" ]; do
    local result
    result=$(curl -sS "http://127.0.0.1:8025/api/v2/messages" | python3 -c "
import sys, json, datetime
data = json.load(sys.stdin)
total = data.get('total', 0)
prev = int(sys.argv[1])
subj_needle = sys.argv[2]
min_ts = int(sys.argv[3]) - 2
if total <= prev:
    sys.exit(1)
for msg in data.get('items', []):
    subj = ''.join(msg.get('Content', {}).get('Headers', {}).get('Subject', []))
    created = msg.get('Created', '')
    ts_str = created.split('.')[0].rstrip('Z')
    dt = datetime.datetime.strptime(ts_str, '%Y-%m-%dT%H:%M:%S').replace(tzinfo=datetime.timezone.utc)
    msg_epoch = int(dt.timestamp())
    if msg_epoch >= min_ts and subj_needle in subj:
        print(f'{msg_epoch}|{subj}')
        sys.exit(0)
sys.exit(1)
" "$prev_count" "$subject_substr" "$min_epoch" 2>/dev/null || true)

    if [ -n "$result" ]; then
      echo "$result"
      return 0
    fi
    sleep 2
  done
  return 1
}

run_test() {
  local test_name="$1"
  local host_name="$2"
  local service_desc="$3"
  local stop_cmd="$4"
  local start_cmd="$5"
  local target_container="$6"

  echo "============================================================"
  echo "Running Failure Injection Test: ${test_name}"
  echo "============================================================"

  local baseline_mail_count
  baseline_mail_count=$(get_mailhog_count)

  local fail_epoch
  fail_epoch=$(date +%s)
  local fail_iso
  fail_iso=$(date -u -d "@${fail_epoch}" "+%Y-%m-%d %H:%M:%S UTC")

  echo "[1/5] Injecting failure at ${fail_iso} (${fail_epoch}): ${stop_cmd}"
  docker exec "$target_container" bash -c "$stop_cmd"

  echo "[2/5] Waiting for first SOFT CRITICAL in Nagios log (timeout 90s)..."
  local soft_match
  soft_match=$(wait_for_nagios_log "$fail_epoch" "SERVICE ALERT: ${host_name};${service_desc};CRITICAL;SOFT;1;" 90)
  local first_crit_epoch="${soft_match%%|*}"
  local detection_sec=$(( first_crit_epoch - fail_epoch ))
  echo "      First CRITICAL at ${first_crit_epoch} (Detection Time: ${detection_sec}s)"

  echo "[3/5] Waiting for HARD CRITICAL in Nagios log (timeout 120s)..."
  local hard_match
  hard_match=$(wait_for_nagios_log "$fail_epoch" "SERVICE ALERT: ${host_name};${service_desc};CRITICAL;HARD;" 120)
  local hard_crit_epoch="${hard_match%%|*}"
  echo "      HARD CRITICAL at ${hard_crit_epoch}"

  echo "[4/5] Waiting for Nagios PROBLEM email notification in MailHog (timeout 60s)..."
  local alert_log_match
  alert_log_match=$(wait_for_nagios_log "$fail_epoch" "SERVICE NOTIFICATION: .*;${host_name};${service_desc};CRITICAL;" 60)
  local alert_epoch="${alert_log_match%%|*}"
  local mail_problem
  mail_problem=$(wait_for_mailhog_email "$baseline_mail_count" "PROBLEM Service Alert: ${host_name}/${service_desc}" "$fail_epoch" 30)
  local alert_sec=$(( alert_epoch - fail_epoch ))
  echo "      PROBLEM alert sent at ${alert_epoch} (Alert Time: ${alert_sec}s) | MailHog: ${mail_problem#*|}"

  local pre_recovery_mail_count
  pre_recovery_mail_count=$(get_mailhog_count)
  local restart_epoch
  restart_epoch=$(date +%s)
  echo "[5/5] Recovering service at ${restart_epoch}: ${start_cmd}"
  docker exec "$target_container" bash -c "$start_cmd"

  local rec_log_match
  rec_log_match=$(wait_for_nagios_log "$restart_epoch" "SERVICE ALERT: ${host_name};${service_desc};OK;HARD;" 120)
  local rec_epoch="${rec_log_match%%|*}"
  local recovery_sec=$(( rec_epoch - restart_epoch ))

  local mail_recovery
  mail_recovery=$(wait_for_mailhog_email "$pre_recovery_mail_count" "RECOVERY Service Alert: ${host_name}/${service_desc}" "$restart_epoch" 45)
  echo "      RECOVERY OK at ${rec_epoch} (Recovery Time: ${recovery_sec}s) | MailHog: ${mail_recovery#*|}"

  echo "\"${test_name}\",\"${fail_iso}\",\"${detection_sec}s\",\"${alert_sec}s\",\"${recovery_sec}s\",\"PASS\"" >> "$CSV_FILE"
  echo "Result: PASS -> Recorded in ${CSV_FILE}"
}

init_csv

if [ "$MODE" = "app" ] || [ "$MODE" = "all" ]; then
  run_test \
    "Flask Stop (web1)" \
    "web1" \
    "Gunicorn Process" \
    "supervisorctl stop flask_app" \
    "supervisorctl start flask_app" \
    "web1"
fi

if [ "$MODE" = "db" ] || [ "$MODE" = "all" ]; then
  run_test \
    "PostgreSQL Stop (db1)" \
    "db1" \
    "PostgreSQL Process" \
    "service postgresql stop" \
    "service postgresql start" \
    "db1"
fi

echo ""
echo "=== Failure Test Summary (${CSV_FILE}) ==="
cat "$CSV_FILE"
