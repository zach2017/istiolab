"""Run from lab root. Requires Helm 3, Python, PyYAML and jsonschema."""
from pathlib import Path
import subprocess as sp, yaml, jsonschema, os, sys, time, tempfile, urllib.request as url, json, socket
for p in Path("scripts").glob("*.sh"):
    sp.run(["bash","-n",p],check=True)
def render(name,chart,ns,*args):
    data=sp.check_output(["helm","template",name,chart,"-n",ns,*args])
    return [r for r in yaml.safe_load_all(data) if r]
sp.run(["helm","lint","chart"],check=True)
base=render("istio-base","vendor/base-1.32.2.tgz","istio-system","--include-crds","--set","defaultRevision=default")
schemas={(r["spec"]["names"]["kind"],v["name"]):v["schema"]["openAPIV3Schema"]
         for r in base if r["kind"]=="CustomResourceDefinition" for v in r["spec"]["versions"]}
for f in [*Path("manifests").glob("*.yaml"),*Path("vendor").glob("*.yaml")]:
    for doc in yaml.safe_load_all(f.read_text()):
        if doc and "istio.io/" in doc["apiVersion"]:
            jsonschema.Draft4Validator(schemas[doc["kind"],doc["apiVersion"].split("/")[-1]]).validate(doc)
            print("Validated",doc["metadata"]["name"])
for comp,name,ns in [("gateway","istio-ingressgateway","istio-ingress"),("istiod","istiod","istio-system")]:
    docs=render(name,"vendor/"+comp+"-1.32.2.tgz",ns,"-f","values/"+comp+".yaml")
    dep=next(d for d in docs if d["kind"]=="Deployment")
    assert dep["spec"]["replicas"]==2
    tpl=dep["spec"]["template"]
    if comp=="gateway": assert tpl["metadata"]["labels"]["istio"]=="ingressgateway"
    else: assert tpl["spec"]["containers"][0]["image"]=="docker.io/istio/pilot:1.32.2"
apps=render("stores","chart","demo")
assert len(apps)==12
assert {d["metadata"]["name"] for d in apps if d["kind"]=="Service"}=={"market","garden","school","api"}
children=[]
def launch(role,upstream="",edition="blue",fault="/tmp/bad-sale"):
    with socket.socket() as s:
        s.bind(("127.0.0.1",0))
        port=str(s.getsockname()[1])
    p=sp.Popen([sys.executable,"app/server.py"],env=dict(os.environ,PORT=port,ROLE=role,POD_NAME=role+"-local",UPSTREAM=upstream,EDITION=edition,FAULT_FILE=fault),
               stdout=sp.DEVNULL,stderr=sp.DEVNULL)
    children.append(p)
    root="http://127.0.0.1:"+port
    for _ in range(60):
        try:
            if url.urlopen(root+"/ready",timeout=1).status==200: return root
        except OSError: time.sleep(.05)
    raise RuntimeError(role)
try:
    api=launch("api")+"/api/items"
    for role in ["market","school","garden"]:
        site=launch(role,api)+"/"+role+"/"
        assert role in url.urlopen(site).read().decode()
        assert json.load(url.urlopen(site+"data"))["items"]==json.load(url.urlopen(api))["items"][role]
        print("GET OK",role)
    with tempfile.TemporaryDirectory() as folder:
        fault=Path(folder)/"bad-sale"
        green=launch("market",api,"green",str(fault))
        def visit():
            return sp.run([sys.executable,"tests/visit.py",green,"green","0"]).returncode
        assert visit()==0
        fault.touch()
        assert url.urlopen(green+"/ready").status==200
        assert visit()!=0
        fault.unlink()
        assert visit()==0
finally:
    for p in children:
        p.terminate()
        p.wait()
split=render("stores","chart","demo","--set","splitWorkers=true")
green=render("preview","chart","demo","-f","values/green.yaml")
for obj in split:
    if obj["kind"]=="Deployment":
        a=obj["spec"]["template"]["spec"]["affinity"]
        assert all(key in a for key in ["nodeAffinity","podAntiAffinity"])
dep=next(x for x in green if x["kind"]=="Deployment")
container=dep["spec"]["template"]["spec"]["containers"][0]
assert dep["metadata"]["name"]=="market-green"
assert container["image"]=="mesh-demo:green-v2" and container["env"][0]["value"]=="market"
for comp,name,ns in [("gateway","istio-ingressgateway","istio-ingress"),("istiod","istiod","istio-system")]:
    docs=render(name,"vendor/"+comp+"-1.32.2.tgz",ns,"-f","values/"+comp+".yaml","-f","values/split-"+comp+".yaml")
    dep=next(d for d in docs if d["kind"]=="Deployment")
    assert "podAntiAffinity" in dep["spec"]["template"]["spec"]["affinity"]
    assert dep["spec"]["strategy"]["rollingUpdate"]["maxUnavailable"]==1
assert Path("manifests/routes.yaml").read_text().replace("host: market.","host: market-green.")==Path("manifests/green.yaml").read_text()
print("Split and preview charts passed")
