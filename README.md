![Banner](./docs/images/banner.png)

<div align="center">
  <div align="center">

[![Stars](https://img.shields.io/github/stars/aws-containers/retail-store-sample-app)](Stars)
![GitHub License](https://img.shields.io/github/license/aws-containers/retail-store-sample-app?color=green)
![Dynamic JSON Badge](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fraw.githubusercontent.com%2Faws-containers%2Fretail-store-sample-app%2Frefs%2Fheads%2Fmain%2F.release-please-manifest.json&query=%24%5B%22.%22%5D&label=release)
![GitHub Release Date](https://img.shields.io/github/release-date/aws-containers/retail-store-sample-app)

  </div>

  <strong>
  <h2>AWS Containers Retail Sample</h2>
  </strong>
</div>

This is a sample application designed to illustrate various concepts related to containers on AWS. It presents a sample retail store application including a product catalog, shopping cart and checkout.

It provides:

- A demo store-front application with themes, pages to show container and application topology information, generative AI chat bot and utility functions for experimentation and demos.
- An optional distributed component architecture using various languages and frameworks
- A variety of different persistence backends for the various components like MariaDB (or MySQL), DynamoDB and Redis
- The ability to run in different container orchestration technologies like Docker Compose, Kubernetes etc.
- Pre-built container images for both x86-64 and ARM64 CPU architectures
- All components instrumented for Prometheus metrics and OpenTelemetry OTLP tracing
- Support for Istio on Kubernetes
- Load generator which exercises all of the infrastructure

See the [features documentation](./docs/features.md) for more information.

**This project is intended for educational purposes only and not for production use**

![Screenshot](/docs/images/screenshot.png)

## ShopOps AWS Learner Lab deployment

This fork includes a learner-lab adaptation for deploying the retail store on Amazon EKS.

### Requirements

- AWS Academy Learner Lab access
- An AWS session with the `LabRole` IAM role
- Terraform, AWS CLI, kubectl, Helm, Docker, and Trivy

### Initialize the Learner Lab

```shell
aws sts get-caller-identity
aws iam get-role --role-name LabRole
./scripts/setup-lab.sh
bash ./scripts/create-budget.sh
```

Before provisioning, restrict Jenkins access to your current public IP. Keep this value in your terminal environment; do not commit it:

```powershell
$env:TF_VAR_jenkins_allowed_cidr = "YOUR_PUBLIC_IP/32"
```

Jenkins also allows the IPv4 ranges published by GitHub for webhook delivery. Refresh `jenkins_github_webhook_cidrs` in `terraform/eks/default/variables.tf` from `https://api.github.com/meta` if GitHub changes its `hooks` ranges.

Create the remote-state backend with the bucket printed by `setup-lab.sh`, then deploy:

```shell
cd terraform/eks/default
terraform init -reconfigure \
  -backend-config="bucket=shopops-terraform-state-<ACCOUNT_ID>" \
  -backend-config="key=shopops/terraform.tfstate" \
  -backend-config="region=us-east-1" \
  -backend-config="encrypt=true" \
  -backend-config="use_lockfile=true"
terraform plan
terraform apply
terraform output -raw configure_kubectl
kubectl get nodes
kubectl get pods -n retail
kubectl get svc -n retail
```

The deployment uses:

- EKS 1.36 with two managed `t3.medium` nodes
- Public subnets and no NAT gateway
- `LabRole` for the cluster, nodes, Jenkins, Lambda, and AWS operations
- DynamoDB tables `shopops-carts` and `shopops-incidents`
- ECR repositories named `retail-ui`, `retail-cart`, `retail-catalog`, `retail-checkout`, and `retail-orders`
- Prometheus and Grafana in `monitoring`, with gp3 persistent storage
- Metrics Server for UI HPA CPU metrics
- A CloudWatch CPU alarm, SNS topic, Python Lambda, DynamoDB incidents, and S3 incident reports
- UI HPA scaling from 2 to 5 replicas

The setup uses S3 versioning and Terraform's native S3 lock file (`use_lockfile=true`); a separate DynamoDB state-lock table is not required. The monthly USD 10 AWS Budget tracks cost but does not stop spending or send notifications until a subscriber is configured. AWS Budgets permissions can be restricted in learner accounts; the budget script reports any failure.

Run a bounded, read-only HPA load test from the cluster:

```shell
kubectl create configmap shopops-load-test -n retail \
  --from-file=scenario.yml=src/load-generator/shopops-readonly.yml \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -f src/load-generator/kubernetes-job.yaml
kubectl get hpa -n retail
kubectl logs -n retail job/shopops-readonly-load --follow
kubectl get hpa -n retail
kubectl delete job shopops-readonly-load -n retail
kubectl delete configmap shopops-load-test -n retail
```

Run `kubectl get hpa -n retail --watch` in a second terminal while the Job runs. The scenario only browses the storefront, catalog, and topology endpoints; it does not add carts or submit orders. The Job is also removed automatically ten minutes after it completes.

## Monitoring and Recovery

- Prometheus raises `ShopOpsCrashLoopBackOff` when a container remains in `CrashLoopBackOff` for five minutes.
- Grafana provisions the **ShopOps Cluster Health** dashboard with node CPU and memory, pod restarts, CrashLoopBackOff containers, and UI HPA replicas.
- Open Grafana locally with:

  ```shell
  kubectl -n monitoring port-forward svc/kube-prometheus-stack-grafana 3000:80
  ```

  Then visit `http://localhost:3000`. The dashboard JSON is in `terraform/eks/default/values/shopops-overview.json`.
- Jenkins automatically rolls back the UI deployment if its rollout does not become healthy within three minutes.
- See [POST_MORTEM.md](./POST_MORTEM.md) for the documented EKS worker recovery.

The Jenkins pipeline in `Jenkinsfile` builds only `src/ui`, scans it with Trivy, pushes to ECR, and performs an EKS rolling rollout.

If your public IP changes, update the environment variable and apply the Terraform change again.

Before ending a Learner Lab session, run:

```shell
./scripts/cleanup.sh
```

This cleanup command destroys the Terraform-managed AWS stack and deletes Kubernetes persistent volume claims. Export any data you need before running it.

## Application Architecture

The application has been deliberately over-engineered to generate multiple de-coupled components. These components generally have different infrastructure dependencies, and may support multiple "backends" (example: Carts service supports MongoDB or DynamoDB).

![Architecture](/docs/images/architecture.png)

| Component                  | Language | Container Image                                                             | Helm Chart                                                                        | Description                             |
| -------------------------- | -------- | --------------------------------------------------------------------------- | --------------------------------------------------------------------------------- | --------------------------------------- |
| [UI](./src/ui/)            | Java     | [Link](https://gallery.ecr.aws/aws-containers/retail-store-sample-ui)       | [Link](https://gallery.ecr.aws/aws-containers/retail-store-sample-ui-chart)       | Store user interface                    |
| [Catalog](./src/catalog/)  | Go       | [Link](https://gallery.ecr.aws/aws-containers/retail-store-sample-catalog)  | [Link](https://gallery.ecr.aws/aws-containers/retail-store-sample-catalog-chart)  | Product catalog API                     |
| [Cart](./src/cart/)        | Java     | [Link](https://gallery.ecr.aws/aws-containers/retail-store-sample-cart)     | [Link](https://gallery.ecr.aws/aws-containers/retail-store-sample-cart-chart)     | User shopping carts API                 |
| [Orders](./src/orders)     | Java     | [Link](https://gallery.ecr.aws/aws-containers/retail-store-sample-orders)   | [Link](https://gallery.ecr.aws/aws-containers/retail-store-sample-orders-chart)   | User orders API                         |
| [Checkout](./src/checkout) | Node     | [Link](https://gallery.ecr.aws/aws-containers/retail-store-sample-checkout) | [Link](https://gallery.ecr.aws/aws-containers/retail-store-sample-checkout-chart) | API to orchestrate the checkout process |

## Quickstart

The following sections provide quickstart instructions for various platforms.

### Docker

This deployment method will run the application as a single container on your local machine using `docker`.

Pre-requisites:

- Docker installed locally

Run the container:

```
docker run -it --rm -p 8888:8080 public.ecr.aws/aws-containers/retail-store-sample-ui:1.0.0
```

Open the frontend in a browser window:

```
http://localhost:8888
```

To stop the container in `docker` use Ctrl+C.

### Docker Compose

This deployment method will run the application on your local machine using `docker-compose`.

Pre-requisites:

- Docker installed locally

Download the latest Docker Compose file and use `docker compose` to run the application containers:

```
wget https://github.com/aws-containers/retail-store-sample-app/releases/latest/download/docker-compose.yaml

DB_PASSWORD='<some password>' docker compose --file docker-compose.yaml up
```

Open the frontend in a browser window:

```
http://localhost:8888
```

To stop the containers in `docker compose` use Ctrl+C. To delete all the containers and related resources run:

```
docker compose -f docker-compose.yaml down
```

### Kubernetes

This deployment method will run the application in an existing Kubernetes cluster.

Pre-requisites:

- Kubernetes cluster
- `kubectl` installed locally

Use `kubectl` to run the application:

```
kubectl apply -f https://github.com/aws-containers/retail-store-sample-app/releases/latest/download/kubernetes.yaml
kubectl wait --for=condition=available deployments --all
```

Get the URL for the frontend load balancer like so:

```
kubectl get svc ui
```

To remove the application use `kubectl` again:

```
kubectl delete -f https://github.com/aws-containers/retail-store-sample-app/releases/latest/download/kubernetes.yaml
```

### Terraform

The following options are available to deploy the application using Terraform:

| Name                                             | Description                                                                                                     |
| ------------------------------------------------ | --------------------------------------------------------------------------------------------------------------- |
| [Amazon EKS](./terraform/eks/default/)           | Deploys the application to Amazon EKS using other AWS services for dependencies, such as RDS, DynamoDB etc.     |
| [Amazon EKS (Minimal)](./terraform/eks/minimal/) | Deploys the application to Amazon EKS using in-cluster dependencies instead of RDS, DynamoDB etc.               |
| [Amazon ECS](./terraform/ecs/default/)           | Deploys the application to Amazon ECS using other AWS services for dependencies, such as RDS, DynamoDB etc.     |
| [AWS App Runner](./terraform/apprunner/)         | Deploys the application to AWS App Runner using other AWS services for dependencies, such as RDS, DynamoDB etc. |

## Security

See [CONTRIBUTING](CONTRIBUTING.md#security-issue-notifications) for more information.

## License

This project is licensed under the MIT-0 License.

This package depends on and may incorporate or retrieve a number of third-party
software packages (such as open source packages) at install-time or build-time
or run-time ("External Dependencies"). The External Dependencies are subject to
license terms that you must accept in order to use this package. If you do not
accept all of the applicable license terms, you should not use this package. We
recommend that you consult your company’s open source approval policy before
proceeding.

Provided below is a list of External Dependencies and the applicable license
identification as indicated by the documentation associated with the External
Dependencies as of Amazon's most recent review.

THIS INFORMATION IS PROVIDED FOR CONVENIENCE ONLY. AMAZON DOES NOT PROMISE THAT
THE LIST OR THE APPLICABLE TERMS AND CONDITIONS ARE COMPLETE, ACCURATE, OR
UP-TO-DATE, AND AMAZON WILL HAVE NO LIABILITY FOR ANY INACCURACIES. YOU SHOULD
CONSULT THE DOWNLOAD SITES FOR THE EXTERNAL DEPENDENCIES FOR THE MOST COMPLETE
AND UP-TO-DATE LICENSING INFORMATION.

YOUR USE OF THE EXTERNAL DEPENDENCIES IS AT YOUR SOLE RISK. IN NO EVENT WILL
AMAZON BE LIABLE FOR ANY DAMAGES, INCLUDING WITHOUT LIMITATION ANY DIRECT,
INDIRECT, CONSEQUENTIAL, SPECIAL, INCIDENTAL, OR PUNITIVE DAMAGES (INCLUDING
FOR ANY LOSS OF GOODWILL, BUSINESS INTERRUPTION, LOST PROFITS OR DATA, OR
COMPUTER FAILURE OR MALFUNCTION) ARISING FROM OR RELATING TO THE EXTERNAL
DEPENDENCIES, HOWEVER CAUSED AND REGARDLESS OF THE THEORY OF LIABILITY, EVEN
IF AMAZON HAS BEEN ADVISED OF THE POSSIBILITY OF SUCH DAMAGES. THESE LIMITATIONS
AND DISCLAIMERS APPLY EXCEPT TO THE EXTENT PROHIBITED BY APPLICABLE LAW.

MariaDB Community License - [LICENSE](https://mariadb.com/kb/en/mariadb-licenses/)
MySQL Community Edition - [LICENSE](https://github.com/mysql/mysql-server/blob/8.0/LICENSE)
