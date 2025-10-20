# Scalable Go REST API Deployment on AWS and GCP

This project provides a complete, production-ready infrastructure-as-code solution for deploying a containerized Golang REST API on either AWS or GCP. The architecture is designed for high availability and scalability, capable of handling significant concurrent traffic.

The entire infrastructure is provisioned using **Terraform**, and the deployment process is automated with a **GitLab CI/CD pipeline**.

## Core Features

-   **Cloud Agnostic:** Includes parallel, complete setups for both AWS and GCP.
-   **High Availability:** Uses multi-zone/multi-AZ deployments for both compute and database layers.
-   **Auto-Scaling:** Automatically scales compute instances based on load to handle traffic spikes and optimize costs.
-   **Infrastructure as Code (IaC):** The entire infrastructure is defined in Terraform, ensuring it is versionable, repeatable, and easy to manage.
-   **Automated CI/CD:** A GitLab CI pipeline automates building the Docker image, provisioning infrastructure, and deploying the application with zero downtime.
-   **Secure by Design:** Follows the principle of least privilege with private subnets and granular firewall rules.

---

## Architecture Diagrams

### Cloud Provider: AWS

```
Users -> Route 53 (DNS) -> Application Load Balancer -> EC2 Auto Scaling Group -> RDS (Multi-AZ)
```

### Cloud Provider: GCP

```
Users -> Cloud DNS -> Global HTTP(S) Load Balancer -> Managed Instance Group (MIG) -> Cloud SQL (HA)
```

---

## Tech Stack

| Component                | AWS Implementation                               | GCP Implementation                                     |
| ------------------------ | ------------------------------------------------ | ------------------------------------------------------ |
| **Compute**              | EC2 Instances in an Auto Scaling Group (ASG)     | Compute Engine VMs in a Managed Instance Group (MIG)   |
| **Database**             | Amazon RDS for PostgreSQL (Multi-AZ)             | Cloud SQL for PostgreSQL (High Availability)           |
| **Load Balancing**       | Application Load Balancer (ALB)                  | Global External HTTP(S) Load Balancer                  |
| **Networking (VPC)**     | AWS VPC with Public/Private Subnets              | Google VPC with Private Subnets & Private Service Access |
| **DNS**                  | AWS Route 53                                     | Google Cloud DNS                                       |
| **Container Registry**   | Amazon ECR (Implicit in pipeline)                | Google Artifact Registry                               |
| **IaC**                  | Terraform                                        | Terraform                                              |
| **CI/CD**                | GitLab CI/CD                                     | GitLab CI/CD                                           |
| **Containerization**     | Docker                                           | Docker                                                 |

---

## Prerequisites

Before you begin, ensure you have the following installed and configured:

1.  **Terraform CLI** (version 1.0.0+)
2.  **GitLab Account**
3.  A **Domain Name** you can manage DNS for.
4.  **Cloud-Specific Tools:**
    *   For **AWS**: [AWS CLI](https://aws.amazon.com/cli/) installed and configured.
    *   For **GCP**: [gcloud CLI](https://cloud.google.com/sdk/docs/install) installed and configured.

## Project Structure

```
.
├── live
│   ├── dev
│   │   ├── main.tf             
│   │   ├── terraform.tfvars    
│   │   └── variables.tf
│   └── prod
│       └── ...                 
└── modules
│   ├── compute
│   │   └── main.tf             
│   ├── database
│   │   └── main.tf             
│   └── vpc
│       └── main.tf             
├── .gitlab-ci.yml              
├── Dockerfile                  
└── README.md
|__DIAGRAM.png             

```

---

## Deployment Steps

### 1. Clone the Repository

```bash
git clone <your-repository-url>
cd <your-repository>
```

### 2. Configure Your Environment

This project is structured to manage multiple environments (e.g., `dev`, `prod`). I will configure the `dev` environment.

**Choose your cloud provider and follow the relevant steps:**

####  AWS

1.  **Authenticate**: Make sure your AWS CLI is configured with credentials that have sufficient permissions to create the resources.
    ```bash
    aws configure
    ```
2.  **Edit Configuration**: Open the `live/dev/terraform.tfvars` file and update the variables with your specific values. At a minimum, you must set:
    *   `region`
    *   `db_password` (For production, use AWS Secrets Manager instead of a plain-text password).

####  GCP

1.  **Authenticate**: Log in with the gcloud CLI and set your project.
    ```bash
    gcloud auth application-default login
    gcloud config set project YOUR_PROJECT_ID
    ```
2.  **Enable APIs**: Ensure the required APIs are enabled in your GCP project (Compute Engine, Cloud SQL Admin, Service Networking).
3.  **Edit Configuration**: Open the `live/dev/terraform.tfvars` file for GCP and update the variables:
    *   `project_id`
    *   `region`
    *   `domain_name` (e.g., `dev.yourdomain.com`)
    *   `db_password` (For production, use Google Secret Manager).

### 3. Provision the Infrastructure Manually (First Time)

You can deploy the infrastructure directly from your local machine.

```bash
# Navigate to the environment you want to deploy
cd live/dev

# Initialize Terraform
terraform init

# Review the plan
terraform plan

# Apply the changes to create the infrastructure
terraform apply
```
After applying, Terraform will output the IP address or DNS name of the load balancer. You will need to point your domain's A or CNAME record to this value in your DNS provider.

### 4. Setting Up CI/CD Automation with GitLab

1.  **Push the repository** to your GitLab account.
2.  **Configure CI/CD Variables** in your GitLab project under `Settings > CI/CD > Variables`.
    *   **For an AWS Deployment**:
        *   `AWS_ACCESS_KEY_ID`: Your AWS access key.
        *   `AWS_SECRET_ACCESS_KEY`: Your AWS secret key. (Mask this variable).
        *   `AWS_DEFAULT_REGION`: The AWS region (e.g., `us-east-1`).
    *   **For a GCP Deployment**:
        *   `GCP_PROJECT_ID`: Your GCP project ID.
        *   `ARTIFACT_REGISTRY_URL`: The URL to your Artifact Registry repo (e.g., `us-central1-docker.pkg.dev/my-project/my-repo`).
        *   `GCP_SERVICE_ACCOUNT_KEY`: The full JSON content of the service account key you created. (Mask this variable).

### 5. The CI/CD Workflow

Once variables are set, the `.gitlab-ci.yml` pipeline is active.

1.  **Commit Code:** When you push changes to your Go application (`.go` files, `Dockerfile`), the `build` stage will run automatically, creating a new version of your Docker image and pushing it to the container registry.
2.  **Deploy:** After the build is successful, you can manually trigger the `deploy` job in the GitLab pipeline. This will perform a zero-downtime rolling update of your application on the EC2/Compute Engine instances.
3.  **Update Infrastructure:** When you push changes to Terraform files (`.tf`), the `plan` stage will run. You can then manually trigger the `apply` job to safely update your cloud infrastructure.

---

## Cleaning Up

To avoid ongoing costs, you can destroy all the created infrastructure.

**IMPORTANT**: This action is irreversible and will delete your database, servers, and all other resources.

```bash
# Navigate to the environment you want to destroy
cd live/dev

# Destroy all resources
terraform destroy
```