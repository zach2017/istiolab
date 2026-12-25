# Keep the grocery store open

## A hands-on school and grocery store lab

Suppose a school runs a small grocery store to raise money for field trips. Students can shop in the east or west wing. You have two jobs today.

1. Keep selling groceries when the east wing closes.
2. Try a new store page without losing the old one.

The first job is **failover**. Another copy takes over the work. The second job uses a **blue-green release**. Blue is the old page. Green is the new page. A **rollback** sends shoppers back to blue if green fails.

## Before class

Use a local computer with Docker running Linux containers. Install [kind](https://kind.sigs.k8s.io/docs/user/quick-start/), [kubectl](https://kubernetes.io/docs/tasks/tools/) and [Helm 3](https://helm.sh/docs/intro/install/). Use Bash on a Mac, Linux or Windows with WSL2. Use a kind node with Kubernetes 1.33 through 1.37 for this Istio 1.32.2 lab. Start with about 8 GB of Docker memory. If pods run out of memory, increase it. You need internet access to download container images.

Use the new ZIP in a fresh folder. The scripts use a local cluster named istio-lab. Run **kind get clusters** first. If that name belongs to unrelated work, use a different Docker environment. Keep these experiments off shared school or work systems.

If you used the earlier lab, finish any old failover test first. Run start.sh from the new folder to build blue-v1 and refresh the old apps, client and routes. This returns Market traffic to blue. Keep the new folder for all lessons.

```bash
cd istio-lab
chmod +x scripts/*.sh
./scripts/start.sh
```

Look for **Routes OK**. If this step fails, run ./scripts/25-status.sh and fix the first error before continuing. The README explains the earlier scripts.

Open another terminal in the same folder and run the command below. Leave that terminal open.

```bash
./scripts/14-open.sh
```

Visit [Market](http://localhost:8080/market/). Look for **blue**, Mango, Rice and Beans. The names below the button show which website and API answered. The site asks the API for groceries, like a cashier asking the stockroom what is available.

### Pick a lesson

| Goal | Shortcut | Expected finish |
|---|---|---|
| Close and reopen one school wing | ./scripts/43-worker-demo.sh | Both workers return. Placement rules stay on. |
| Put the new store page online | ./scripts/56-upgrade-demo.sh | Green serves Market. Blue stays running. |
| See a bad update roll back | ./scripts/57-rollback-demo.sh | Blue serves Market. Green is repaired. |

Run one lesson at a time. Start the worker lesson with blue live. Run ./scripts/54-blue.sh to return to blue. The shortcuts run the same steps that follow. Skip the shortcut if you want to run each step yourself.

## Lesson 1. Make a seating plan

A **node** is a computer where Kubernetes can place work. In this lab Docker gives us two pretend computers. A **pod** is a running copy of an app with its helper. A **label** is a name tag.

| Term | School example | Rule in this lab |
|---|---|---|
| Node affinity | Gym class needs a room marked for sports. | App pods must use a worker marked east or west. |
| Pod anti-affinity | Two first-aid helpers must be in different wings. | Two copies of the same app cannot share a worker. |
| Node selector | The student taking notes must sit in the west wing. | The test client stays on west so it can report what happens. |
| Readiness | A cashier is ready for customers. | A ready pod can receive new orders. |

Run each line and read the results before moving on.

```bash
./scripts/37-label.sh
./scripts/38-affinity.sh
./scripts/39-placement.sh
```

**37** gives the first worker the label east and the second worker the label west. **38** asks Helm to apply the seating rules. Helm replaces pods as needed. **39** prints the seating plan and checks it. Both Market copies, both API copies, both gateways and both istiod copies should be split across the workers, one of each pair on each worker. CoreDNS must also have a running copy outside east so names can still be looked up.

Look inside chart/templates/apps.yaml. Here is a shorter example for Market.

```yaml
affinity:
  nodeAffinity:
    requiredDuringSchedulingIgnoredDuringExecution:
      nodeSelectorTerms:
        - matchExpressions:
            - key: lab.example/wing
              operator: In
              values: [east, west]
  podAntiAffinity:
    requiredDuringSchedulingIgnoredDuringExecution:
      - labelSelector:
          matchLabels: {app: market}
        topologyKey: kubernetes.io/hostname
```

- **required** means the scheduler must obey the rule when it chooses a seat.
- **IgnoredDuringExecution** means changing the label later does not, by itself, move a running pod.
- **In** means either wing is allowed.
- **matchLabels** finds another Market pod.
- **hostname** makes each computer a separate seating area.

With only two seats, a third copy must wait. The split settings let one old pod leave before its replacement sits down. That is why the chart uses maxSurge 0 and maxUnavailable 1 in this lesson. During an outage, a waiting replacement can be normal. The surviving copy handles the work.

**Checkpoint.** If both Market copies were in the east wing, what would happen when it closed? Both would leave at once. The separate seating rule prevents that.

## Lesson 2. Take down one worker and prove failover

Save any work first. This stops a real local Docker container named istio-lab-worker. It also interrupts other pods on that worker. The script checks the kind cluster and worker labels. It never selects the control-plane container. Use the automatic 43-worker-demo.sh shortcut for a first try. It attempts to restart the worker even if a test fails or you press Ctrl+C.

For a manual drill, finish lesson 1 first. In another terminal watch requests.

```bash
./scripts/20-traffic.sh 240
```

In your main terminal run these commands one at a time. Always run 42 even if 41 reports an error.

```bash
./scripts/40-stop-worker.sh
./scripts/41-test-worker.sh
./scripts/42-start-worker.sh
```

1. **40** checks the seating plan and tries the websites. It stops east only after those checks pass.
2. **41** waits for Kubernetes to notice that east has stopped. It finds the west Market and API pod names. It must see those names on five good orders in a row through the gateway. It also checks the other sites.
3. **42** starts east again, waits for the pods to come back, checks their seats and tries the sites.

You may see errors while Kubernetes notices the outage. Write down how many requests failed. A passing test proves service recovered. It cannot promise every order succeeded during the change. A browser tunnel can close if its gateway pod stops. Run 14-open.sh again. The test client uses the gateway Service inside the cluster, so it does not need that tunnel.

If your terminal closes, reopen it in the lab folder and run 42-start-worker.sh. After both workers return, use the following command to remove the special seating rules and labels. Do this before moving to the next lesson if you want the original placement settings.

```bash
./scripts/44-clear-affinity.sh
```

**Think about it.** When east reopens, both checkout lines can take shoppers again. A shopper may still use west. Returning a worker to service does not force the next order to go there.

## Lesson 3. Open a new checkout lane

The school wants a new sign that says **Fresh picks**. Leave blue open. Build green beside it. Only Market changes. The School and Garden sites and the API keep their original images.

```bash
./scripts/45-build-green.sh
./scripts/46-deploy-green.sh
./scripts/47-preview.sh
```

- **45** builds a new Docker image called mesh-demo:green-v2 and copies it into kind. The Dockerfile saves the edition inside the image.
- **46** checks that blue still works. Helm creates a separate release named preview with two market-green pods and a Service. The old release named stores stays up.
- **47** uses the test client to order directly from green. It checks the page, the green edition, the grocery list and the API pod name four times.

To see the new page yourself, run the next command in a separate terminal.

```bash
./scripts/48-open-preview.sh
```

Compare [blue on port 8080](http://localhost:8080/market/) and [green on port 8081](http://localhost:8081/market/). The second link goes straight to the green Service. Shoppers using the gateway still see blue.

**Try a real edit.** Change Fresh picks in app/index.html to Friday specials. While blue is live, use a fresh tag for each build. The next two commands must use the same tag.

```bash
./scripts/45-build-green.sh mesh-demo:green-v3
./scripts/46-deploy-green.sh mesh-demo:green-v3
./scripts/47-preview.sh
```

A tag is like a date on a milk carton. A different tag helps Kubernetes tell the two batches apart. Restart the preview tunnel when pods change. If you change the actual groceries, update the expected list in tests/visit.py too.

## Lesson 4. Catch a bad update before shoppers see it

Imagine the store lights work but the cash register cannot ring up an order. Our failure script creates a small file in each green pod. Health checks still work. A real Market request returns HTTP 503, which means the store cannot serve that request.

```bash
./scripts/49-break-green.sh
./scripts/51-promote.sh
```

**Expected failure.** The preview test stops the promotion. Blue still handles public requests. Refresh port 8080 to check. Now repair green and try again.

```bash
./scripts/50-repair-green.sh
./scripts/51-promote.sh
./scripts/52-live-check.sh
```

**50** removes the failure files and retests green. **51** checks blue, checks green and then changes the Istio route for /market/. It waits for the gateway to start serving green. **52** tests green through the gateway and checks the other sites. If a test fails after the switch during promotion, 51 tries to restore blue and checks it. If the Kubernetes API is down, restore access and run 54 yourself.

Refresh port 8080. You should now see **green** and the new sign. The website address did not change. Istio changed which checkout lane receives the order.

| Stage | Gateway destination | Old website |
|---|---|---|
| Before preview | market | Running |
| During preview | market | Running |
| After passing tests and switching | market-green | Running |
| After rollback | market | Running |

The two route files are manifests/routes.yaml and manifests/green.yaml. Each describes the full lab route table. Only the Market destination differs. If you add another site, update both files. Treat these as lab files, since applying one replaces your edits to the same routes.

## Lesson 5. Make the live update fail

Use the shortcut below to watch a full practice run. It starts by sending traffic back to blue, builds the default green image, tests it, moves shoppers to green, causes a failure and checks that blue takes over. It repairs green at the end.

```bash
./scripts/57-rollback-demo.sh
```

Look for **Rollback verified**. A 503 in the middle is expected. If the script ends early, run 54-blue.sh first and 50-repair-green.sh next.

### Practice a failure that happens later

Make green live again. Start the guard in the same terminal.

```bash
./scripts/51-promote.sh
./scripts/53-guard.sh 30
```

While the guard runs, open another terminal in the lab folder.

```bash
./scripts/49-break-green.sh
```

The guard checks up to 30 rounds. When a live test fails, it applies the blue route and verifies blue. It exits with an error so a build system can see that green failed. Look for **Blue is serving Market**. The guard can also roll back if another site, the network or a test fails. Read the logs to find the cause. After the last round it stops watching. Closing the terminal stops the guard too.

### Repair or remove the update

```bash
./scripts/54-blue.sh
./scripts/50-repair-green.sh
./scripts/55-remove-green.sh
```

**54** manually restores the old route. **50** repairs green for another try. **55** removes the preview release after checking blue. Skip 55 if you want to keep green for later. The failure file also disappears if its pod is replaced.

## Help desk

| What you see | What to try |
|---|---|
| A worker is still down | Start Docker, then run 42-start-worker.sh. |
| Placement check stops | Run 25-status.sh. Look for a missing label, a waiting pod, or no DNS copy outside east. Keep east running until the check passes. |
| Green never appears | Run 47-preview.sh. Check the image tag and the Market destination. Then try 51-promote.sh from blue. |
| A page returns 503 | Run 28-logs.sh. Check which version is live. Restore blue with 54-blue.sh and repair green with 50-repair-green.sh. |
| Port 8080 stopped working | Restart 14-open.sh. Check the real path with 27-paths.sh. |
| You need more clues | Run 33-snapshot.sh. Review the report before sharing it. |

To see where the orders went, run ./scripts/observe.sh and ./scripts/20-traffic.sh 120. Open ./scripts/24-open-kiali.sh in another terminal and visit [Kiali](http://localhost:20001). Look at demo and istio-ingress. Try to spot market-green, market and api. Compare a time window before and after a switch.

## Exit ticket

1. Why do we split two copies between workers? One can serve orders if the other wing closes.
2. Why test a real order? A green health light can miss a broken checkout.
3. Why keep blue running? We can send orders back without building the old image again.
4. What if the whole computer shuts down? Both pretend workers stop. This exercise tests one worker outage on one machine.

When class is over, stop the tunnels with Ctrl+C. Only if you want to erase the entire local lab, run ./scripts/99-delete.sh istio-lab.

For teachers, see [Kubernetes placement rules](https://kubernetes.io/docs/concepts/scheduling-eviction/assign-pod-node/), [node status](https://kubernetes.io/docs/concepts/architecture/nodes/) and [Istio traffic shifting](https://istio.io/latest/docs/tasks/traffic-management/traffic-shifting/).
