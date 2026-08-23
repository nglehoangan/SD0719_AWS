# M7 Screenshot Guide

This directory contains screenshots captured from the live EKS cluster on 2026-08-26. All ten files were visually reviewed for readable commands and outputs; no AWS credentials, tokens, or kubeconfig contents are shown.

| File | Requirement | Evidence to capture |
| --- | --- | --- |
| `01-get-nodes.png` | Cluster Nodes | Output of `kubectl get nodes -o wide` showing node readiness. |
| `02-get-pods.png` | Cluster Pods | Output of `kubectl get pods -A` showing cluster and application pod health. |
| `03-get-svc.png` | Application Service | Output of `kubectl get svc` showing the application Service and load balancer endpoint. |
| `04-browser.png` | Application Access | Successful application response in a browser or from `curl http://<LOAD_BALANCER>`. |
| `05-logs.png` | Application Logs | Output of `kubectl logs <application-pod>` from an application pod. |
| `06-top-nodes.png` | Node Metrics | Successful output of `kubectl top nodes`. |
| `07-top-pods.png` | Pod Metrics | Successful output of `kubectl top pods`. |
| `08-hpa.png` | Horizontal Pod Autoscaler | Output of `kubectl get hpa` showing the HPA target and replica state. |
| `09-hpa-scaling.png` | HPA Scaling Test | HPA `SuccessfulRescale` event, post-load pod metrics, and the healthy three-replica Deployment. |
| `10-access-and-hpa-final.png` | Final Access and Scale-down | Actual LoadBalancer endpoint returning Nginx with HTTP 200, plus HPA and Deployment returned to two replicas. |

The evidence documents a bounded, disposable traffic generator. It was deleted after testing and is not part of the steady-state workload.
