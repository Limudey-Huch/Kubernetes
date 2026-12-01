# Exercises — 06 Pod Networking & Services

Short, in-class exercises: look at Pod networking from the inside and from the node, then put a Service in front of the Pods. Do them in order — start with exercise 000.

**Before you start:** a working cluster, and chapter [06-pod-networking-and-services](../06-pod-networking-and-services.md) read. Some tasks run on the VM itself (`ip`, `iptables`, `tcpdump`) — you need `sudo`.

| # | Exercise | Time |
|---|---|---|
| 000 | [Lab setup](000-lab-setup.md) | 5 min |
| 001 | [Inside a Pod](001-inside-a-pod.md) | 10 min |
| 002 | [veth and cni0](002-veth-and-cni0.md) | 15 min |
| 003 | [Create a Service](003-create-a-service.md) | 15 min |
| 004 | [Inside kube-proxy](004-inside-kube-proxy.md) | 15 min |
| 005 | [Service stability](005-service-stability.md) | 10 min |

All files go in `~/labs/06`. The lab stays up for chapter 07.

Each exercise has: a goal, tasks, questions to answer, a hidden solution, and a cleanup step.
Try to answer the questions **before** opening the solution.
