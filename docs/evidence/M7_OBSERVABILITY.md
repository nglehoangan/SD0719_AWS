# M7 Observability Evidence

Evidence was captured from the live EKS cluster in the project's selected `ap-southeast-2` Region on 2026-08-26. The screenshots show fresh command output and contain no fabricated cluster results.

## Cluster Nodes

Command:

```shell
kubectl get nodes -o wide
```

![Two Ready EKS nodes](../../screenshots/m7/01-get-nodes.png)

---

## Cluster Pods

Command:

```shell
kubectl get pods -A
```

![Healthy cluster and application pods](../../screenshots/m7/02-get-pods.png)

---

## Application Service

Command:

```shell
kubectl get svc
```

![Nginx LoadBalancer Service](../../screenshots/m7/03-get-svc.png)

---

## Application Access

Open the application load balancer address in a browser or run:

```shell
curl http://<LOAD_BALANCER>
```

![Successful Nginx response through the load balancer](../../screenshots/m7/04-browser.png)

Final submission verification was recaptured with the actual LoadBalancer endpoint, the Nginx page title and heading, and an explicit HTTP 200 response. The same capture also proves that the HPA and Deployment returned to their required two-replica baseline after load:

![Final LoadBalancer access and HPA scale-down verification](../../screenshots/m7/10-access-and-hpa-final.png)

---

## Application Logs

Command:

```shell
kubectl logs <application-pod>
```

![Nginx application logs with successful HTTP responses](../../screenshots/m7/05-logs.png)

---

## Node Metrics

Command:

```shell
kubectl top nodes
```

![Node CPU and memory metrics](../../screenshots/m7/06-top-nodes.png)

---

## Pod Metrics

Command:

```shell
kubectl top pods
```

![Application pod CPU and memory metrics](../../screenshots/m7/07-top-pods.png)

---

## Horizontal Pod Autoscaler

Command:

```shell
kubectl get hpa
```

![Horizontal Pod Autoscaler status](../../screenshots/m7/08-hpa.png)

---

## HPA Scaling Test

Live test result:

- Traffic generation: A disposable BusyBox `1.36.1` pod ran 25 concurrent request loops against `http://nginx.default.svc.cluster.local.`. Each request had a two-second timeout, the pod had a 180-second active deadline, and the pod was deleted immediately after the successful scaling observation.
- Expected scaling behavior: CPU utilization above the configured 50% target should cause the `nginx` Deployment to scale from its minimum of 2 replicas, up to its maximum of 5; after traffic stops, it should eventually return to 2 replicas.
- Result: HPA CPU reached 75% against the 50% target, the Deployment scaled from 2 to 3 replicas, and all 3 replicas became Ready. After traffic stopped, CPU returned to 1% and the Deployment scaled back to its minimum of 2 Ready replicas following the stabilization window. The HPA event retained in the screenshot records `SuccessfulRescale`, a new size of 3, and CPU utilization above target. The temporary load-generator pod was deleted.
- Final scale-down evidence: `screenshots/m7/10-access-and-hpa-final.png` shows `cpu: 1%/50%`, HPA `REPLICAS=2`, and Deployment `READY=2/2`, `AVAILABLE=2`.

Observation commands:

```shell
kubectl get hpa -w
kubectl top pods
```

![HPA successful scaling event and three Ready replicas](../../screenshots/m7/09-hpa-scaling.png)
