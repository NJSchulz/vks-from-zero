# Post 2: Pin It to Win It

Avi account prep for [Pin It to Win It: Load Balancer Classes and Avi Prep for VKS](https://jonschulz.com/2026/12/08/pin-it-to-win-it-load-balancer-classes-and-avi-prep-for-vks/).

This folder is the Supervisor Secret for the in-cluster AKO. The AddonConfig, the install, and the VIP test are in [`post-03-avi-ako-install`](../post-03-avi-ako-install/).

## Two AKOs

Both talk to the same Avi controller (`avi.example.com`, `10.0.0.50`, cloud `Cloud-nsx-example`, API 32.1.1).

* The Supervisor AKO already owns the cluster's control-plane VIP. On these placeholders that is `10.0.20.11:6443`, Supervisor Service `vks-blog-01`, virtual service `ako-gw-<id>--<namespace>-vks-blog-01…` on port 6443. A plain guest Service with no class lands beside it as `<sup-prefix>--vks-ns-01-vks-blog-01-<sha1>`. Leave those objects alone from the guest.
* The in-cluster AKO (next post) handles Services with `loadBalancerClass: ako.vmware.com/avi-lb`. Its virtual services are named `<cluster>--<sha1>`, and pool members are node IPs on Antrea NodePortLocal ports. `defaultLBController` stays at its default `"false"`. The post did not test `"true"`.

## Avi account

Create a local user `svc-ako-example` and give it the built-in Application-Admin role, plus Read on:

* System Configuration, or AKO's `/api/systemconfiguration` check returns 403
* Tenant, or the admin tenant lookup fails and AKO shuts down
* Administration > Controller, which clears a `/api/cluster` 403 warning

Logged in as that user, `/api/user` and `/api/role` return 403, so check the role in the Avi console. The lab edited the built-in Application-Admin role. Outside a lab, clone it (the post suggests `ako-role`) and add the three reads on the copy.

Beyond those three reads, the post groups the Application-Admin privileges that matter for L4 Services:

* Read: Cloud, Service Engine, Service Engine Group, Network, Tenant System Configuration, SSL Profile, SSL Key and Certificate, PKI Profile
* Write: Virtual Service, Pool, Pool Group, Health Monitor, Network Profile, Application Profile, HTTP Policy Set, L4 Policy Set, VRF Context, IPAM/DNS Provider Profile, VS DataScript Set, String Group, IP Address Group
* Closed: User, Role, Reboot, Image, Upgrade Ops, SE Token, Internal, Tenant Binding

The rest of Application-Admin (WAF, GSLB, alerts, and the rest) was unused in the lab. The post does not include the full privilege export.

## Run order

`yaml/avi-secret.yaml` is the Supervisor Secret for AKO. The fields under `stringData` are plain text. Kubernetes base64-encodes them when it stores the Secret, so you leave the username, password, and CA as you typed them.

Copy the file, fill in `<avi-username>` and `<avi-password>`, and apply that copy on the Supervisor context. Save the filled-in copy as `avi-secret.local.yaml` (any name matching `*-secret.local.yaml`). That pattern is in the repo `.gitignore`. Delete the filled-in copy when you are done, or leave it only under that name.

```bash
cp yaml/avi-secret.yaml avi-secret.local.yaml
# Edit avi-secret.local.yaml: username, password, and optionally the CA.

kubectl config use-context vks-ns-01
kubectl apply -f avi-secret.local.yaml
```

`certificateAuthorityData: ""` skips CA verification of the Avi controller. Paste the controller CA PEM into that field when you want AKO to verify the controller certificate. A multi-line PEM belongs in a literal block (`|`) under `certificateAuthorityData`.

That creates Secret `vks-blog-01-avi-secret` in namespace `vks-ns-01`. Run the commands from `post-02-avi-ako/`.
