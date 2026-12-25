# Prometheus field guide for the Istio lab

**Start with Q01, Q08 and Q10.** They answer three questions. Can Prometheus collect data? Are orders reaching the stores? Are any orders failing?

Think of Prometheus as a school store's record book. It samples the counters every 15 seconds in this lab. A cashier can answer the attendance call while the register is broken. Check both the collector and the actual orders.

## Open the lab

Use the extracted istio-lab directory. If the lab is already running, skip start.sh. It puts Market back on blue and resets default Helm placement settings. Run observe.sh once if the monitoring tools are missing.

```bash
cd istio-lab
./scripts/start.sh
./scripts/observe.sh
./scripts/21-open-prometheus.sh
```

Leave the tunnel open. In a second terminal in the same project folder, run the following to send orders for several minutes.

```bash
./scripts/20-traffic.sh 600
```

1. Open [Prometheus](http://localhost:9090/query). Paste one PromQL block into the expression field. Run shell commands in a terminal.
2. Choose **Table** for the latest values. Choose **Graph** and the last 15 minutes to see a change. Start traffic at least a minute before a drill and keep it running afterward.
3. Record the time you start and restore the test. A two-minute graph can still show the old version for two minutes after the switch. The five-minute checks remember errors longer.
4. For a quick error that happened only once, use counters or logs. Prometheus can miss the first event before a new counter gets its first sample. A stopped pod can also disappear between samples.

## Choose your scenario

| Situation | Queries | Lab actions |
|---|---|---|
| First setup, blank dashboard, missing data | Q01–Q07 | 00–19, 21–24, 25 |
| Normal traffic, slow pages, API errors | Q08–Q16 | 13, 14, 20, 27, 28 |
| DNS, 404, 403, gateway 503, timeouts | Q17–Q22 | 26–30, 35–36 |
| One API pod goes unready | Q23–Q26, Q39 | 31–34 |
| East worker stops, west takes over | Q23–Q30, Q38–Q40 | 37–44 |
| Green preview, switch, failure and rollback | Q31–Q37, Q41–Q43 | 45–57 |
| Kubernetes readiness, restarts, images, budgets | Q38–Q44 | Optional kube-state-metrics |
| Control plane, retries, limits, ejections and traces | Q45 onward | 05, 11, 17, 19, 23, 29–30 |

## How to read a result

- **1 or 0.** For `up`, 1 means a scrape succeeded and 0 means the attempt failed. If the target left discovery, its row can vanish.
- **Empty result.** Check the target, traffic, time range and spelling. A failure-only query can be empty when no failures occurred. A missing row alone never proves everything worked.
- **rate over two minutes** gives an average per second. **increase over five minutes** estimates a count. Fractions are normal because Prometheus estimates values at the edges of the time window.
- **Source** means the caller recorded the request. **Destination** means the receiving pod recorded it. Counting both can count one trip twice. An order can also make several trips, from client to gateway, gateway to site and site to API.
- **pod and node** identify the reporter. To see which API pod served an order, use the destination reporter on the API itself. To check public routing, use the gateway as the source.
- **Optional** means check for the metric before using it. The default lab does not install kube-state-metrics, a tracing metrics pipeline or every Envoy counter.

## 1. Check the collector and discover the labels

### Q01 · Can Prometheus reach its targets?

```promql
count by (job, up) (up)
```

Read the up label first. A row with up=0 and value 2 means two failed targets in that job. Look for prometheus, kubernetes-pods, kubernetes-nodes and kubernetes-nodes-cadvisor.

### Q02 · Which targets failed?

```promql
up == 0
```

Open [Targets](http://localhost:9090/targets) and read Last Error. A timeout, access denial and missing endpoint need different fixes. If an entire job is missing, compare with Q01.

### Q03 · Which lab pods are being scraped?

```promql
max by (namespace, node, pod) (up{job="kubernetes-pods",namespace=~"demo|istio-ingress|istio-system"})
```

Look for Market, School, Garden, API, client, gateway and istiod. Only discovered metrics endpoints appear. Use script 25 to see every pod, including the dashboards.

### Q04 · Has the collector lost contact recently?

```promql
min_over_time(up{job="kubernetes-pods",namespace=~"demo|istio-ingress"}[5m]) == 0
```

A returned row had at least one failed scrape. A target removed from discovery may never report a zero.

### Q05 · Are Istio request samples missing?

```promql
absent_over_time(istio_requests_total{job="kubernetes-pods"}[5m])
```

A value of 1 means no matching sample in five minutes. Run 20 and check proxy injection, target annotations and Q06. Existing idle counters can still be scraped.

### Q06 · Which jobs and reporters supply requests?

```promql
count by (job, reporter, namespace) (istio_requests_total)
```

These values count series, not orders. The examples use the bundled kubernetes-pods job to avoid counting duplicate scrapes. If your installation differs, match the job you find.

### Q07 · What names does this cluster use?

```promql
group by (namespace, pod, source_workload, destination_service_name, destination_workload) (istio_requests_total{job="kubernetes-pods",namespace=~"demo|istio-ingress"})
```

Read the names before filtering. The main Services are market, school, garden and api. Preview adds market-green. Gateway pods run in istio-ingress.


## 2. Check orders, error rates and waiting time

Run 20 while watching. It rotates through the three sites. Each website asks the API for inventory. A healthy site should return Mango, Rice and Beans for Market. Script 13 also deliberately asks for one missing page.

### Q08 · Which Services receive requests each second?

```promql
sum by (destination_service_name, response_code) (
  rate(istio_requests_total{job="kubernetes-pods",reporter="source",destination_service_namespace="demo"}[2m])
)
```

During steady test orders, look for 200 responses from the websites and API. The API handles trips from all three websites. For gateway traffic alone, use Q09.

### Q09 · Which gateway pod sends traffic to each store?

```promql
sum by (pod, destination_service_name) (
  rate(istio_requests_total{job="kubernetes-pods",namespace="istio-ingress",reporter="source"}[2m])
)
```

A busy gateway shows a positive rate. Short tests and connection reuse can favor one pod. Use Q03 to check whether both proxies are reachable.

### Q10 · Which callers see server errors?

```promql
sum by (source_workload, destination_service_name, response_code) (
  increase(istio_requests_total{job="kubernetes-pods",reporter="source",destination_service_namespace="demo",response_code=~"5.."}[5m])
)
```

Look for a rising count. A website can return 502 when its API call fails. A 503 can come from the website or its proxy. Compare Q18 and Q35.

### Q11 · What percentage of calls return 5xx?

```promql
100 * (
  sum by (destination_service_name) (
    rate(istio_requests_total{job="kubernetes-pods",reporter="source",destination_service_namespace="demo",response_code=~"5.."}[2m])
  )
  or
  0 * sum by (destination_service_name) (
    rate(istio_requests_total{job="kubernetes-pods",reporter="source",destination_service_namespace="demo"}[2m])
  )
)
/
(sum by (destination_service_name) (
  rate(istio_requests_total{job="kubernetes-pods",reporter="source",destination_service_namespace="demo"}[2m])
) > 0)
```

Healthy traffic should be close to 0%. This formula fills in zero only for Services with traffic. It leaves idle Services out. If two of ten orders fail, that is 20%.

### Q12 · Which website calls which backend?

```promql
sum by (source_workload, destination_service_name) (
  rate(istio_requests_total{job="kubernetes-pods",reporter="source",destination_service_namespace="demo"}[2m])
)
```

Look for market, school and garden calling api. When green is live, market-green should also call api. A missing link may mean no traffic. Try script 27.

### Q13 · How many HTTP calls reached each app?

```promql
sum by (app, response_code) (
  increase(istio_requests_total{job="kubernetes-pods",namespace="demo",reporter="destination"}[5m])
)
```

This is the receiving side. If the gateway reports failures while the app sees no requests, check the route, proxy and ready endpoints. Counts are estimates.

### Q14 · How slow are the slowest common orders?

```promql
histogram_quantile(0.95,
  sum by (le, destination_service_name) (
    rate(istio_request_duration_milliseconds_bucket{job="kubernetes-pods",reporter="source",destination_service_namespace="demo"}[5m])
  )
)
```

The result is p95 in milliseconds. A value of 400 means about 95 out of 100 requests took 400 ms or less. Compare with a busy but healthy period. Sparse orders can produce unstable values or NaN.

### Q15 · What is the average response time?

```promql
sum by (destination_service_name) (rate(istio_request_duration_milliseconds_sum{job="kubernetes-pods",reporter="source",destination_service_namespace="demo"}[5m]))
/
(sum by (destination_service_name) (rate(istio_request_duration_milliseconds_count{job="kubernetes-pods",reporter="source",destination_service_namespace="demo"}[5m])) > 0)
```

Compare milliseconds with Q14. A low average and high p95 can mean a few shoppers waited a long time.

### Q16 · Are incoming calls using mutual TLS?

```promql
sum by (app, connection_security_policy) (
  rate(istio_requests_total{job="kubernetes-pods",namespace="demo",reporter="destination"}[2m])
)
```

Look for mutual_tls between injected workloads. Investigate unexpected unknown or none values with script 30. This query cannot tell you whether the browser used HTTPS. The local lab entrance uses HTTP.


## 3. Find the broken doorway

Start with scripts 26 and 27. They check name lookup, the API, blue Market and the gateway. Use 28 for access logs, 29 for configuration warnings and 30 for one gateway and blue Market proxy. These are the best checks when no request metric appears.

### Q17 · Which gateway replies show an error?

```promql
sum by (reporter, response_code, response_flags, destination_service_name) (
  increase(istio_requests_total{job="kubernetes-pods",namespace="istio-ingress",response_code=~"0|4..|5.."}[5m])
)
```

Keep reporters separate. An unmatched route may have no destination name. Script 13 expects a 404 on /missing. A 404 on /market without the final slash is also possible. Check /market/ first.

### Q18 · What did the proxy say went wrong?

```promql
sum by (namespace, pod, reporter, response_flags) (
  increase(istio_requests_total{job="kubernetes-pods",namespace=~"demo|istio-ingress",response_flags!~"-|unknown|none|",response_flags!=""}[5m])
)
```

Common flags include NR for no matching route, UH for no healthy upstream, UF for connection failure, UT for timeout, UO for overflow and FI for a deliberate fault. Use access logs when a local reply is missing from metrics.

### Q19 · Did the fault exercise leave a 503 counter?

```promql
sum by (pod, reporter, response_flags) (istio_requests_total{job="kubernetes-pods",namespace="istio-ingress",response_code="503"})
```

Compare the total before and after 35. It includes older 503s and resets on proxy restart. Verify the test reply and FI in script 28. Remove the drill with 36. One local abort may only appear in logs.

### Q20 · Did the application itself receive a failing request?

```promql
sum by (pod, response_code, response_flags) (
  increase(istio_requests_total{job="kubernetes-pods",namespace="demo",reporter="destination",response_code=~"403|404|5.."}[5m])
)
```

A destination proxy saw the failure. Check application logs to see whether the handler ran. For a 403, check the caller identity and access rules. A 404 with a pod name in its body came from the sample app.

### Q21 · Are cluster DNS errors increasing? Optional

```promql
sum by (rcode) (increase(coredns_dns_responses_total{rcode=~"SERVFAIL|REFUSED|NXDOMAIN"}[5m]))
```

Requires CoreDNS metrics. NXDOMAIN can come from normal search attempts. These are cluster totals. Run 26 to test the lab names directly and inspect CoreDNS if that fails.

### Q22 · Are API calls slow or failing inside the mesh?

```promql
sum by (source_workload, response_code, response_flags) (
  rate(istio_requests_total{job="kubernetes-pods",reporter="source",destination_service_namespace="demo",destination_service_name="api",namespace="demo"}[2m])
)
```

A website calls the API over the mesh. The lab permits one retry on selected GET failures, a one-second limit per attempt and a 2.5-second total limit. A successful retry can hide an earlier failure. Check Q47 if enabled.


## 4. Watch API pod failover and worker loss

For a pod drill, run 34 in one terminal and 31 in another. Restore with 32 if interrupted. For a worker drill, use 43 with blue live, or use 37–42 manually. Step 40 stops the east Docker worker. Always run 42 after a manual shutdown. Step 44 removes the placement rules.

**Check the observer first.** Run the command below. If Prometheus lives on istio-lab-worker, stopping east can stop your monitoring too. The sample uses temporary storage. A replacement pod can lose history. Record the output from 20 and 41 separately and reopen 21 if the tunnel closes.

```bash
kubectl --context kind-istio-lab -n istio-system get pods -o wide
```

### Q23 · Which API pod is filling orders?

```promql
sum by (node, pod) (
  rate(istio_requests_total{job="kubernetes-pods",namespace="demo",reporter="destination",app="api"}[1m])
)
```

Before the test, look for traffic on both API copies. During a long outage only the survivor should keep gaining orders. A short drill can finish inside the one-minute window. Script 31 checks individual responses.

### Q24 · Which API pod counters keep moving?

```promql
sum by (node, pod) (istio_requests_total{job="kubernetes-pods",namespace="demo",reporter="destination",app="api"})
```

Run twice at least 15 seconds apart. A pod that stays up but stops receiving orders can have a flat counter. This is useful when a short drill barely changes Q23. Use 34 for the real ready list.

### Q25 · Did customers see errors during failover?

```promql
sum by (destination_service_name, response_code) (
  increase(istio_requests_total{job="kubernetes-pods",namespace="istio-ingress",reporter="source",response_code=~"0|5.."}[5m])
)
```

Compare with script 20. Gateway metrics cannot see an order that never reached a gateway. If the browser stops, reconnect 14. If the client sees failures, record them even if this chart is empty.

### Q26 · Which workers have a responding metrics endpoint?

```promql
max by (instance, kubernetes_io_hostname) (up{job="kubernetes-nodes"})
```

Compare east (istio-lab-worker) and west (istio-lab-worker2) with the control plane. A failed scrape is a clue. Use kubectl get nodes or Q38 for actual Kubernetes readiness.

### Q27 · Are copies spread across workers?

```promql
count by (node, app) (max by (node, app, pod) (up{job="kubernetes-pods",namespace="demo",app=~"market|school|garden|api"} == 1))
```

After 38, expect one responding copy per original app per worker. Green is a separate preview. Check 39 for actual scheduling. Missing targets can distort this view.

### Q28 · Did west receive both sides of the Market order?

```promql
sum by (app, pod) (
  rate(istio_requests_total{job="kubernetes-pods",namespace="demo",reporter="destination",node="istio-lab-worker2",app=~"market|api"}[1m])
)
```

Expect activity for both Market and API on west. Script 41 checks that the very same five orders name the west pods. Prometheus totals alone cannot pair an order with its API call.

### Q29 · Which containers use the most CPU?

```promql
topk(10, sum by (namespace, pod, container) (rate(container_cpu_usage_seconds_total{job="kubernetes-nodes-cadvisor",namespace=~"demo|istio-ingress|istio-system",container!~"POD|"}[2m])))
```

Requires a successful cAdvisor scrape. Values are CPU cores. 0.25 means one quarter of a core. Compare the app and istio-proxy containers before and after east closes.

### Q30 · How much memory is in use?

```promql
topk(10, max by (namespace, pod, container) (container_memory_working_set_bytes{job="kubernetes-nodes-cadvisor",namespace=~"demo|istio-ingress|istio-system",container!~"POD|"})) / 1024 / 1024
```

Values are MiB. Check the app separately from the proxy. The sample app container has a 128 MiB limit. Look at pod events if memory rises and restarts follow.


## 5. Follow a blue-green release

Blue uses the market Service and green uses market-green. Traffic sent straight to preview is different from traffic sent through the gateway. Only the gateway tells you which checkout shoppers are using.

| Stage | Run from the project folder | What to look for |
|---|---|---|
| Build and preview | 45, 46, 47, then 48 for a browser | Green works directly. Gateway orders stay blue. |
| Reject a bad preview | 49, then 51 | Preview fails. Blue keeps serving. Repair with 50. |
| Promote | 51, then 52, or use 56 from blue | Green handles new Market orders. Blue remains available. |
| Detect a later failure | Run 53 while green is live. Run 49 in a second terminal. | The guard attempts rollback. Check 54 if recovery is uncertain. |
| Full rollback exercise | 57 | Green fails after promotion. Blue returns and green is repaired. |
| Clean up | 54, then 55 | Blue is live. The preview release is removed. |

Keep script 20 running. For the fastest changes, trust the script checks and the route command below. A preview tunnel on 8081 can bypass proxy measurements. Script 47 uses the test client inside the mesh.

```bash
kubectl --context kind-istio-lab -n demo get virtualservice.networking.istio.io sites \
  -o jsonpath='{.spec.http[?(@.name=="market")].route[0].destination.host}'
```

### Q31 · Are blue and green both reachable for scraping?

```promql
max by (app, pod, version) (up{job="kubernetes-pods",namespace="demo",app=~"market|market-green"})
```

Expect two blue pods and two green pods while preview is installed. Green can report up=1 even while script 49 makes shopping fail.

### Q32 · Did the test shopper visit green directly?

```promql
sum by (source_workload, response_code) (istio_requests_total{job="kubernetes-pods",namespace="demo",reporter="source",destination_service_name="market-green"})
```

Look for client calls after 47. This is a running total for direct calls from demo workloads. It does not prove that the gateway switched.

### Q33 · Which Market version receives gateway traffic?

```promql
sum by (destination_service_name, response_code) (
  rate(istio_requests_total{job="kubernetes-pods",namespace="istio-ingress",reporter="source",destination_service_name=~"market|market-green"}[1m])
)
```

Watch market and market-green on a graph. After a full quiet minute for blue, its rate should fall to zero or disappear. Check the configured route above if both keep receiving new calls.

### Q34 · What percentage of gateway Market orders go to green?

```promql
100 * (
  sum (
    rate(istio_requests_total{job="kubernetes-pods",namespace="istio-ingress",reporter="source",destination_service_name="market-green"}[2m])
  )
  or
  0 * sum (
    rate(istio_requests_total{job="kubernetes-pods",namespace="istio-ingress",reporter="source",destination_service_name=~"market|market-green"}[2m])
  )
)
/
(sum (
  rate(istio_requests_total{job="kubernetes-pods",namespace="istio-ingress",reporter="source",destination_service_name=~"market|market-green"}[2m])
) > 0)
```

0% means blue only. 100% means green only. Intermediate values can reflect two minutes of history around a switch. No Market traffic gives no result. This lab uses a full switch.

### Q35 · Is the green checkout returning errors?

```promql
sum by (pod, response_code) (istio_requests_total{job="kubernetes-pods",namespace="demo",reporter="destination",app="market-green",response_code=~"5.."})
```

Use a counter for this short drill. Compare before and after 49 plus a real request. Run 50 to repair green. The counter will retain old failures. Use Q36 to check recovery.

### Q36 · Are new successful orders reaching blue after rollback?

```promql
sum by (pod) (
  rate(istio_requests_total{job="kubernetes-pods",namespace="istio-ingress",reporter="source",destination_service_name="market",response_code=~"2.."}[1m])
)
```

After a rollback, send fresh traffic and expect a positive rate. Compare with Q33 and the version displayed at port 8080. Script 54 checks four blue orders.

### Q37 · Did any Market, School or Garden calls fail after the change?

```promql
sum by (destination_service_name, response_code) (
  increase(istio_requests_total{job="kubernetes-pods",namespace="istio-ingress",reporter="source",destination_service_name=~"market|market-green|school|garden",response_code=~"5.."}[2m])
)
```

Script 52 tests the other sites too. An unrelated service failure can trigger the guard. Use 28 to check which store failed before trying another release.


## 6. Optional Kubernetes status checks

The bundled sample has no kube-state-metrics installation. Use the following checks immediately in a terminal. Only use Q38–Q44 if Prometheus also scrapes the corresponding kube-state-metrics families. The word Ready is like a cashier holding up an open sign.

```bash
kubectl --context kind-istio-lab get nodes -L lab.example/wing
kubectl --context kind-istio-lab -n demo get pods -o wide
kubectl --context kind-istio-lab -n demo get deploy,pdb
kubectl --context kind-istio-lab -n demo get endpointslices -l kubernetes.io/service-name=api -o yaml
kubectl --context kind-istio-lab -n demo get events --sort-by=.metadata.creationTimestamp
kubectl --context kind-istio-lab -n demo get pods -o custom-columns='POD:.metadata.name,IMAGES:.spec.containers[*].image'
```

### Q38 · Is each node Ready?

```promql
kube_node_status_condition{condition="Ready",status="true"}
```

1 means Ready. A stopped worker can show 0 while its status is Unknown. Check both worker names again after 42.

### Q39 · Which pods can take orders?

```promql
kube_pod_status_ready{namespace="demo",condition="true"}
```

Look for both API pods at 1 before and after 31. One should drop to 0 during a long enough drill. The marker can clear between scrapes. Use 34 to watch live.

### Q40 · Is anyone waiting for a seat?

```promql
kube_pod_status_phase{namespace="demo",phase="Pending"} == 1
```

After losing a worker, strict separation can leave a replacement waiting. Describe the pod to check scheduling events. Bring back east with 42.

### Q41 · Which Deployments lack available copies?

```promql
kube_deployment_spec_replicas{namespace=~"demo|istio-ingress|istio-system"}
- kube_deployment_status_replicas_available{namespace=~"demo|istio-ingress|istio-system"} > 0
```

The result is the number of missing copies. Check the rollout and events. An empty result is reassuring only if both source metrics exist.

### Q42 · Which containers restarted recently?

```promql
sum by (pod, container) (increase(kube_pod_container_status_restarts_total{namespace="demo"}[15m])) > 0
```

A readiness drill alone should not restart the app. Check logs from the previous container and memory use. A newly created pod has a new counter.

### Q43 · Which image is actually running?

```promql
group by (pod, image, image_id) (kube_pod_container_info{namespace="demo",container="app",pod=~"market-.*"})
```

Expect blue-v1 and your chosen green tag while preview exists. Compare image IDs if the tag was reused. A running image alone does not tell you where customers go.

### Q44 · Can Kubernetes voluntarily remove another copy?

```promql
kube_poddisruptionbudget_status_pod_disruptions_allowed{namespace="demo"}
```

Zero means the budget currently allows no additional voluntary eviction. The budget cannot prevent a Docker worker shutdown.


## 7. Deeper troubleshooting

These checks depend on which counters your components export. The lab uses a limited set of Envoy statistics. Look at Q45 before interpreting a blank panel. Use scripts 28–30 if the signals are missing.

### Q45 · Which optional metric families exist?

```promql
count by (__name__) ({__name__=~"pilot_(xds|total).*|envoy_cluster_.*(retry|overflow|ejections).*|kube_(node_status_condition|pod_status_ready|deployment_spec_replicas)|coredns_dns_responses_total|otelcol_(receiver|exporter)_.*spans.*"})
```

The values count time series. Missing names can mean a disabled counter, an absent exporter or a failed scrape. This checks available names without assuming every tool is installed.

### Q46 · How many proxies are connected to each istiod?

```promql
max by (pod) (pilot_xds{namespace="istio-system"})
```

If present, compare with your normal level. One replica can have more connections. Use 29 to verify individual proxy synchronization and 30 to inspect active routes.

### Q47 · Did proxies retry upstream calls?

```promql
sum by (pod, cluster_name) (increase(envoy_cluster_upstream_rq_retry{namespace=~"demo|istio-ingress"}[5m]))
```

Optional Envoy counter. Inspect the raw series for cluster labels. A rising count means extra attempts, even if the final reply was 200. Retries can add waiting time.

### Q48 · Did a connection pool overflow?

```promql
sum by (pod, __name__) ({__name__=~"envoy_cluster_upstream_(cx_overflow|rq_pending_overflow)",namespace=~"demo|istio-ingress"})
```

Optional running totals. Compare readings over time and check UO in gateway logs. The lab API rule limits connections and queued requests. Check backend speed before raising limits.

### Q49 · Is a proxy avoiding a failing endpoint?

```promql
max by (pod, cluster_name) (envoy_cluster_outlier_detection_ejections_active{namespace=~"demo|istio-ingress"})
```

Optional gauge. A positive value means a proxy currently set aside an endpoint. Step 31 changes readiness, 35 fails at the gateway and 49 breaks Market. None is a direct test of API outlier ejection.

### Q50 · Are monitoring components exposing metrics?

```promql
max by (pod) (up{namespace="istio-system",pod=~"(prometheus|grafana|kiali|jaeger|istiod).*"})
```

Some UIs do not advertise a scrape endpoint. Verify their Deployments with 25. If Kiali or Grafana is blank, check Q08, the namespace filter and time range. For Jaeger, run 19, 20 and 23, then search recent traces for Market or API.

### Q51 · Are trace spans arriving? Optional

```promql
sum by (pod, receiver) (rate({__name__=~"otelcol_receiver_accepted_spans(_total)?",namespace="istio-system"}[5m]))
```

Use only if Q45 shows a matching receiver counter. Open Jaeger to verify actual traces. A request metric alone cannot prove a trace was stored.


## End-of-drill checklist

- Restore the resource you changed. Use 32 for API readiness, 36 for the fault rule, 42 for a worker, 54 for the blue route and 50 to repair installed green pods.
- Run `./scripts/13-smoke.sh` and `./scripts/25-status.sh`. Confirm the expected live edition in the browser and check new orders with Q09 and Q33.
- Save the times, failed order count, version, worker name and recovery result. Run `./scripts/33-snapshot.sh` for local logs and status. It does not export Prometheus history. Save needed graph results separately before deleting the lab.
- Stop tunnels with Ctrl+C. Script 99 deletes the entire cluster. You cannot query its in-cluster Prometheus afterward.

## Reference material

The lab-specific names, jobs and timing come from vendor/prometheus.yaml, chart/templates/apps.yaml, values/green.yaml, manifests and the lab scripts.

- [Istio standard metrics and labels](https://istio.io/latest/docs/reference/config/metrics/)
- [Prometheus functions, including rate, increase and histogram_quantile](https://prometheus.io/docs/prometheus/latest/querying/functions/)
- [PromQL operators and vector matching](https://prometheus.io/docs/prometheus/latest/querying/operators/)
- [Istio and optional Envoy statistics](https://istio.io/latest/docs/ops/configuration/telemetry/envoy-stats/)
- [Kubernetes object metrics](https://github.com/kubernetes/kube-state-metrics/tree/main/docs/metrics)
- [Envoy access log response flags](https://www.envoyproxy.io/docs/envoy/latest/configuration/observability/access_log/usage)
