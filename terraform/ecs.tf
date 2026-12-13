# Cloud-to-Device OTA Manager ECS cluster definition
resource "aws_ecs_cluster" "cloud_to_device_ota_manager_cluster" {
  name = "cloud-to-device-ota-manager-cluster"
}

resource "aws_ecs_cluster_capacity_providers" "cloud_to_device_ota_manager_capacity_provider" {
  cluster_name      = aws_ecs_cluster.cloud_to_device_ota_manager_cluster.name
  capacity_providers = ["FARGATE"]
  
  default_capacity_provider_strategy {
    capacity_provider = "FARGATE"
    weight            = 1
  }
}
