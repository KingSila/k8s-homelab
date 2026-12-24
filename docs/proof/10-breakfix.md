# 10 - Readiness probe break/fix
# Date: 2026-12-24
# Cluster: silas-k8s-fxv7 (3-node kubeadm on Azure, v1.37.4, Flannel)
# Operator: Silas (commands run manually; proof captured after the session)

## Objective

Diagnose and repair a live Kubernetes workload that is running but unavailable through its Service, without deleting the namespace or abandoning the workload.

## Fault and initial symptom

The `drill10` namespace contained a `checkout` Deployment with two nginx replicas and a ClusterIP Service. The Deployment used this readiness probe:

```yaml
readinessProbe:
  httpGet:
    path: /healthz
    port: 80
```

Initial state:

```text
$ kubectl get pods,svc,deployments -n drill10
NAME                          READY   STATUS    RESTARTS   AGE
pod/checkout-bcb98944-5sthq   0/1     Running   0          54s
pod/checkout-bcb98944-sbtnd   0/1     Running   0          54s

NAME                   TYPE        CLUSTER-IP       EXTERNAL-IP   PORT(S)   AGE
service/checkout-svc   ClusterIP   10.111.132.108   <none>        80/TCP    54s

NAME                       READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/checkout   0/2     2            0           54s
```

## Diagnosis

`kubectl describe pod` showed the decisive event:

```text
Warning  Unhealthy  ...  kubelet  spec.containers{web}: Readiness probe failed: HTTP probe failed with statuscode: 404
```

The probe was reaching nginx on port 80, but nginx did not serve `/healthz`. An in-container request confirmed this:

```text
$ kubectl exec -n drill10 checkout-bcb98944-5sthq -- curl -i http://127.0.0.1:80/healthz
HTTP/1.1 404 Not Found
Server: nginx/1.27.5
...
```

The initial hypothesis that the host had no listener on port 80 was corrected. `Host Port: 0` means that no host-port mapping was configured. The probe used the pod/container network and successfully reached nginx; the HTTP 404, not a connection failure, proved that port 80 was listening.

### Root cause

The default nginx image was alive and listening on container port 80, but its default content did not include `/healthz`. The readiness probe therefore failed, leaving both pods `Running` but `NotReady`. Kubernetes did not publish them as ready Service backends.

## Fix

The existing Deployment was edited in place with:

```text
$ kubectl edit deployment checkout -n drill10
```

The readiness probe path was changed from `/healthz` to `/`, an endpoint served successfully by the default nginx image. The namespace and workload were not deleted or recreated.

## Verification

```text
$ kubectl rollout status deployment/checkout -n drill10
deployment "checkout" successfully rolled out

$ kubectl get pods,deployments,endpoints,endpointslice -n drill10
Warning: v1 Endpoints is deprecated in v1.33+; use discovery.k8s.io/v1 EndpointSlice
NAME                            READY   STATUS    RESTARTS   AGE
pod/checkout-68d6b85556-4q7gs   1/1     Running   0          78s
pod/checkout-68d6b85556-c5pc2   1/1     Running   0          82s

NAME                       READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/checkout   2/2     2            2           33m

NAME                     ENDPOINTS                     AGE
endpoints/checkout-svc   10.244.1.3:80,10.244.2.3:80   33m

NAME                                                ADDRESSTYPE   PORTS   ENDPOINTS               AGE
endpointslice.discovery.k8s.io/checkout-svc-w95cl   IPv4          80      10.244.2.3,10.244.1.3   33m
```

The original symptom was resolved: both replicas were Ready and the Service had two ready endpoints.

## What this demonstrated

- `Running` means the container process is running; `Ready` means the readiness probe succeeds and the pod is eligible for Service traffic.
- A Service selector can match pods while the Service still has no ready endpoints if those pods fail readiness checks.
- `containerPort: 80` is pod metadata and `Host Port: 0` means no VM host-port mapping. Neither requires port 80 to be opened on the Azure VM host for this ClusterIP Service.
- Readiness probes must be tested against an endpoint actually served by the image/application. A prevention step is to test the probe endpoint from inside the pod and include probe validation in deployment review or CI/CD.

## Quiz

Quiz passed after correcting the initial misunderstanding about host ports and readiness:

1. `Running` means the process is alive; `Ready` means the readiness probe succeeds and the pod can receive Service traffic.
2. `Host Port: 0` means no host-port mapping is configured; nginx listens on port 80 inside the pod/container network, not on port 80 of the VM host through this Deployment.
3. The Service selector matched the pods, but the HTTP 404 made them NotReady, so Kubernetes did not publish them as ready Service endpoints.
4. Validate that the health endpoint exists and returns success, test it from inside the pod, and include readiness-probe checks in CI/CD or deployment review.

## Cost cleanup

The lab was destroyed the same day:

```text
Destroy complete! Resources: 17 destroyed.

$ az group exists --name silas-k8s-fxv7-rg
false

$ terraform -chdir=terraform state list
# no resources listed
```

Result: **PASS**. The break/fix was diagnosed from evidence, repaired in place, verified through the Service endpoints, explained in the quiz, and the Azure resource group was removed.
