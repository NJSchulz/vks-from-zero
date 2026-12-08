# Post 1: Same Cluster, Two Recipes

YAML and Terraform for [Same Cluster, Two Recipes](https://jonschulz.com/2026/11/05/same-cluster-two-recipes-your-first-nsx-integrated-vks-cluster-with-cluster-api-yaml-and-terraform/).

`vks-blog-01` is the YAML cluster. `vks-blog-02` is the Terraform cluster. Create the Antrea AddonConfig first, named `<cluster>-antrea`, so the addon controller adopts it and Antrea joins NSX on the first boot. A minimal AddonConfig sets only `antreaNSX.enable: true`.

Commands below run from this folder. The post applies YAML from `cluster-yaml/`. Those files are `yaml/` here.

## Run order (YAML)

Log in to the Supervisor. The password comes from the environment.

```bash
export KUBECTL_VSPHERE_PASSWORD="<from your secret store>"
kubectl vsphere login --server supervisor.example.com \
  --vsphere-username user@example.com \
  --tanzu-kubernetes-cluster-namespace vks-ns-01 \
  --insecure-skip-tls-verify
kubectl config use-context vks-ns-01
```

`--insecure-skip-tls-verify` is for a lab. Use a trusted certificate everywhere else.

Read what the namespace offers, apply the AddonConfig, then the Cluster:

```bash
kubectl get virtualmachineclasses
kubectl get storageclasses
kubectl get resourcequota -n vks-ns-01
kubectl get kr
kubectl get clusterclass -A
kubectl auth can-i create clusters.cluster.x-k8s.io -n vks-ns-01

kubectl apply -f yaml/vks-blog-01-antrea.yaml
kubectl get addonconfig vks-blog-01-antrea -n vks-ns-01
```

`READY=Unknown` is what you want before the cluster exists. See `output/addonconfig-before-cluster.txt`.

```bash
kubectl apply --dry-run=server -f yaml/vks-blog-01.yaml
kubectl apply -f yaml/vks-blog-01.yaml
```

`cluster.x-k8s.io/v1beta1` prints a deprecation warning on VCF 9.1.1. This is the manifest the post applied.

```bash
kubectl get cluster vks-blog-01 -n vks-ns-01 -w
kubectl get cluster vks-blog-01 -n vks-ns-01 \
  -o jsonpath='{range .status.conditions[*]}{.type}={.status} {.reason} {.lastTransitionTime}{"\n"}{end}'
```

Then the guest cluster:

```bash
kubectl vsphere login --server supervisor.example.com \
  --vsphere-username user@example.com \
  --tanzu-kubernetes-cluster-namespace vks-ns-01 \
  --tanzu-kubernetes-cluster-name vks-blog-01 \
  --insecure-skip-tls-verify
kubectl config use-context vks-blog-01
kubectl get nodes -o wide
kubectl get pods -n vmware-system-antrea
kubectl get pods -n kube-system | grep antrea
kubectl get pkgi -n vmware-system-tkg | grep antrea
kubectl -n vmware-system-tkg get secret vks-blog-01-antrea-data-values \
  -o jsonpath='{.data.values\.yaml}' | base64 -d | yq '.antrea_nsx.enable'
```

The rendered data-values key is `antrea_nsx`, which is the name to read back. `output/nsx-check.txt` has the trimmed guest lines and the NSX container-clusters list (`nsx.example.com`).

When the series is finished, delete the Cluster and then the AddonConfig. The pre-created AddonConfig is expected to outlive `kubectl delete cluster`. The post has not timed that delete on an NSX-integrated cluster.

```bash
kubectl delete cluster vks-blog-01 -n vks-ns-01
kubectl delete addonconfig vks-blog-01-antrea -n vks-ns-01
```

## Run order (Terraform)

Use the same Supervisor login so the kubeconfig exists, then from `terraform/`:

```bash
terraform init
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
```

`depends_on` puts the AddonConfig ahead of the Cluster in `terraform graph`. In the published run the AddonConfig was created a few seconds earlier with `-target`, so the apply log only shows the Cluster. A single apply from an empty state, without `-target`, is still untested.

`wait_for` matches v1beta1 `Ready` (control plane initialized). v1beta2 `Available` is under `status.v1beta2`, and waiting on it ran out the 30 minute timeout on the first build (`output/terraform-wait-timeout.txt`). Follow apply with:

```bash
kubectl wait --for=condition=Available cluster/vks-blog-02 -n vks-ns-01 --timeout=30m
```

`variables.tf` defaults `cluster_name` to `vks-blog-02`. `k8s_version` defaults to `v1.35.2+vmware.1`, the normalized form the webhook stores. The YAML file keeps the `v1.35.2+vmware.1-vkr.3` string you can pass to `kubectl apply`.

`terraform destroy` sets `wait = true` on the Cluster. A destroy with that wait has not been timed.

`outputs.tf` prints the cluster name, namespace, UID, and the next `kubectl vsphere login` command.

## Files

| Path | What it is |
| --- | --- |
| `yaml/vks-blog-01-antrea.yaml` | AddonConfig adopted at create time |
| `yaml/vks-blog-01.yaml` | Cluster, 1 control plane, 2 workers |
| `terraform/versions.tf` | Terraform `>= 1.6.0` and `alekc/kubectl ~> 3.0` |
| `terraform/variables.tf` | Defaults taken from the YAML, plus `k8s_version` as pasted in the post |
| `terraform/antrea.tf` | Same AddonConfig, named `${cluster_name}-antrea` |
| `terraform/cluster.tf` | Cluster manifest, `depends_on`, wait for `Ready` |
| `terraform/outputs.tf` | Name, namespace, UID, login command |
| `terraform/.gitignore` | `.terraform/`, state, `crash.log`, `tfplan*` |
| `output/` | Sanitized excerpts from the post |

## TODO

The post pastes the `k8s_version` variable and says the rest of `variables.tf` mirrors the YAML. It describes `outputs.tf` (cluster name, namespace, UID, next login command) without pasting the file. The notes do not include either file. Both are filled in from the names `cluster.tf` and the provider block already use. Confirm them against the lab copies, including `kubeconfig_path` (`~/.kube/config`) and `supervisor_context` (`vks-ns-01`). The login output uses `supervisor.example.com` and `user@example.com`, which are not variables in the post.
