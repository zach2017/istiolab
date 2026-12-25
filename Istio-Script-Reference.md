# Istio lab script reference

Use this as a menu. **Do not run the whole list in order.** Some commands stop a worker, break a website or delete the lab.

After extracting the ZIP, open Bash in the folder that contains istio-lab and run these commands once.

```bash
cd istio-lab
chmod +x scripts/*.sh
```

Run the examples below from that project folder. Use a separate terminal for each open dashboard or website tunnel. Stop a tunnel with **Ctrl+C**. The sites keep running inside Kubernetes.

- **First visit** — Run `./scripts/start.sh` and then `./scripts/14-open.sh`.
- **Worker outage** — Run `./scripts/43-worker-demo.sh` with blue live. If the worker stays down, use `./scripts/42-start-worker.sh`.
- **Bad update** — Run `./scripts/57-rollback-demo.sh`. To send shoppers back to blue yourself, use `./scripts/54-blue.sh`.

Blue is the original Market site. Green is the updated site. A gateway is the front door. A pod is one running copy of a service. A worker is the computer where pods run.

## Shortcuts

- **Set up the lab**
  - **Command** — `./scripts/start.sh`
  - **What it does** — Runs steps 00–13 in order. Think of opening a grocery store, stocking the shelves and testing the checkout.
  - **What to expect** — Look for `Routes OK`. Running it again puts the blue route and default Helm settings back.

- **Install the monitoring tools**
  - **Command** — `./scripts/observe.sh`
  - **What it does** — Runs steps 15–19. It installs the tools that count requests, draw graphs and follow an order from the door to the stockroom.
  - **What to expect** — Run 20 to give the tools something to show, then open a dashboard with 21–24.

## Prepare Docker and Kubernetes

- **Check your tools**
  - **Command** — `./scripts/00-check.sh`
  - **What it does** — Finds Docker, kind, kubectl and Helm. Runs `docker info` to make sure the Docker engine answers.
  - **What to expect** — If a required tool is missing, fix it before continuing. Only 29 and 30 require istioctl.

- **Create the school campus**
  - **Command** — `./scripts/01-cluster.sh`
  - **What it does** — Runs `kind create cluster` with the lab configuration if the cluster does not already exist. It reuses a cluster named `istio-lab`.
  - **What to expect** — Look for one control-plane node and two workers. Use the lab only if this cluster is yours to change.

- **Build the original blue image**
  - **Command** — `./scripts/02-build.sh`
  - **What it does** — Runs `docker build -t mesh-demo:blue-v1 app`. This packages the website and API code like a lunchbox ready to carry.
  - **What to expect** — The image is on your computer. Step 03 takes it to the workers.

- **Deliver the blue image**
  - **Command** — `./scripts/03-load.sh`
  - **What it does** — Runs `kind load docker-image mesh-demo:blue-v1 --name istio-lab` to copy the image into the cluster.
  - **What to expect** — Run this after rebuilding blue. Existing pods keep running their current copy until replaced.

- **Teach Kubernetes the Istio rules**
  - **Command** — `./scripts/04-base.sh`
  - **What it does** — Installs the base Helm chart. It gives Kubernetes the forms it needs to recognize new kinds of rules, such as a VirtualService.
  - **What to expect** — The Helm release is called `istio-base`. Install it before 05.

- **Start the Istio control plane**
  - **Command** — `./scripts/05-istiod.sh`
  - **What it does** — Installs two copies of istiod. Like a school office, istiod sends updated directions to the helpers that handle traffic.
  - **What to expect** — Look for two ready istiod pods in `istio-system` using 25.

- **Set up the front doors**
  - **Command** — `./scripts/06-ingress.sh`
  - **What it does** — Installs two gateway pods and a private Service. Both doors can receive visitor requests.
  - **What to expect** — The gateway runs in `istio-ingress`. Step 09 tells it which traffic to accept.

