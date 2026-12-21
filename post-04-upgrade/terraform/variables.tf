variable "kubeconfig_path" {
  description = "Path to the kubeconfig written by kubectl vsphere login. Credentials stay in that file, outside Terraform."
  type        = string
  default     = "~/.kube/config"
}

variable "supervisor_context" {
  description = "kubectl context for the vSphere Namespace."
  type        = string
  default     = "vks-ns-01"
}

variable "namespace" {
  description = "vSphere Namespace that owns the cluster."
  type        = string
  default     = "vks-ns-01"
}

variable "cluster_name" {
  description = "Guest cluster name. The YAML build is vks-blog-01. This Terraform build defaults to vks-blog-02."
  type        = string
  default     = "vks-blog-02"
}

variable "k8s_version" {
  # Use the normalized form (no -vkr.N suffix). The admission webhook rewrites
  # "v1.35.x+vmware.N-vkr.M" to "v1.35.x+vmware.N"; using the KR name here
  # shows up as permanent drift on spec.topology.version in every plan.
  description = "Kubernetes version as stored on the Cluster, e.g. v1.35.2+vmware.1"
  type        = string
  default     = "v1.35.8+vmware.2" # was "v1.35.2+vmware.1"; KR is v1.35.8+vmware.2-vkr.3
}

variable "cluster_class" {
  description = "ClusterClass name. builtin-generic-v3.6.0 lives in vmware-system-vks-public."
  type        = string
  default     = "builtin-generic-v3.6.0"
}

variable "cluster_class_namespace" {
  description = "Namespace of the ClusterClass."
  type        = string
  default     = "vmware-system-vks-public"
}

variable "control_plane_replicas" {
  description = "Control plane replicas."
  type        = number
  default     = 1
}

variable "worker_replicas" {
  description = "Worker replicas in node-pool-01."
  type        = number
  default     = 2
}

variable "os_name" {
  description = "Value for the resolve-os-image annotation (os-name=)."
  type        = string
  default     = "photon"
}

variable "vm_class" {
  description = "VM class bound to the vSphere Namespace."
  type        = string
  default     = "best-effort-small"
}

variable "storage_class" {
  description = "Storage class for cluster nodes. Confirm the namespace has quota for it."
  type        = string
  default     = "vks-storage-policy-latebinding"
}

variable "pv_storage_classes" {
  description = "Storage classes the guest cluster may use for persistent volumes."
  type        = list(string)
  default     = ["vks-storage-policy", "vks-storage-policy-latebinding"]
}

variable "pv_default_storage_class" {
  description = "Default storage class inside the guest cluster."
  type        = string
  default     = "vks-storage-policy"
}

variable "pod_cidr" {
  description = "Pod CIDR for this guest cluster. Ranges can be reused across clusters."
  type        = string
  default     = "192.168.0.0/16"
}

variable "service_cidr" {
  description = "Service CIDR for this guest cluster."
  type        = string
  default     = "10.96.0.0/12"
}

variable "antrea_nsx_enable" {
  description = "Turn on Antrea-NSX interworking in the pre-created AddonConfig."
  type        = bool
  default     = true
}
