# Required ECS setup for Cloud-to-Device OTA Manager
# - Cluster
# - Capacity provider
# - Task
# - Service

# Cloud-to-Device OTA Manager ECS cluster definition
resource "aws_ecs_cluster" "cloud_to_device_ota_manager_cluster" {
  name = "cloud-to-device-ota-manager-cluster"
}

# ECS cluster capacity-provider
resource "aws_ecs_cluster_capacity_providers" "cloud_to_device_ota_manager_capacity_provider" {
  cluster_name       = aws_ecs_cluster.cloud_to_device_ota_manager_cluster.name
  capacity_providers = ["FARGATE"]

  default_capacity_provider_strategy {
    capacity_provider = "FARGATE"
    weight            = 1
  }
}

# ECS task definition
resource "aws_ecs_task_definition" "cloud_to_device_ota_manager_task" {
  family                   = "cloud-to-device-ota-manager-fargate-task"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = "256"
  memory                   = "512"

  container_definitions = jsonencode([
    {
      name      = "cloud-to-device-ota-manager-container"
      image     = "nginx:latest" # Hier dein eigenes Docker-Image eintragen
      essential = true
      portMappings = [
        {
          containerPort = 80
          hostPort      = 80
          protocol      = "tcp"
        }
      ]
    }
  ])
}

# ECS service definition
resource "aws_ecs_service" "cloud_to_device_ota_manager_service" {
  name                              = "cloud-to-device-ota-manager-fargate-service"
  cluster                           = aws_ecs_cluster.cloud_to_device_ota_manager_cluster.id
  task_definition                   = aws_ecs_task_definition.cloud_to_device_ota_manager_task.arn
  desired_count                     = 2
  launch_type                       = "FARGATE"
  platform_version                  = "LATEST"
  health_check_grace_period_seconds = 300
  enable_execute_command            = true

  network_configuration {
    subnets = [
      aws_subnet.private_subnet_1.id,
      aws_subnet.private_subnet_2.id
    ]
    security_groups  = [aws_security_group.private_app_security_group.id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.ota_target_group.arn
    container_name   = "cloud-to-device-ota-manager-container"
    container_port   = 80
  }
}



