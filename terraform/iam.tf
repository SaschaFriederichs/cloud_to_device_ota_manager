# Service-linked role (AWSServiceRoleForECS)
# Allows the ECS control plane itself to manage background 
# infrastructure (e.g., registering targets with Load
# Balancers, managing Elastic Network Interfaces, Service
# Discovery)
# Automatically created by AWS

# Task execution role
# Allows ECS-Agent / Fargate-Agent to download container
# images from ECR, send logs to CloudWatch and accesses
# secrets from SecretsManager

# Task role
# Allows containerized application to access resources

# User / CI/CD role
# Allows infrastructure creation and destruction
# Created during setup of the GitHub deployment chain