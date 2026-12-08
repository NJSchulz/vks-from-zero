#!/usr/bin/env bash
# Prints a Secret manifest on stdout built from env (AVI_USER/AVI_PASS) + the controller CA file.
# Pipe straight into `kubectl create -f -`. Never redirect it into a file.
set -euo pipefail
CLUSTER=${1:?cluster}; NS=${2:?namespace}; CA=${3:?ca-pem-file}
jq -n --arg name "$CLUSTER-avi-secret" --arg ns "$NS" --rawfile ca "$CA" '{
  apiVersion: "v1", kind: "Secret", type: "Opaque",
  metadata: {name: $name, namespace: $ns},
  stringData: {username: env.AVI_USER, password: env.AVI_PASS, certificateAuthorityData: $ca}}'
