locals {
  cluster = {
    apiVersion = "cluster.x-k8s.io/v1beta1"
    kind       = "Cluster"
    metadata = {
      name      = var.cluster_name
      namespace = var.namespace
      labels    = { blog = "first-vks", "managed-by" = "terraform" }
    }
    spec = {
      clusterNetwork = {
        pods          = { cidrBlocks = [var.pod_cidr] }
        services      = { cidrBlocks = [var.service_cidr] }
        serviceDomain = "cluster.local"
      }
      topology = {
        class          = var.cluster_class
        classNamespace = var.cluster_class_namespace
        version        = var.k8s_version
        controlPlane = {
          replicas = var.control_plane_replicas
          metadata = { annotations = { "run.tanzu.vmware.com/resolve-os-image" = "os-name=${var.os_name}" } }
        }
        workers = {
          machineDeployments = [{
            class    = "node-pool"
            name     = "node-pool-01"
            replicas = var.worker_replicas
            metadata = { annotations = { "run.tanzu.vmware.com/resolve-os-image" = "os-name=${var.os_name}" } }
          }]
        }
        variables = [
          { name = "vmClass", value = var.vm_class },
          { name = "storageClass", value = var.storage_class },
          { name = "vsphereOptions", value = { persistentVolumes = {
            availableStorageClasses = var.pv_storage_classes
            defaultStorageClass     = var.pv_default_storage_class
          } } },
        ]
      }
    }
  }
}

resource "kubectl_manifest" "vks_cluster" {
  yaml_body = yamlencode(local.cluster)

  # The AddonConfig must be in place before the Cluster is created
  # (and on destroy, the Cluster goes first, then the AddonConfig).
  depends_on = [kubectl_manifest.antrea_config]

  # Without this, `terraform destroy` only issues the delete and returns in ~1 s
  # while the cluster is still being torn down.
  wait = true

  # We post (and the provider reads back) v1beta1, whose top-level condition is
  # "Ready". The v1beta2 "Available" condition only appears under status.v1beta2
  # there, so waiting on type = "Available" never matches.
  wait_for {
    condition {
      type   = "Ready"
      status = "True"
    }
  }

  timeouts {
    create = "30m"
    update = "30m"
    delete = "15m"
  }
}
