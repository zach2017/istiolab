# Istio routing and failover lab

## 1. Service, extension and project inventory

Think of the gateway as a school entrance. It reads the destination on a visitor's pass. The route tells the visitor which classroom to use. A Service keeps the room name stable even when the people working there change. EndpointSlices show which desks are currently staffed.

The tables cover the systems relevant to this lab and common alternatives. The ecosystem is open-ended. “Optional” means the package does not install it.

| Installed by start.sh | What to check during an incident |
|---|---|
| Istio base chart and custom resource definitions (CRDs) | Kubernetes must recognize Gateway, VirtualService and other Istio types before it can store rules. |
| istiod, injector, configuration validation and built-in certificate authority | The control plane gives proxies routes, endpoints and identity. Check rollout, admission errors and proxy sync when changes do not appear. |
| Envoy gateway and its Kubernetes Service | The Service accepts HTTP on port 80. Two gateway pods receive traffic. Compare the Service selector with ready pod labels. |
| Gateway and VirtualService | Gateway opens a listener. VirtualService selects a destination by hostname, path or header. Check the namespace, port, host and trailing slash. |
| Envoy sidecar and Istio agent | Each injected app has a proxy. The agent helps obtain configuration and certificates. Look for istio-proxy when a call bypasses the mesh. |
| DestinationRule and mesh VirtualService | Connection limits protect a busy API. Outlier detection temporarily avoids failing instances. A bounded retry can recover a failed internal GET. |
| Kubernetes CoreDNS, Services, EndpointSlices, kind networking and kube-proxy in the default kind setup | Check name resolution, Service ports, ready IPs and node connectivity in that order. |
| Deployments, readiness and liveness probes, topology spread, PodDisruptionBudgets | Replicas handle traffic. Readiness controls traffic eligibility. Liveness can trigger a restart. Budgets limit voluntary evictions. |
| Python client and Envoy access logs | Repeat identical calls inside the mesh. Read HTTP status, response flags, route and upstream IP. |

| Added by observe.sh | Question it answers |
|---|---|
| Prometheus | How many calls fail and which service receives them? |
| Grafana and Istio dashboards | When did traffic or response time change? |
| Kiali | Which services talk to each other? Which edge has errors? |
| Telemetry resource, Zipkin protocol provider and Jaeger | Where did a request spend time? Jaeger receives Zipkin spans. There is no separate Zipkin server. |

| Optional project or feature | When to consider it |
|---|---|
| istioctl, kubectl describe, kubectl debug, stern | Inspect live proxy configuration, events, temporary debug containers and logs across replicas. Scripts 29 and 30 require istioctl. |
| Istio CNI, ambient ztunnel and waypoint proxies | CNI can configure traffic capture. Ambient uses node proxies for transport and optional waypoints for HTTP processing. This lab uses sidecars. |
| Kubernetes Gateway API, HTTPRoute and ReferenceGrant | Another routing API for teams standardizing on Kubernetes resources. This project uses Istio networking APIs. |
| Egress gateway, ServiceEntry, Sidecar and WorkloadEntry | Control external routes, what proxies discover and how non-Kubernetes endpoints enter the registry. |
| PeerAuthentication, RequestAuthentication, AuthorizationPolicy, cert-manager, SPIRE | Diagnose TLS identity, token and policy errors. cert-manager can issue ingress certificates. SPIRE can supply workload identities. |
| WasmPlugin, EnvoyFilter, external authorization providers such as OPA | Extend proxy behavior or apply external decisions. Audit these first if unexpected headers or denials appear. Test low-level filters at every upgrade. |
| OpenTelemetry Collector, Tempo, Zipkin, Loki, Grafana Alloy, Fluent Bit | Forward or store traces and logs across nodes. Choose a pipeline for each signal to avoid duplicates. |
| Prometheus Operator, Alertmanager, kube-state-metrics, Blackbox Exporter | Manage scraping, page on sustained errors, measure replica availability and probe a real public URL. |
| Cilium and Hubble, Calico, CoreDNS metrics | Inspect packet drops, policy and DNS trouble below HTTP. Hubble requires Cilium. Do not layer competing primary network plugins on this lab. |
| Metrics Server, HPA, KEDA and Cluster Autoscaler | Add pods or nodes when demand rises. Scaling takes time. Keep spare capacity for failures. |
| MetalLB, cloud load balancers and external DNS health checks | Test public entry, node loss and multiple regions. A local port-forward cannot verify these. |
| Istio locality load balancing, multi-primary clusters and east-west gateways | Prefer nearby endpoints and design cross-zone or cross-cluster recovery. Requires topology labels, reachability, discovery and trust planning. |
| Argo Rollouts, Flagger, Chaos Mesh and LitmusChaos | Automate canaries or run scoped experiments in an isolated environment. |

