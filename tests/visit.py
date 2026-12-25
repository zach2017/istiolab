"""Executed inside the client pod. Each visit checks HTML, inventory and version."""
import json, sys, time, urllib.request
base, expected = sys.argv[1:3]
seconds = int(sys.argv[3])
deadline = time.monotonic() + seconds
streak = 0
while True:
    try:
        with urllib.request.urlopen(base + "/market/", timeout=6) as resp:
            page = resp.read().decode()
        with urllib.request.urlopen(base + "/market/data", timeout=6) as resp:
            data = json.load(resp)
        print(data, flush=True)
        if (f'data-edition="{expected}"' not in page or data["edition"] != expected
                or data["items"] != ["Mango", "Rice", "Beans"]
                or not data["apiPod"].startswith("api-")):
            raise ValueError("Unexpected inventory or release")
        streak += 1
        if streak == 4:
            print("Four checks passed for", expected)
            break
    except (OSError, KeyError, ValueError) as exc:
        print("Check failed:", exc, flush=True)
        if seconds == 0 or time.monotonic() >= deadline:
            raise SystemExit(1)
        streak = 0
    time.sleep(1)
