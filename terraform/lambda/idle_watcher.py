import os
from datetime import datetime, timedelta, timezone
import boto3

ecs = boto3.client("ecs")
cw = boto3.client("cloudwatch")

def handler(event, context):
    cluster = os.environ["CLUSTER"]
    names = os.environ["SERVICES"].split(",")
    end = datetime.now(timezone.utc)
    start = end - timedelta(minutes=int(os.environ["IDLE_MINUTES"]))
    data = cw.get_metric_data(
        MetricDataQueries=[{"Id":"r","MetricStat":{"Metric":{
            "Namespace":"AWS/ApplicationELB","MetricName":"RequestCount",
            "Dimensions":[{"Name":"LoadBalancer","Value":os.environ["LB"]}]},
            "Period":60,"Stat":"Sum"},"ReturnData":True}],
        StartTime=start, EndTime=end)
    requests = sum(data["MetricDataResults"][0].get("Values", []))
    services = ecs.describe_services(cluster=cluster, services=names)["services"]
    desired = 1 if requests > 0 else 0
    for service in services:
        if service["desiredCount"] != desired:
            ecs.update_service(cluster=cluster, service=service["serviceName"],
                               desiredCount=desired)
    result = {"requests": requests, "desired": desired}
    print(result)
    return result

