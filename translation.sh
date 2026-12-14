#!/bin/bash
set -eo pipefail

NS=$(oc get namespace -o custom-columns=":metadata.name" | grep "showroom")

echo "$NS"

oc scale -n "$NS" deploy/showroom --replicas=0

if ! oc wait -n "$NS" --for=delete pod -l app.kubernetes.io/name=showroom --timeout=120s; then
    echo "ERROR: Failed to confirm Showroom pod termination."
    exit 1
fi

if ! oc patch -n "$NS" deploy/showroom --patch='{"spec":{"template":{"spec":{"initContainers": [{"name": "git-cloner","env": [{"name": "GIT_REPO_URL", "value": "https://github.com/loungeplus/openshift-ops"}, {"name": "GIT_REPO_REF", "value": "261217"}]}]}}}}'; then
    echo "ERROR: Failed to patch the Showroom deployment. Replicas remain at 0."
    exit 1
fi

oc scale -n "$NS" deploy/showroom --replicas=1

if ! oc rollout status -n "$NS" deploy/showroom --timeout=120s; then
    echo "ERROR: Failed to confirm Showroom rollout completion."
    exit 1
fi

echo "SUCCESS: Showroom configuration updated and rollout completed."
