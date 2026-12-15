# Post 3: The Crash Loop That Wasn't Storage

Install and VIP test for [The Crash Loop That Wasn't Storage: Installing AKO and Testing the VIP](https://jonschulz.com/2026/12/15/the-crash-loop-that-wasnt-storage-installing-ako-and-testing-the-vip/).

Post 2 has already put Secret `vks-blog-01-avi-secret` in the Supervisor namespace. Commands below run from this folder unless a block says otherwise.

`defaultLBController` is left unset, so AKO keeps its default `"false"` and only claims Services that set `loadBalancerClass: ako.vmware.com/avi-lb`. The post did not test `"true"`.

## Run order

### 1. AddonConfig and AddonInstall

Supervisor context. This is a day-2 add: the cluster keeps running, and no nodes roll. AKO's pods come up in `avi-system` inside the guest.

```bash
kubectl config use-context vks-ns-01
kubectl apply -f yaml/vks-blog-01-ako.yaml
kubectl apply -f yaml/vks-blog-01-ako-installer.yaml
```

Watch the pods. PackageInstall `Reconcile succeeded` means the package was installed. Check `ako-0` before you trust that line. On the first lab run, `ako-0` was `CrashLoopBackOff` at about +60s and the PackageInstall still reported succeeded at +102s (`output/timings.txt`).

### 2. Read the log

`kubectl logs` on `ako-0` is empty. AKO writes to the `ako-log-storage` PVC at `/log`. The reader pod is `yaml/tmp-logreader.yaml`. The PVC is ReadWriteOnce, so the reader has to land on the same node as `ako-0`.

These are the post's commands, run from `yaml/` against context `vks-blog-01`. `sed -i` rewrites `nodeName` in `tmp-logreader.yaml`. Run them on a copy if you want the `<node running ako-0>` placeholder to stay as it is in git. The role fix below sits between the two `exec` lines: the first reads the crash-loop logs, the second reads the log after AKO is healthy.

```bash
kubectl config use-context vks-blog-01
cd yaml
K="kubectl -n avi-system"
N=$($K get pod ako-0 -o jsonpath='{.spec.nodeName}')     # PVC is RWO -> reader must run on the same node
sed -i "s/nodeName: .*/nodeName: $N/" tmp-logreader.yaml
$K apply -f tmp-logreader.yaml
$K wait --for=condition=Ready pod/tmp-ako-logreader --timeout=120s
$K exec tmp-ako-logreader -- sh -c 'ls -la /log; for f in /log/*; do echo "=== $f"; tail -40 $f; done'   # all rotated logs (crash-loop run)
$K exec tmp-ako-logreader -- sh -c 'f=$(ls -t /log/ako-0.avi.log* | head -1); echo "=== $f"; cat $f'    # newest log only (after fix)
$K delete pod tmp-ako-logreader --wait=false
```

The crash-loop log is a 403 on `/api/systemconfiguration` and on the admin tenant lookup, then AKO shuts down (`output/ako-crashloop.log`). Add Read on System Configuration and Tenant (post 2), then restart AKO before the second exec:

```bash
kubectl -n avi-system delete pod ako-0
```

In the lab, `ako-0` was 2/2 Running within 10 seconds. Add Read on Administration > Controller to clear the leftover `/api/cluster` 403, delete the pod once more, and check for 0 restarts at 60 seconds. The clean startup log is `output/ako-after-fix.log`.

### 3. Demo backend

nginx is the page behind the VIP. Avi is the load balancer. Run this from this folder, on guest context `vks-blog-01`. If the log-reader commands left the shell in `yaml/`, change back here first.

```bash
kubectl apply -f yaml/nginx-app.yaml
kubectl apply -f yaml/avi-lb.yaml
```

`nginx-app.yaml` creates namespace `blog-demo` (Pod Security `restricted`) and a two-replica Deployment of `nginxinc/nginx-unprivileged:1.27-alpine` on port 8080. `avi-lb.yaml` is the one Service, pinned with `loadBalancerClass: ako.vmware.com/avi-lb`, port 80 to target 8080.

## Test

From the guest context, the external IP showed up about a second after apply. At 8 seconds the post recorded:

```bash
kubectl get svc -n blog-demo avi-lb
```

`output/avi-lb-svc.txt` shows `EXTERNAL-IP` `10.0.20.13`. From the jump box, about 8 seconds after apply:

```bash
curl -sS -i http://10.0.20.13/
```

Expect `HTTP/1.1 200 OK` and the nginx title (`output/curl-avi-lb.txt`).

What the post found in Avi and NSX (`output/avi-nsx.txt`):

* Virtual service `vks-blog-01--<sha1>`, OPER_UP, VIP `10.0.20.13:80`, SE group `Default-Group`, cloud `Cloud-nsx-example`, tenant `admin`
* Pool `vks-blog-01--<sha1>` with members `172.16.0.35:61001` and `172.16.0.36:61001` (Antrea NodePortLocal)
* NSX `/32` static route `vcf-vks-blog-01--<sha1>-0-32` for `10.0.20.13`, next hop on the service-engine data interface, plus a `VpcIpAddressAllocation` from the VPC external block
* NSX inventory `ContainerApplication` `avi-lb`, status UP, origin LoadBalancer, project `blog-demo`, on the vks-blog-01 Antrea container cluster. Antrea-NSX reports that object, the same integration as post 1.

A plain `type: LoadBalancer` Service with no class still gets a VIP, through the Supervisor AKO. The post saw one case where an in-cluster AKO restart reset that Service to `EXTERNAL-IP` `<pending>` in the guest while the VIP still returned HTTP 200. `loadBalancerClass` is immutable, so an existing Service has to be deleted and recreated with the class. The post saw that once.

After the role fix, AKO can still log `ipamdnsproviderprofiledomainlist` / `Ipam Type invalid or configuration not found` when the Avi cloud has no DNS profile. The VIP still works.

## Files

| Path | What it is |
| --- | --- |
| `yaml/vks-blog-01-ako.yaml` | AKO AddonConfig, including `vpcMode: true` and the VPC path |
| `yaml/vks-blog-01-ako-installer.yaml` | AddonInstall that selects only `vks-blog-01` |
| `yaml/tmp-logreader.yaml` | Non-root reader for the AKO log PVC |
| `yaml/nginx-app.yaml` | `blog-demo` namespace and the nginx Deployment |
| `yaml/avi-lb.yaml` | LoadBalancer Service pinned to `ako.vmware.com/avi-lb` |
| `output/` | Sanitized timings, logs, curl, and Avi/NSX excerpts |
