# Post 4: One Hop, No Drop

Upgrade files and sample output for One Hop, No Drop: Upgrading VKS from v1.35.2 to v1.35.8 While the VIPs Stay Up.

`vks-blog-01` is upgraded with YAML and `vks-blog-02` with Terraform. Both move from `v1.35.2` to `v1.35.8`, the newest patch in their UpdatesAvailable lists. Since that stays within 1.35, it's a single patch hop. The demo from post 3, `blog-demo/nginx` behind the `avi-lb` Service on VIP `10.0.20.13`, stays up for the whole upgrade.

Commands below run from this folder unless a block says otherwise. Both upgrades run from the Supervisor context.

## Run order

### 1. Check what's on offer

Supervisor context. Confirm the versions the cluster can move to and that the target KR is ready:

```bash
kubectl config use-context vks-ns-01
kubectl -n vks-ns-01 get cluster vks-blog-01 -o jsonpath='{.status.conditions[?(@.type=="UpdatesAvailable")].message}'
# [v1.35.5+vmware.1-vkr.1 v1.35.6+vmware.2-vkr.3 v1.35.8+vmware.2-vkr.3]
kubectl get kr | grep 1.35      # v1.35.8+vmware.2-vkr.3 READY=True COMPATIBLE=True
```

Start from a clean baseline: the Cluster `Available=True` and `RollingOut=False`, the control plane and the MachineDeployment up to date, and every PackageInstall at `Reconcile succeeded`.

### 2. Point a probe at every VIP

During each upgrade, a probe ran `curl --max-time 2` against three targets every 2 seconds:

```text
http://10.0.20.13/                   # avi-lb VIP (in-cluster AKO)
https://10.0.20.11:6443/healthz      # vks-blog-01 control-plane VIP (Supervisor AKO)
https://10.0.20.12:6443/healthz      # vks-blog-02 control-plane VIP (Supervisor AKO)
```

Each upgrade probes its own cluster's control-plane VIP and treats the other cluster's as a control. `output/probe-summary.txt` has the results.

### 3. Bump the version in YAML (vks-blog-01)

`yaml/vks-blog-01.yaml` is the post 1 manifest with one line changed:

```yaml
spec:
  topology:
    version: v1.35.8+vmware.2-vkr.3   # was v1.35.2+vmware.1-vkr.3
```

Use the full KR string from UpdatesAvailable. The Cluster then shows `v1.35.8+vmware.2`. Diff before applying an old manifest, so you don't quietly revert something that drifted since post 1:

```bash
kubectl diff -f yaml/vks-blog-01.yaml
kubectl apply -f yaml/vks-blog-01.yaml
```

In the lab, the diff showed only the version and the `run.tanzu.vmware.com/tkr` label derived from it.

Cluster API replaces nodes rather than upgrading them in place: a new control-plane node first, then the old one is removed, then the workers one at a time (surge 1). The vks-blog-01 run took about 17 minutes (`output/timings.txt`). The new control-plane VM waited 4m33s for `ImageCacheReady`, because this was the first cluster to use the v1.35.8 image.

### 4. Bump the version in Terraform (vks-blog-02)

This folder has only `terraform/variables.tf`. Use it with the rest of post 1's `terraform/` folder, applied in place against the existing state. Back up the state first.

`terraform/variables.tf` changes `k8s_version` to the normalized form:

```hcl
default     = "v1.35.8+vmware.2" # was "v1.35.2+vmware.1"; KR is v1.35.8+vmware.2-vkr.3
```

The KR is named `v1.35.8+vmware.2-vkr.3`, but the admission webhook stores `v1.35.8+vmware.2`. The `-vkr.3` form in Terraform shows up as permanent drift on `spec.topology.version` in every plan.

From `terraform/`:

```bash
terraform plan
terraform apply
```

The plan should change exactly one resource, with one line of diff:

```text
# kubectl_manifest.vks_cluster will be updated in-place
-     version: v1.35.2+vmware.1
+     version: v1.35.8+vmware.2

Plan: 0 to add, 1 to change, 0 to destroy.
```

### 5. Watch the cluster, not Terraform

In the lab, `terraform apply` finished in 3 seconds. The apply only patches `spec.topology.version` on the Cluster object and doesn't wait for anything to roll. The rollout finished at about 12 minutes, and `AddonsReconciled=True` came at T+19:50 (`output/timings.txt`).

From about T+4 to T+19 on vks-blog-02, four PackageInstalls (`antrea`, `secretgen-controller`, `vsphere-pv-csi` and `guest-cluster-auth-service`) showed `Reconcile failed`. New pods on nodes still running the old image set could not pull from the node-local registry at `localhost:5000`. The old pods kept running, and the packages went green on their own after the rollout. Watch `RollingOut` and `AddonsReconciled` yourself; this folder does not add a Terraform wait.

## Results

What the post recorded (`output/`):

* **avi-lb VIP** `10.0.20.13:80`: 0 failures on both upgrades, 670 requests during vks-blog-01 and 630 during vks-blog-02, worst-case response 1.07 s
* **vks-blog-01 control-plane VIP** `10.0.20.11:6443`: 2 misses out of 658. One was an `HTTP 500` at the control-plane swap, with a 200 two seconds later. The other was a 2 s timeout that also hit vks-blog-02's control-plane VIP at the same second, while that cluster was not being upgraded
* **vks-blog-02 control-plane VIP** `10.0.20.12:6443`: 0 failures out of 620
* **Avi and NSX**: virtual services, VIPs, NSX `/32` routes and the `avi-lb` container application were the same before and after. Only the pool members moved to the new nodes, and the NodePortLocal port changed from `61001` to `61000` (`output/avi-nsx-before-after.txt`)
* **Packages**: both clusters landed on the same PackageInstall versions, for example Antrea 2.5.1+vmware.2 to 2.5.3+vmware.1. AKO stayed on `2.1.4+vmware.1-vks.1` (`output/packages-diff.txt`)
* **Afterwards**: all three nodes on each cluster were on `v1.35.8+vmware.2`, `UpdatesAvailable` was False (`AlreadyUpToDate`), and a fresh `terraform plan` on vks-blog-02 reported `No changes`

## Files

| Path | What it is |
| --- | --- |
| `yaml/vks-blog-01.yaml` | Post 1 Cluster manifest with `spec.topology.version` bumped to `v1.35.8+vmware.2-vkr.3` |
| `terraform/variables.tf` | Post 1 `variables.tf` with `k8s_version` bumped to `v1.35.8+vmware.2`. Use it with the other files in [`post-01-first-vks/terraform`](../post-01-first-vks/terraform/) |
| `output/probe-summary.txt` | Probe results for the avi-lb VIP and both control-plane VIPs |
| `output/timings.txt` | Rolling replacement timelines for vks-blog-01 (YAML) and vks-blog-02 (Terraform) |
| `output/avi-nsx-before-after.txt` | Avi and NSX snapshot of vks-blog-01 before and after the upgrade |
| `output/packages-diff.txt` | PackageInstall versions before and after the upgrade |