## 2. Run on Docker Desktop or Linux

Use Bash on macOS, Linux or WSL2 with Docker running Linux containers. Install [kind](https://kind.sigs.k8s.io/docs/user/quick-start/), [kubectl](https://kubernetes.io/docs/tasks/tools/), [Helm 3](https://helm.sh/docs/intro/install/) and optionally [istioctl 1.32.2](https://istio.io/latest/docs/setup/getting-started/). Choose a kind release whose default node is Kubernetes 1.33 through 1.37 for Istio 1.32. Allow about 8 GB of Docker memory as a starting estimate and increase it if pods remain Pending. Image pulls require Internet access. No cloud account, public IP or registry push is required.

Use a fresh cluster name reservation. The scripts reuse a cluster named istio-lab if present. They explicitly target kind-istio-lab. Creating a kind cluster may change your current kubectl context. These sample add-ons have broad cluster access and some allow anonymous access. Keep this lab isolated and port-forwards on localhost.

After extracting the ZIP, run these commands in the first terminal.

```bash
cd istio-lab
chmod +x scripts/*.sh
./scripts/start.sh
./scripts/14-open.sh
```

Open [Market](http://localhost:8080/market/), [School](http://localhost:8080/school/), [Garden](http://localhost:8080/garden/) or [API](http://localhost:8080/api/items). Use the final slash on site URLs. Click **Request again** to see the two pods that answered. A single browser connection can use the same pod repeatedly.

Run the following in another terminal from the extracted istio-lab folder.

```bash
./scripts/observe.sh
./scripts/20-traffic.sh 240
```

Run each desired dashboard script in a separate terminal. Stop a forward with Ctrl+C. The websites continue running in Kubernetes.

| Script in scripts/ | Local URL | What to do |
|---|---|---|
| 21-open-prometheus.sh | http://localhost:9090 | Use the queries below. |
| 22-open-grafana.sh | http://localhost:3000 | Browse Istio service and workload dashboards. Select demo and the last 15 minutes. |
| 23-open-jaeger.sh | http://localhost:16686 | Search recent traces for market or api. Look for the HTTP call between them. |
| 24-open-kiali.sh | http://localhost:20001 | Select demo and istio-ingress. View the traffic graph over five minutes. |

## 3. How every action works

Run a single step with its full filename, for example ./scripts/10-routes.sh. The start wrapper runs 00 through 13. The observe wrapper runs 15 through 19. Each stops at the first failed step. After fixing the issue you can repeat the wrapper. common.sh sets the working folder and cluster context and defines shared command helpers.

| Script | Why it exists |
|---|---|
| 00-check | Check the command paths, Docker daemon and client versions. |
| 01-cluster | Create one control plane and two workers with manifests/kind.yaml. Confirm all nodes are Ready. |
| 02-build | Build app/Dockerfile, a single non-root Python image with no third-party Python packages. |
| 03-load | Copy the image into kind nodes so they can start pods without a private registry. |
| 04-base | Register Istio resource types using Helm and the default revision. |
| 05-istiod | Start two control plane replicas. values/istiod.yaml sets image version, stdout access logs and a trace destination. |
| 06-ingress | Deploy two Envoy gateway pods and a private ClusterIP Service with the label selected by the Gateway. |
| 07-namespace | Label demo before creating pods so the injector adds a proxy. Existing pods require a restart after changing injection labels. |
| 08-apps | Install one Helm release. chart/templates/apps.yaml loops over four roles and creates a Deployment, Service and disruption budget for each. |
| 09-gateway | Open HTTP port 80 for route definitions from demo. The demo/* value limits which namespace can attach routes. It does not authenticate callers. |
| 10-routes | Send / to /market/ and map four path prefixes to Services. The app receives the original path. |
| 11-resilience | Apply API connection limits, round robin selection, outlier detection and one internal GET retry. |
| 12-client | Run a sleeping Python container with its own proxy so tests start inside Kubernetes. |
| 13-smoke | Verify all site pages, data calls, direct gateway API and an expected 404 through the gateway Service. |
| 14-open | Forward local 8080 to a selected gateway pod through the Kubernetes API. Restart the forward if that pod exits. |
| 15-prometheus | Install metrics collection first and wait for rollout. |
| 16-grafana | Load dashboards and a Prometheus data source using server-side apply for large ConfigMaps. |
| 17-jaeger | Start trace storage and query UI plus a Zipkin receiver on 9411. |
| 18-kiali | Start the mesh graph UI using Prometheus. The bundled sample leaves embedded tracing disabled. Open Jaeger separately. |
| 19-tracing | Enable 100% sampling for this small lab. Reduce sampling before using at scale. |
| 20-traffic | Issue calls about twice per second from the client via the gateway to each site and the API. The argument controls request count. |
| 21–24 | Expose one diagnostic UI at a time through a localhost tunnel. |
| 25-status | List pods, nodes, budgets, routes, endpoints and recent events. Look for Pending, missing proxies and restarts. |
| 26-dns | Resolve short and fully qualified Service names from the client. |
| 27-paths | Compare direct API, website to API, gateway to API and gateway to website to API. The script stops at the first failure. |
| 28-logs | Collect recent gateway, sidecar and application output with pod prefixes. |
| 29-analyze | Check configuration warnings and whether proxies have synchronized with istiod. |
| 30-proxies | Inspect the first gateway and market proxy. Listeners accept traffic, routes choose a cluster, clusters describe destinations and endpoints supply actual IPs. |
| 31-failover | Mark one API pod unready, check the survivor ten times, then restore the pod on exit. |
| 32-restore | Clear readiness markers on both API pods after an interrupted drill. |
| 33-snapshot | Save a private local report directory. Inspect and redact logs, hostnames and IPs before sharing. |
| 34-endpoints | Watch API EndpointSlice readiness changes in a separate terminal. |
| 35-fault | Add a special host and header rule and verify its deliberate 503 response. |
| 36-clear-fault | Delete only the special fault route. |
| 99-delete | Erase the named local cluster and everything in it. Requires the name argument. |

## 4. Follow one request

The browser loads /school/ through Envoy. JavaScript then requests /school/data. The school server calls http://api:80/api/items through its own sidecar. The API replies with all inventories. School returns its own items plus sitePod and apiPod. The server forwards request ID, B3 and W3C tracing headers so the trace can connect the hops. A browser navigation and the later JavaScript request are separate HTTP requests.

Kubernetes maps each Service port 80 to the app's named http port 8080. A Service selects pods by app label. The app uses ROLE to choose the inventory. The writable /tmp volume holds the drill marker while the rest of the application filesystem stays read-only.

To change the page, edit app/index.html. To change inventory, edit app/server.py. After rebuilding the same image tag, replace running pods so they load the new image.

```bash
./scripts/02-build.sh
./scripts/03-load.sh
kubectl --context kind-istio-lab -n demo rollout restart deployment
./scripts/08-apps.sh
./scripts/13-smoke.sh
```

For a new site add its name to chart/values.yaml, inventory to server.py, a navigation link and a matching prefix in manifests/routes.yaml. Repeat the image and app steps and run 10-routes.sh. The shared gateway stays in place.

## 5. Test availability and diagnose failures

**Readiness drill.** Run 34-endpoints.sh in one window and 31-failover.sh in another. Observe the selected endpoint change to ready=false or leave the ready set. The pod stays running because /live still succeeds. The test waits for convergence, then requires the surviving pod on five direct gateway API calls and five nested market calls. After restoration run 25-status.sh and 13-smoke.sh. If interrupted, run 32-restore.sh. To measure transition errors separately, run 20-traffic.sh 180 throughout the drill.

**Controlled proxy fault.** Start 14-open.sh. Then run the following from a second terminal.

```bash
./scripts/35-fault.sh
curl -i -H 'Host: drill.test' http://localhost:8080/api/items
curl -i -H 'Host: drill.test' -H 'x-lab-fault: yes' http://localhost:8080/api/items
./scripts/28-logs.sh
./scripts/36-clear-fault.sh
```

Expect 200 followed by 503. Envoy generates the second response before sending it to the API. Check for FI in the gateway log and no matching API call. This exercise does not trigger backend outlier detection.

**Read the evidence in order.** Start at 25-status, then use the following shortcuts.

| Symptom | Next check |
|---|---|
| ImagePullBackOff | Check Docker network access and the pod events. For mesh-demo:1 repeat 03-load and check the image tag. |
| App has no proxy | Check namespace injection label and pod container names. Check admission webhook events and restart the demo Deployment. |
| Name fails to resolve | Run 26-dns. Check CoreDNS pods in kube-system and Service spelling. A successful DNS answer alone says nothing about pod health. |
| Direct API fails | Check api selector, targetPort, EndpointSlice ready conditions and API logs. |
| Direct API works but website data returns 502 | Check the website proxy and app logs, its upstream URL, TLS and authorization rules. |
| Direct calls work but gateway returns 404 NR | Look for a missing route, host mismatch, path case or missing slash. A JSON 404 with a pod name came from the app. |
| 503 UH | No healthy upstream. Compare Kubernetes ready addresses with Envoy endpoints and check ejections. |
| 503 UF or reset | Upstream connection failed. Inspect target ports, TLS mode, network policy and application listeners. |
| UO or UT | Check connection limits or an upstream timeout. Review latency and CPU before increasing limits. |
| 403 | Inspect AuthorizationPolicy and the identity of the caller. Distinguish proxy denials from app responses. |
| Rules look right but traffic is stale | Run 29-analyze and 30-proxies. Compare desired rules with the active proxy configuration. |
| Empty dashboard | Run traffic for two minutes. Check Prometheus targets, time range, namespace and the tracing provider. |

**Metrics.** In Prometheus, graph requests per second by destination and status. Use the source reporter to avoid counting both sides of each hop.

```promql
sum by (destination_service_name, response_code) (
  rate(istio_requests_total{reporter="source",destination_service_namespace="demo"}[2m])
)
```

Graph the 95th percentile request duration in milliseconds.

```promql
histogram_quantile(0.95, sum by (le, destination_service_name) (
  rate(istio_request_duration_milliseconds_bucket{reporter="source",destination_service_namespace="demo"}[5m])
))
```

**Limits.** Each proxy counts failures independently. After three consecutive upstream 5xx responses the rule allows temporary ejection for a base 20 seconds, capped at half the pool. A readiness failure is a separate Kubernetes mechanism. Internal GET calls have one retry with a one-second per-try limit and a 2.5-second total limit. The website waits three seconds and the gateway route allows five. Avoid blindly retrying writes.

All nodes share one Docker host. Placement preferences are soft. Two replicas and a minimum of one available during voluntary evictions do not guarantee availability during node loss or scaling. The single control-plane node, HTTP listener, sample telemetry storage and local tunnel are lab choices. Before production use separate zones, redundant control planes, tested external load balancing, TLS, reviewed access policies, durable authenticated monitoring, realistic load tests and alerts. Check pod placement with 25-status.sh. This lab does not demonstrate regional disaster recovery.

## 6. Verify and remove

The optional offline check needs Helm 3, Python 3, PyYAML and jsonschema. Run python3 tests/check.py from the lab root. It checks Bash syntax, Helm rendering, the six custom resources against Istio schemas, and actual local website-to-API HTTP calls. It does not run Kubernetes admission or Envoy. Use 13-smoke, 31-failover and 35-fault for those live checks.

Stop the forwards and run the following only when finished.

```bash
./scripts/99-delete.sh istio-lab
```

The local Docker image and any report directories remain on your workstation.

## 7. Sources and packaging

The vendor folder contains local Helm packages built from [Istio 1.32.2 source](https://github.com/istio/istio/tree/1.32.2/manifests/charts) with chart and app versions set to 1.32.2. The istiod values set the release image hub and tag. These packages were assembled from source and are not signed distribution archives. The four [sample add-ons](https://github.com/istio/istio/tree/1.32.2/samples/addons) and upstream license are included. Update the charts, image values, scripts, add-ons and CLI together when changing releases.

- [Supported versions](https://istio.io/latest/docs/releases/supported-releases/)
- [Helm installation](https://istio.io/latest/docs/setup/install/helm/)
- [Inspect Envoy and istiod](https://istio.io/latest/docs/ops/diagnostic-tools/proxy-cmd/)
- [DestinationRule reference](https://istio.io/latest/docs/reference/config/networking/destination-rule/)
- [Istio observability tasks](https://istio.io/latest/docs/tasks/observability/)
- [Envoy access log flags](https://www.envoyproxy.io/docs/envoy/latest/configuration/observability/access_log/usage)
- [Kubernetes disruptions](https://kubernetes.io/docs/concepts/workloads/pods/disruptions/)
# istiolab
