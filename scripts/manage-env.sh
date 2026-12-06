#!/usr/bin/env bash
set -euo pipefail

PROJECT="my-bookmark"
REGION="${AWS_REGION:-ap-northeast-1}"
PROFILE="${AWS_PROFILE:-base-user}"
WITH_BASTION="false"

usage() {
  cat <<'EOF'
Usage:
  ./scripts/manage-env.sh <status|start|stop> [dev|prod|all] [options]

Options:
  --profile <name>   AWS CLI profile (default: $AWS_PROFILE or "base-user")
  --region <region>  AWS region (default: $AWS_REGION or "ap-northeast-1")
  --with-bastion     Also start the EC2 Bastion host on "start"
  -h, --help         Show this help message

Examples:
  ./scripts/manage-env.sh status
  ./scripts/manage-env.sh start dev
  ./scripts/manage-env.sh start dev --with-bastion
  ./scripts/manage-env.sh stop dev
  ./scripts/manage-env.sh stop all
EOF
}

if [[ $# -lt 1 ]]; then
  usage
  exit 1
fi

ACTION="$1"
shift

if [[ "$ACTION" == "-h" || "$ACTION" == "--help" ]]; then
  usage
  exit 0
fi

TARGET="all"
if [[ $# -gt 0 && "$1" != --* ]]; then
  TARGET="$1"
  shift
fi

while [[ $# -gt 0 ]]; do
  case "$1" in
    --profile)
      PROFILE="${2:?Missing value for --profile}"
      shift 2
      ;;
    --region)
      REGION="${2:?Missing value for --region}"
      shift 2
      ;;
    --with-bastion)
      WITH_BASTION="true"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage
      exit 1
      ;;
  esac
done

case "$ACTION" in
  status|start|stop) ;;
  *)
    echo "Unsupported action: $ACTION (expected status|start|stop)" >&2
    exit 1
    ;;
esac

case "$TARGET" in
  dev)  ENVS=("dev") ;;
  prod) ENVS=("prod") ;;
  all)  ENVS=("dev" "prod") ;;
  *)
    echo "Unsupported environment: $TARGET (expected dev|prod|all)" >&2
    exit 1
    ;;
esac

aws_cmd() {
  aws --profile "$PROFILE" --region "$REGION" "$@"
}

desired_count_for_env() {
  if [[ "$1" == "prod" ]]; then
    echo 2
  else
    echo 1
  fi
}

get_bastion_info() {
  local env="$1"
  aws_cmd ec2 describe-instances \
    --filters "Name=tag:Name,Values=${PROJECT}-${env}-bastion" "Name=instance-state-name,Values=pending,running,stopping,stopped" \
    --query "Reservations[0].Instances[0].[InstanceId,State.Name]" \
    --output text 2>/dev/null || echo "None None"
}

check_env() {
  local env="$1"
  local cluster="${PROJECT}-${env}-cluster"
  local service="${PROJECT}-${env}-server-svc"
  local db_id="${PROJECT}-${env}-mysql"

  local ecs_info
  ecs_info=$(aws_cmd ecs describe-services \
    --cluster "$cluster" \
    --services "$service" \
    --query "services[0].[desiredCount,runningCount,pendingCount,status]" \
    --output text 2>/dev/null || echo "N/A N/A N/A NOT_FOUND")

  local rds_status
  rds_status=$(aws_cmd rds describe-db-instances \
    --db-instance-identifier "$db_id" \
    --query "DBInstances[0].DBInstanceStatus" \
    --output text 2>/dev/null || echo "NOT_FOUND")

  local bastion_info
  bastion_info=$(get_bastion_info "$env")

  read -r desired running pending ecs_status <<< "$ecs_info"
  read -r bastion_id bastion_state <<< "$bastion_info"

  echo "=== Environment: ${env} (${REGION}, profile=${PROFILE}) ==="
  echo "  ECS     : ${service} -> status=${ecs_status}, desired=${desired}, running=${running}, pending=${pending}"
  echo "  RDS     : ${db_id} -> status=${rds_status}"
  echo "  Bastion : ${bastion_id} -> state=${bastion_state}"
}

start_env() {
  local env="$1"
  local cluster="${PROJECT}-${env}-cluster"
  local service="${PROJECT}-${env}-server-svc"
  local db_id="${PROJECT}-${env}-mysql"
  local target_count
  target_count=$(desired_count_for_env "$env")

  echo ">>> Starting [${env}]..."

  local rds_status
  rds_status=$(aws_cmd rds describe-db-instances \
    --db-instance-identifier "$db_id" \
    --query "DBInstances[0].DBInstanceStatus" \
    --output text)

  if [[ "$rds_status" == "stopped" ]]; then
    echo "  Starting RDS ${db_id}..."
    aws_cmd rds start-db-instance --db-instance-identifier "$db_id" >/dev/null
    echo "  Waiting for RDS ${db_id} to become available..."
    aws_cmd rds wait db-instance-available --db-instance-identifier "$db_id"
  elif [[ "$rds_status" != "available" ]]; then
    echo "  RDS ${db_id} is '${rds_status}', waiting until available..."
    aws_cmd rds wait db-instance-available --db-instance-identifier "$db_id"
  else
    echo "  RDS ${db_id} is already available."
  fi

  echo "  Scaling ECS ${service} to desiredCount=${target_count}..."
  aws_cmd ecs update-service \
    --cluster "$cluster" \
    --service "$service" \
    --desired-count "$target_count" >/dev/null

  if [[ "$WITH_BASTION" == "true" ]]; then
    read -r bastion_id bastion_state <<< "$(get_bastion_info "$env")"
    if [[ "$bastion_id" != "None" && "$bastion_state" == "stopped" ]]; then
      echo "  Starting Bastion ${bastion_id}..."
      aws_cmd ec2 start-instances --instance-ids "$bastion_id" >/dev/null
    else
      echo "  Bastion ${bastion_id} state=${bastion_state} (no action needed)."
    fi
  fi

  echo "<<< Start triggered for [${env}]."
}

stop_env() {
  local env="$1"
  local cluster="${PROJECT}-${env}-cluster"
  local service="${PROJECT}-${env}-server-svc"
  local db_id="${PROJECT}-${env}-mysql"

  echo ">>> Stopping [${env}]..."

  echo "  Scaling ECS ${service} to desiredCount=0..."
  aws_cmd ecs update-service \
    --cluster "$cluster" \
    --service "$service" \
    --desired-count 0 >/dev/null

  local rds_status
  rds_status=$(aws_cmd rds describe-db-instances \
    --db-instance-identifier "$db_id" \
    --query "DBInstances[0].DBInstanceStatus" \
    --output text)

  if [[ "$rds_status" == "available" ]]; then
    echo "  Stopping RDS ${db_id}..."
    aws_cmd rds stop-db-instance --db-instance-identifier "$db_id" >/dev/null
  else
    echo "  RDS ${db_id} state='${rds_status}' (skip stop)."
  fi

  read -r bastion_id bastion_state <<< "$(get_bastion_info "$env")"
  if [[ "$bastion_id" != "None" && "$bastion_state" == "running" ]]; then
    echo "  Stopping Bastion ${bastion_id}..."
    aws_cmd ec2 stop-instances --instance-ids "$bastion_id" >/dev/null
  else
    echo "  Bastion ${bastion_id} state='${bastion_state}' (skip stop)."
  fi

  echo "<<< Stop triggered for [${env}]."
}

for env in "${ENVS[@]}"; do
  case "$ACTION" in
    status) check_env "$env" ;;
    start)  start_env "$env" ;;
    stop)   stop_env "$env" ;;
  esac
done
