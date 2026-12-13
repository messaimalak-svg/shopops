# ShopOps EKS Worker Recovery Post-Mortem

- **Date:** 13 December 2026
- **Impact:** Storefront and monitoring workloads were unavailable while the EKS cluster had no Ready workers. Existing persistent volumes and application data were retained.
- **Detection:** `kubectl get nodes` returned no nodes; retail and monitoring pods were Pending and the UI HPA could not obtain metrics.

## Timeline (UTC, approximate)

| Time | Event |
|---|---|
| 02:21 | Workloads were waiting for worker capacity; pods could not be scheduled. |
| 05:51 | Terraform began replacing the degraded managed node group with corrected AL2023 NodeConfig. |
| 05:59 | New workers registered after the duplicate `LabRole` mapping was reduced to the instance-ID mapping. |
| By 06:13 | Workers and workloads were Ready; persistent claims remained Bound, the storefront returned HTTP 200, and the topology page reported all four services Healthy. |

## Recovery Validation

A read-only 120-second Artillery ramp generated about 12,500 successful HTTP responses; 11 requests timed out during peak load. The UI HPA scaled from 2 to 5 replicas. The test only browsed the storefront, catalog, and topology pages and made no cart or order changes.

## Root Cause

The Learner Lab service control policy denied the `ec2:DescribeInstances` lookup used by the original Amazon Linux 2023 node bootstrap. The old managed node group therefore became degraded and no worker registered. The recovery launch template enabled `InstanceIdNodeName`, but `aws-auth` contained both the legacy hostname mapping and the instance-ID mapping for the same `LabRole`. The duplicate mapping prevented consistent node identity until the old entry was removed.

## Contributing Factors

- Node authentication depended on a hostname lookup unavailable under the Learner Lab policy.
- All workloads accumulated on the first Ready node while the second worker was joining. The `us-east-1b` node reached its 17-pod limit, temporarily delaying the MySQL pod whose persistent volume is in that zone.
- No custom CrashLoopBackOff alert or ShopOps Grafana dashboard was provisioned before the incident.

## Resolution and Follow-up

Terraform replaced the managed node group with the NodeConfig workaround and reconciled the single `system:node:{{SessionName}}` mapping. One redundant CoreDNS pod was rescheduled to the underused availability zone, freeing capacity for MySQL. The replacement nodes and services became healthy without deleting persistent volumes.

| Action | Status |
|---|---|
| Add a CrashLoopBackOff Prometheus alert and provisioned cluster dashboard | Added to Terraform |
| Add an idempotent monthly USD 10 AWS Budget setup script | Added; run during lab setup |
| Keep S3 state versioning and native lock-file locking enabled | Documented |
| Recheck pod density and zone distribution after node-group changes | Include in deployment verification |
