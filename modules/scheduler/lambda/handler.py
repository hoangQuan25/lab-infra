import json
import logging
import os
import traceback
import boto3

logger = logging.getLogger()
logger.setLevel(logging.INFO)

ecs = boto3.client("ecs")
rds = boto3.client("rds")
ec2 = boto3.client("ec2")
sns = boto3.client("sns")


def _stop_ecs(cluster: str, service: str) -> str:
    resp = ecs.describe_services(cluster=cluster, services=[service])
    services = resp.get("services", [])
    if not services:
        return "ecs:not-found"
    current_desired = services[0].get("desiredCount", 0)
    if current_desired == 0:
        return "ecs:already-0"
    ecs.update_service(cluster=cluster, service=service, desiredCount=0)
    return f"ecs:scaled-{current_desired}->0"


def _start_ecs(cluster: str, service: str, desired_count: int) -> str:
    resp = ecs.describe_services(cluster=cluster, services=[service])
    services = resp.get("services", [])
    if not services:
        return "ecs:not-found"
    current_desired = services[0].get("desiredCount", 0)
    if current_desired == desired_count:
        return f"ecs:already-{desired_count}"
    ecs.update_service(cluster=cluster, service=service, desiredCount=desired_count)
    return f"ecs:scaled-{current_desired}->{desired_count}"


def _stop_rds(db_id: str) -> str:
    resp = rds.describe_db_instances(DBInstanceIdentifier=db_id)
    status = resp["DBInstances"][0]["DBInstanceStatus"]
    if status in ("stopped", "stopping"):
        return f"rds:{status}"
    if status == "available":
        rds.stop_db_instance(DBInstanceIdentifier=db_id)
        return "rds:stopping"
    return f"rds:skipped-status={status}"


def _start_rds_and_wait(db_id: str) -> str:
    resp = rds.describe_db_instances(DBInstanceIdentifier=db_id)
    status = resp["DBInstances"][0]["DBInstanceStatus"]
    if status == "available":
        return "rds:already-available"
    if status == "stopped":
        rds.start_db_instance(DBInstanceIdentifier=db_id)
        logger.info("Triggered start_db_instance for %s", db_id)
    elif status != "starting":
        logger.info("RDS %s currently in status=%s, waiting for available", db_id, status)

    waiter = rds.get_waiter("db_instance_available")
    waiter.wait(
        DBInstanceIdentifier=db_id,
        WaiterConfig={"Delay": 15, "MaxAttempts": 36},
    )
    return "rds:available"


def _stop_bastion(instance_id: str) -> str:
    if not instance_id:
        return "bastion:none"
    resp = ec2.describe_instances(InstanceIds=[instance_id])
    reservations = resp.get("Reservations", [])
    if not reservations or not reservations[0].get("Instances"):
        return "bastion:not-found"
    state = reservations[0]["Instances"][0]["State"]["Name"]
    if state in ("stopped", "stopping"):
        return f"bastion:{state}"
    if state == "running":
        ec2.stop_instances(InstanceIds=[instance_id])
        return "bastion:stopping"
    return f"bastion:skipped-state={state}"


def _notify_error(action: str, error_trace: str, partial_results: dict) -> None:
    topic_arn = os.environ.get("SNS_TOPIC_ARN", "").strip()
    if not topic_arn:
        return
    env_name = os.environ.get("ENV_NAME", "unknown")
    subject = f"[Alert] {env_name} scheduler '{action or 'unknown'}' failed"[:100]
    message = (
        f"Environment: {env_name}\n"
        f"Action: {action or 'unknown'}\n"
        f"Partial results: {json.dumps(partial_results)}\n\n"
        f"Error:\n{error_trace}"
    )
    try:
        sns.publish(TopicArn=topic_arn, Subject=subject, Message=message)
    except Exception:
        logger.exception("Failed to publish scheduler error notification to SNS")


def lambda_handler(event, context):
    action = (event or {}).get("action", "").strip().lower()
    cluster = os.environ["ECS_CLUSTER_NAME"]
    service = os.environ["ECS_SERVICE_NAME"]
    db_id = os.environ["RDS_INSTANCE_ID"]
    bastion_id = os.environ.get("BASTION_INSTANCE_ID", "")
    start_desired_count = int(os.environ.get("START_DESIRED_COUNT", "1"))

    results = {}
    try:
        if action == "stop":
            results["ecs"] = _stop_ecs(cluster, service)
            results["rds"] = _stop_rds(db_id)
            results["bastion"] = _stop_bastion(bastion_id)
        elif action == "start":
            # Start RDS first and wait until available so ECS tasks pass health checks cleanly.
            results["rds"] = _start_rds_and_wait(db_id)
            results["ecs"] = _start_ecs(cluster, service, start_desired_count)
            results["bastion"] = "bastion:kept-stopped"
        else:
            raise ValueError(f"Unsupported scheduler action: {action!r}")
    except Exception:
        logger.exception("Scheduler error during action=%s", action)
        _notify_error(action, traceback.format_exc(), results)
        raise

    logger.info("Scheduler action=%s results=%s", action, json.dumps(results))
    return {"action": action, "results": results}
