# VKS from Zero

Files for the VKS from Zero series on [jonschulz.com](https://jonschulz.com), by Jon Schulz. The posts are the walkthrough. The YAML, Terraform, and sample output in this repo are what those posts apply.

Tested on VCF 9.1.1 with an NSX VPC Supervisor, Avi, and VKS.

## Changelog

* **2026-12-21**
  * Post 4: `post-04-upgrade/` has the vks-blog-01 Cluster YAML and the Terraform `variables.tf`, both bumped to v1.35.8, plus sample probe, timeline, Avi/NSX, and package output
* **2026-12-07**
  * Post 2: Avi credentials are `yaml/avi-secret.yaml`. Fill in a copy named `*-secret.local.yaml` and keep that copy out of git.
  * Initial scaffold: posts 1–3, with placeholders for the upgrade and VCF Operations posts

## Bill of materials

Versions below are the ones the posts ran. Post 4 will move the guest clusters from v1.35.2 to v1.35.8.

| Component | Version |
| --- | --- |
| VCF | 9.1.1 |
| NSX | 9.1.1 (VPC) |
| Avi Load Balancer | 32.1.1 |
| VKS | 3.6 (`vks-standard-packages` 3.6.0) |
| Supervisor Kubernetes | v1.34.9+vmware.1 |
| ClusterClass | `builtin-generic-v3.6.0` in `vmware-system-vks-public` |
| Guest Kubernetes | v1.35.2+vmware.1-vkr.3, stored as v1.35.2+vmware.1 (posts 1–3). Post 4: v1.35.2 to v1.35.8 |
| Node OS | Photon OS 5 |
| Antrea | 2.5.1+vmware.2-tkg.1, NSX interworking 1.5.0 |
| AKO | 2.1.4+vmware.1-vks.1 |
| kubectl | v1.35.10 |
| kubectl vsphere plugin | 9.1.1.0 |
| Terraform | v1.17.0 (required `>= 1.6.0`) |
| alekc/kubectl | v3.0.0 (constraint `~> 3.0`) |
| VM class | `best-effort-small` (2 vCPU / 4 GiB) |
| Storage classes | `vks-storage-policy`, `vks-storage-policy-latebinding` |

## Prerequisites

You need a vSphere Namespace on that Supervisor, with edit permission, at least one VM class, a storage class that has quota, and a content library of VKS node images. kubectl and the kubectl vsphere plugin come from the Supervisor landing page. Post 1's second build needs Terraform 1.6 or newer. Posts 2 and 3 need an Avi controller and an account that can create virtual services. The post 2 Secret can leave `certificateAuthorityData` empty, or hold the controller CA PEM.

The vSphere password stays in an env file you source into the shell. The Avi username and password go in a local copy of the post 2 Secret. Each post's "What You'll Need" section has the lab-specific checklist. This README stays at the versions and the folders.

## Posts

| Post | Title | Folder | What is here |
| --- | --- | --- | --- |
| 1 | [Same Cluster, Two Recipes](https://jonschulz.com/2026/11/05/same-cluster-two-recipes-your-first-nsx-integrated-vks-cluster-with-cluster-api-yaml-and-terraform/) | [`post-01-first-vks`](post-01-first-vks/) | `yaml/`: Antrea AddonConfig and the vks-blog-01 Cluster. `terraform/`: provider, variables, `antrea.tf`, `cluster.tf`, outputs for vks-blog-02. `output/`: discovery, apply timings, and the NSX check. |
| 2 | [Pin It to Win It: Load Balancer Classes and Avi Prep for VKS](https://jonschulz.com/2026/12/08/pin-it-to-win-it-load-balancer-classes-and-avi-prep-for-vks/) | [`post-02-avi-ako`](post-02-avi-ako/) | `yaml/avi-secret.yaml`, a Secret with placeholders for the Avi username, password, and controller CA. |
| 3 | [The Crash Loop That Wasn't Storage: Installing AKO and Testing the VIP](https://jonschulz.com/2026/12/15/the-crash-loop-that-wasnt-storage-installing-ako-and-testing-the-vip/) | [`post-03-avi-ako-install`](post-03-avi-ako-install/) | `yaml/`: AKO AddonConfig and AddonInstall, log-reader pod, nginx-app, and the avi-lb Service. `output/`: install timings, AKO logs, curl, and Avi/NSX excerpts. |
| 4 | One Hop, No Drop | [`post-04-upgrade`](post-04-upgrade/) | `yaml/vks-blog-01.yaml`: the post 1 Cluster with the version bumped to v1.35.8. `terraform/variables.tf`: post 1 variables with `k8s_version` bumped to v1.35.8. `output/`: probe summary, rollout timelines, Avi/NSX before and after, and the package diff. |
| 5 | VCF Operations dashboards | [`post-05-vcf-ops`](post-05-vcf-ops/) | Coming soon. |

## Scrubbing and how to use

Copy a post's folder, then replace the generic values with yours. The files use the same placeholders as the posts:

* Namespace `vks-ns-01`
* Clusters `vks-blog-01` (YAML) and `vks-blog-02` (Terraform)
* Hosts `supervisor.example.com`, `nsx.example.com`, and `avi.example.com` (`10.0.0.50`)
* Users `user@example.com` and `svc-ako-example`
* Avi cloud `Cloud-nsx-example`
* VPC path `vks-ns-01_xxxxx`
* Control-plane VIP `10.0.20.11:6443`, demo VIP `10.0.20.13`, node addresses `172.16.0.35` and `172.16.0.36`
* Guest networks from post 1: pod CIDR `192.168.0.0/16`, service CIDR `10.96.0.0/12`
* Identifiers left as `<sup-prefix>`, `<sha1>`, `<project-id>`, `<cluster>`, `<avi-username>`, and `<avi-password>`

`KUBECTL_VSPHERE_PASSWORD` comes from the environment. For the Avi Secret, copy `post-02-avi-ako/yaml/avi-secret.yaml` to a name like `avi-secret.local.yaml`, fill in the username and password, and apply that copy on the Supervisor context. `.gitignore` ignores `*-secret.local.yaml`. `stringData` is plain text, so the values do not need base64 encoding. An empty `certificateAuthorityData` skips CA verification of the Avi controller. Paste the controller CA PEM into that field when you want AKO to verify it.

Sample files under `output/` are trimmed excerpts from the posts, with the same placeholders. They record one lab run.

Kubeconfigs, env files, filled-in Avi Secrets (`*-secret.local.yaml`), CA files, tokens, and Terraform state stay out of git. `.gitignore` covers them.
