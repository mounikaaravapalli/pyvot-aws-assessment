import os
from datetime import datetime, timedelta, timezone
import boto3

ecs = boto3.client("ecs")
cw = boto3.client("cloudwatch")


def handler(event, context):
    cluster = os.environ["CLUSTER"]
    names = os.environ["SERVICES"].split(",")

    end = datetime.now(timezone.utc)
    start = end - timedelta(
        minutes=int(os.environ["IDLE_MINUTES"])
    )

    data = cw.get_metric_data(
        MetricDataQueries=[
            {
                "Id": "requests",
                "MetricStat": {
                    "Metric": {
                        "Namespace": "AWS/ApplicationELB",
                        "MetricName": "RequestCount",
                        "Dimensions": [
                            {
                                "Name": "LoadBalancer",
                                "Value": os.environ["LB"],
                            }
                        ],
                    },
                    "Period": 60,
                    "Stat": "Sum",
                },
                "ReturnData": True,
            },
            {
                "Id": "errors503",
                "MetricStat": {
                    "Metric": {
                        "Namespace": "AWS/ApplicationELB",
                        "MetricName": "HTTPCode_ELB_503_Count",
                        "Dimensions": [
                            {
                                "Name": "LoadBalancer",
                                "Value": os.environ["LB"],
                            }
                        ],
                    },
                    "Period": 60,
                    "Stat": "Sum",
                },
                "ReturnData": True,
            },
        ],
        StartTime=start,
        EndTime=end,
    )

    traffic = sum(
        sum(result.get("Values", []))
        for result in data["MetricDataResults"]
    )

    services = ecs.describe_services(
        cluster=cluster,
        services=names,
    )["services"]

    desired = 1 if traffic > 0 else 0

    for service in services:
        if service["desiredCount"] != desired:
            ecs.update_service(
                cluster=cluster,
                service=service["serviceName"],
                desiredCount=desired,
            )

    result = {"requests": traffic, "desired": desired}
    print(result)
    return result