- **Prepare the demo area**
  - **Command** — `./scripts/07-namespace.sh`
  - **What it does** — Creates the demo namespace and sets `istio-injection=enabled`. New pods get a traffic helper called a sidecar.
  - **What to expect** — Apply the label before 08. Existing pods need to be replaced to get a new sidecar.

- **Open the stores**
  - **Command** — `./scripts/08-apps.sh`
  - **What it does** — Uses Helm to install Market, School, Garden and the API. Each starts with two copies, a Service and a rule that limits planned interruptions.
  - **What to expect** — Check for eight app pods with 25. This step restores the default app placement settings.

- **Open the front door for HTTP**
  - **Command** — `./scripts/09-gateway.sh`
  - **What it does** — Applies `manifests/gateway.yaml`. The gateway listens on port 80 and accepts route definitions from the demo namespace.
  - **What to expect** — Customers still need the directions in 10.

- **Post the directions**
  - **Command** — `./scripts/10-routes.sh`
  - **What it does** — Applies `manifests/routes.yaml`. The home page sends visitors to Market. Each website and the API get their own path.
  - **What to expect** — This restores the full default route table, including blue Market. Use 54 for a checked rollback.

- **Protect the stockroom**
  - **Command** — `./scripts/11-resilience.sh`
  - **What it does** — Applies connection limits, temporarily avoids failing API copies and allows one retry for selected internal GET failures.
  - **What to expect** — These rules help with short failures. They cannot fill orders if every API copy is down.

- **Send in a test shopper**
  - **Command** — `./scripts/12-client.sh`
  - **What it does** — Starts a client pod inside the cluster. Later tests use it to call the stores from the same network.
  - **What to expect** — Wait for the client rollout to finish before running 13.

- **Test the checkout**
  - **Command** — `./scripts/13-smoke.sh`
  - **What it does** — Visits all three pages through the gateway, checks their data and the API, then tries a missing address.
  - **What to expect** — Expect `Routes OK`. A 404 for the missing address is part of the test.

