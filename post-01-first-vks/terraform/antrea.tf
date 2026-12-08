# Antrea <-> NSX integration. Must exist before the Cluster so the cluster's
# antrea addon is rendered with these values from the first deploy.
resource "kubectl_manifest" "antrea_config" {
  yaml_body = yamlencode({
    apiVersion = "addons.kubernetes.vmware.com/v1alpha1"
    kind       = "AddonConfig"
    metadata = {
      name      = "${var.cluster_name}-antrea"
      namespace = var.namespace
    }
    spec = {
      values = {
        antreaNSX = { enable = var.antrea_nsx_enable }
      }
    }
  })
}
