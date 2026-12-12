#!/usr/bin/env bash
set -euo pipefail

kubectl delete svc --all -n retail --ignore-not-found
helm uninstall kube-prometheus-stack -n monitoring --ignore-not-found
kubectl delete pvc --all -n monitoring --ignore-not-found
kubectl delete pvc --all -n retail --ignore-not-found

cd "$(dirname "$0")/../terraform/eks/default"
terraform destroy -auto-approve
