# Post 2: Who Owns This VIP?

Avi account prep for **Who Owns This VIP? Two AKOs and a Class Pin for VKS Services**. The post is still a draft. URL: TODO.

This folder is the Supervisor Secret for the in-cluster AKO. The AddonConfig, the install, and the VIP test are in [`post-03-avi-ako-install`](../post-03-avi-ako-install/).

## Two AKOs

Both talk to the same Avi controller (`avi.example.com`, `10.0.0.50`, cloud `Cloud-nsx-example`, API 32.1.1).

* The Supervisor AKO already owns the cluster's control-plane VIP. On these placeholders that is `10.0.20.11:6443`, Supervisor Service `vks-blog-01`, virtual service `<sup-prefix>--vks-ns-01-vks-blog-01`. A plain guest Service with no class lands beside it as `<sup-prefix>--vks-ns-01-vks-blog-01-<sha1>`. Leave those objects alone from the guest.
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

`scripts/make-avi-secret.sh` reads `AVI_USER` and `AVI_PASS` from the environment, reads the controller CA from the path you pass, and prints a Secret manifest on stdout. Pipe that stdout into `kubectl create -f -` on the Supervisor context. Keep the manifest off disk.

Set `AVI_USER` and `AVI_PASS` first, from a local env file that stays off git. `jq` has to be on the path. The CA file stays on the jump box.

```bash
export AVI_USER=svc-ako-example
: "${AVI_PASS:?set AVI_PASS in the environment}"

kubectl config use-context vks-ns-01
./scripts/make-avi-secret.sh vks-blog-01 vks-ns-01 /path/to/avi-ca.pem \
  | kubectl create -f -
```

That creates Secret `vks-blog-01-avi-secret` in namespace `vks-ns-01`. Run this from `post-02-avi-ako/`, or pass the path to the script.