- **Open the websites**
  - **Command** — `./scripts/14-open.sh`
  - **What it does** — Runs `kubectl port-forward` to connect local port 8080 to gateway port 80.
  - **What to expect** — Open [Market](http://localhost:8080/market/), [School](http://localhost:8080/school/) or [Garden](http://localhost:8080/garden/). Keep this terminal open.

## Measure and follow requests

- **Install Prometheus**
  - **Command** — `./scripts/15-prometheus.sh`
  - **What it does** — Collects measurements such as how many orders reached the store and how many failed.
  - **What to expect** — After it starts, use 21 to view the numbers.

- **Install Grafana**
  - **Command** — `./scripts/16-grafana.sh`
  - **What it does** — Loads dashboards that turn Prometheus measurements into charts, like a graph of lunchtime sales.
  - **What to expect** — Run 15 first. Use 22 to see the charts.

- **Install Jaeger**
  - **Command** — `./scripts/17-jaeger.sh`
  - **What it does** — Starts a place to collect traces. A trace is like a receipt showing the stops an order made and how long each took.
  - **What to expect** — Use 19 to turn on tracing and 23 to search the results.

- **Install Kiali**
  - **Command** — `./scripts/18-kiali.sh`
  - **What it does** — Starts a map of which services talk to each other. Kiali uses data collected by Prometheus.
  - **What to expect** — Run 15 first. Open the map with 24 after sending traffic.

- **Turn on request tracing**
  - **Command** — `./scripts/19-tracing.sh`
  - **What it does** — Applies `manifests/tracing.yaml` so the lab asks Istio to trace every request and send the details to Jaeger.
  - **What to expect** — This high sampling rate is for practice. Generate traffic with 20.

- **Send 120 test orders**
  - **Command** — `./scripts/20-traffic.sh 120`
  - **What it does** — Cycles through Market, School and Garden using the gateway. It waits half a second between requests.
  - **What to expect** — The number is the request count. It defaults to 120. The script reports failure at the end if a request raised a network or HTTP error.

- **Open Prometheus**
  - **Command** — `./scripts/21-open-prometheus.sh`
  - **What it does** — Forwards local port 9090 to the metrics service.
  - **What to expect** — Open [Prometheus](http://localhost:9090) and try the query `istio_requests_total`.

- **Open Grafana**
  - **Command** — `./scripts/22-open-grafana.sh`
  - **What it does** — Forwards local port 3000 to Grafana.
  - **What to expect** — Open [Grafana](http://localhost:3000) and look for the Istio dashboards. Choose the demo namespace.

- **Open Jaeger**
  - **Command** — `./scripts/23-open-jaeger.sh`
  - **What it does** — Connects local port 16686 to the tracing service on port 80.
  - **What to expect** — Open [Jaeger](http://localhost:16686) and search recent Market or API requests.

- **Open Kiali**
  - **Command** — `./scripts/24-open-kiali.sh`
  - **What it does** — Connects local port 20001 to the Kiali service.
  - **What to expect** — Open [Kiali](http://localhost:20001) and select the demo and istio-ingress namespaces. Run 20 if the map is empty.

## Find network problems

- **Read the school attendance sheet**
  - **Command** — `./scripts/25-status.sh`
  - **What it does** — Lists nodes, pods, Services, disruption budgets, traffic rules, API addresses and recent demo events.
  - **What to expect** — Look for missing pods, restarts, `Pending` or `NotReady`. This is a good first check when something breaks.

- **Check the address book**
  - **Command** — `./scripts/26-dns.sh`
  - **What it does** — Asks the client to look up the short API name, its full name and the gateway name using DNS.
  - **What to expect** — Each name should return an IP address. Step 27 checks whether anyone answers there.

- **Find the broken part of a trip**
  - **Command** — `./scripts/27-paths.sh`
  - **What it does** — Calls the API directly, calls blue Market, then tests the API and Market through the gateway.
  - **What to expect** — It stops at the first failure. If direct calls pass and gateway calls fail, check the entrance and its directions.

- **Read recent messages**
  - **Command** — `./scripts/28-logs.sh`
  - **What it does** — Prints recent logs from the gateway, apps and their traffic helpers, including green Market if installed.
  - **What to expect** — Match a pod name, request ID or HTTP status to the failed order.

- **Check for confusing directions**
  - **Command** — `./scripts/29-analyze.sh`
  - **What it does** — Runs `istioctl analyze` across namespaces and `istioctl proxy-status` to check which helpers received their updates.
  - **What to expect** — Review warnings and any proxy that is out of sync. Install istioctl first.

- **Inspect actual traffic rules**
  - **Command** — `./scripts/30-proxies.sh`
  - **What it does** — Uses `istioctl proxy-config` on one gateway and one blue Market proxy. It shows ports, routes, destinations and pod addresses.
  - **What to expect** — Compare these directions with 25. A missing API address points to a different problem than a missing route.

## Practice a pod failure or gateway error

- **Temporarily close one checkout**
  - **Command** — `./scripts/31-failover.sh`
  - **What it does** — Marks one of two API pods unready. It checks ten orders through the gateway against the remaining pod and tries to restore the first on exit.
  - **What to expect** — Run 34 in a second terminal first. If interrupted, use 32.

- **Reopen both checkouts**
  - **Command** — `./scripts/32-restore.sh`
  - **What it does** — Removes the practice file `/tmp/unready` from all API pods and waits for them to become ready.
  - **What to expect** — Run 13 to confirm the sites work again.

- **Save a troubleshooting report**
  - **Command** — `./scripts/33-snapshot.sh`
  - **What it does** — Creates a private `report.*` folder with status, logs and service addresses. Adds proxy checks if istioctl is available.
  - **What to expect** — The first line gives the folder path. Review logs and addresses before sharing.

- **Watch the list of API helpers**
  - **Command** — `./scripts/34-endpoints.sh`
  - **What it does** — Watches EndpointSlices, the lists Kubernetes uses to track which pods can receive orders.
  - **What to expect** — During 31, watch for readiness to change and then recover. Press Ctrl+C to stop watching.

- **Create a gateway error**
  - **Command** — `./scripts/35-fault.sh`
  - **What it does** — Adds a special route for `drill.test`. It asks for a normal order, then sends `x-lab-fault: yes` to trigger a 503 at the gateway.
  - **What to expect** — Expect `Expected Envoy fault observed`. The special rule stays in place until 36.

- **Remove the gateway error**
  - **Command** — `./scripts/36-clear-fault.sh`
  - **What it does** — Deletes only the special rule from `manifests/fault.yaml`.
  - **What to expect** — Run 13 to check ordinary routes. A broken green website uses a separate repair in 50.

## Practice a worker outage

- **Name the two school wings**
  - **Command** — `./scripts/37-label.sh`
  - **What it does** — Verifies the east worker, waits for both workers and adds the labels `lab.example/wing=east` and `lab.example/wing=west`.
  - **What to expect** — Read the last column of the node list to check the labels.

- **Give each team separate seats**
  - **Command** — `./scripts/38-affinity.sh`
  - **What it does** — Uses node affinity to allow labeled workers and pod anti-affinity to keep matching copies apart. Splits the gateways and istiod too. The test client sits in west.
  - **What to expect** — Run 37 first. Wait for replacement pods and the automatic placement check.

- **Check the seating plan**
  - **Command** — `./scripts/39-placement.sh`
  - **What it does** — Checks that the original apps, gateways and istiod have copies on both workers. Looks for the client on west and a DNS pod outside east.
  - **What to expect** — If it fails, leave east running. Use 25 to find the missing copy.

- **Stop the east worker**
  - **Command** — `./scripts/40-stop-worker.sh`
  - **What it does** — **Disruptive.** Verifies the worker, placement, blue route and website tests before running `docker stop -t 5 istio-lab-worker`.
  - **What to expect** — This stops every pod on that worker. Run 41 next and always run 42, even if the test fails.

- **Prove west can serve orders**
  - **Command** — `./scripts/41-test-worker.sh`
  - **What it does** — Waits for Kubernetes to notice east is down. Checks five consecutive Market orders against the west website and API pod names, then runs 13.
  - **What to expect** — Some orders may fail during the change. A pass means service recovered. Run 42 afterward.

- **Restart the east worker**
  - **Command** — `./scripts/42-start-worker.sh`
  - **What it does** — Runs `docker start istio-lab-worker`, waits for the node and workloads, checks placement and retests the websites.
  - **What to expect** — If the browser tunnel closed, restart 14.

- **Run the worker exercise automatically**
  - **Command** — `./scripts/43-worker-demo.sh`
  - **What it does** — With blue live, runs 37 and 38, stops east and tests west. It attempts 42 on exit, including after a failed test.
  - **What to expect** — Use this instead of running 37–42 one by one. If your terminal closes, run 42 yourself. The seating rules remain until 44.

- **Clear the special seating plan**
  - **Command** — `./scripts/44-clear-affinity.sh`
  - **What it does** — Waits for both workers, restores standard Helm settings, removes the client placement rule and clears the wing labels.
  - **What to expect** — The regular website tests run again. Use this after 42 or 43.

## Upgrade Market and roll back a bad release

- **Build the green image**
  - **Command** — `./scripts/45-build-green.sh`
  - **What it does** — Builds the new Market edition and loads it into kind. The default tag is `mesh-demo:green-v2`.
  - **What to expect** — For another build, append `mesh-demo:green-v3` to both 45 and 46 so they use the same batch.

- **Open a second checkout lane**
  - **Command** — `./scripts/46-deploy-green.sh`
  - **What it does** — Checks blue first. Helm installs the green Market pods and Service as a separate release named `preview`.
  - **What to expect** — Shoppers still use blue. If you selected a tag in 45, supply it here too.

- **Test green before opening**
  - **Command** — `./scripts/47-preview.sh`
  - **What it does** — Visits green directly four times. Checks the page, edition, grocery list and API pod name.
  - **What to expect** — Look for `Four checks passed for green`. If it fails, keep blue live.

- **Open the preview in a browser**
  - **Command** — `./scripts/48-open-preview.sh`
  - **What it does** — Forwards port 8081 directly to the green Service without changing the gateway.
  - **What to expect** — Compare [green preview](http://localhost:8081/market/) with [the live page](http://localhost:8080/market/). Leave both tunnels open.

- **Break the green checkout**
  - **Command** — `./scripts/49-break-green.sh`
  - **What it does** — **Causes errors.** Creates `/tmp/bad-sale` on green pods. The health page still works, but Market orders return 503.
  - **What to expect** — If green is live, customers see the error. Use 54 to move them to blue and 50 to repair green.

- **Repair green**
  - **Command** — `./scripts/50-repair-green.sh`
  - **What it does** — Removes the practice failure file on each green pod and runs 47 again.
  - **What to expect** — Green should pass its preview checks. This leaves the live route unchanged.

- **Switch shoppers to green**
  - **Command** — `./scripts/51-promote.sh`
  - **What it does** — Checks blue and previews green. It applies `manifests/green.yaml`, waits for green at the gateway and runs 52.
  - **What to expect** — A failed preview leaves blue live. A failure during the switch triggers an attempt to restore blue. If recovery is uncertain, run 54.

- **Check the live green page**
  - **Command** — `./scripts/52-live-check.sh`
  - **What it does** — Checks four real orders through the gateway and runs the regular website tests.
  - **What to expect** — By itself this only reports success or failure. Use 53 if you want later failures to trigger rollback.

- **Watch for a later failure**
  - **Command** — `./scripts/53-guard.sh 30`
  - **What it does** — Watches green for up to 30 test rounds, pausing three seconds between rounds. Any failed round triggers 54.
  - **What to expect** — The number counts rounds, not seconds. Without it the default is 12. It exits with an error after a failed round, even if blue recovers. Watching stops when the script ends.

- **Send shoppers back to blue**
  - **Command** — `./scripts/54-blue.sh`
  - **What it does** — Applies the original route table, checks the Market destination and places test orders through the gateway.
  - **What to expect** — Look for `Blue is serving Market`. Green stays installed for repairs.

- **Remove the green checkout**
  - **Command** — `./scripts/55-remove-green.sh`
  - **What it does** — Checks that blue is live and working, then runs `helm uninstall preview` in demo.
  - **What to expect** — This removes the preview release. Skip it if you want to try green again.

- **Run a successful upgrade**
  - **Command** — `./scripts/56-upgrade-demo.sh`
  - **What it does** — Combines 45, 46 and 51. It builds, delivers, tests and switches to green. You can add a new image tag as the first argument.
  - **What to expect** — Start with blue live. Green serves customers after success. Blue keeps running for rollback.

- **Practice automatic rollback**
  - **Command** — `./scripts/57-rollback-demo.sh`
  - **What it does** — Returns to blue, builds green and promotes it. Only after green passes does the script deliberately break it. It verifies blue took over and repairs green.
  - **What to expect** — A 503 is expected in the middle. Look for `Rollback verified` at the end. If interrupted, run 54 and then 50.

## Shared helpers

- **Shared commands for the lab**
  - **Command** — `bash -n ./scripts/common.sh`
  - **What it does** — Other scripts load this file to choose the lab folder, target `kind-istio-lab`, run Helm and send test orders.
  - **What to expect** — The command shown checks Bash syntax only. The file is a toolbox, so you do not need to start it.

- **Shared commands for the worker drill**
  - **Command** — `bash -n ./scripts/workers.sh`
  - **What it does** — Loads common.sh, names east and west, checks the Docker worker identity and checks where pods are running.
  - **What to expect** — The command shown checks Bash syntax only. Run 39 to check real placement.

## Delete the lab

- **Erase the entire local cluster**
  - **Command** — `./scripts/99-delete.sh istio-lab`
  - **What it does** — **Destructive.** Runs `kind delete cluster --name istio-lab`. The extra name is required to confirm deletion.
  - **What to expect** — Use only when finished. All workloads and cluster data in that lab are removed. Local project files, reports and Docker images remain.

