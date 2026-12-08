output "cluster_name" {
  description = "Guest cluster name."
  value       = var.cluster_name
}

output "namespace" {
  description = "vSphere Namespace."
  value       = var.namespace
}

output "cluster_uid" {
  description = "UID of the Cluster object recorded on the last apply."
  value       = kubectl_manifest.vks_cluster.uid
}

output "login_command" {
  description = "kubectl vsphere login for the guest cluster. Export KUBECTL_VSPHERE_PASSWORD first. --insecure-skip-tls-verify is lab only."
  value       = "kubectl vsphere login --server supervisor.example.com --vsphere-username user@example.com --tanzu-kubernetes-cluster-namespace ${var.namespace} --tanzu-kubernetes-cluster-name ${var.cluster_name} --insecure-skip-tls-verify"
}
