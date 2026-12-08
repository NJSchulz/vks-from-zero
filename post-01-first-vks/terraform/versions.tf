terraform {
  required_version = ">= 1.6.0"
  required_providers {
    kubectl = {
      source  = "alekc/kubectl"
      version = "~> 3.0"
    }
  }
}

# No credentials here: the provider reuses the kubeconfig written by
# `kubectl vsphere login ... --tanzu-kubernetes-cluster-namespace <ns>`.
provider "kubectl" {
  load_config_file = true
  config_path      = pathexpand(var.kubeconfig_path)
  config_context   = var.supervisor_context
}
