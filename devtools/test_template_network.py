"""Run a loopback dedicated server plus two actual Godot client processes."""
import json
from pathlib import Path
import subprocess
import time

ROOT=Path(__file__).resolve().parents[1]
GODOT=ROOT/"tools/godot/Godot_v4.7.2-stable_win64_console.exe"
CLIENT=ROOT/"client3d"
OUT=ROOT/"builds/template-tests"
OUT.mkdir(parents=True,exist_ok=True)
base=[str(GODOT),"--headless","--path",str(CLIENT)]
handles=[];processes=[];results={}
try:
    server_log=(OUT/"server.log").open("w",encoding="utf-8")
    handles.append(server_log)
    server=subprocess.Popen(base+["--","--local-test","--port=18081"],stdout=server_log,stderr=subprocess.STDOUT)
    processes.append(server)
    # Startup delay is bounded; clients also have a 15-second registration deadline.
    time.sleep(1)
    if server.poll() is not None:raise RuntimeError("Server failed to start; inspect server.log")
    clients=[]
    for role,skin in [("ClientA","blue"),("ClientB","red")]:
        log=(OUT/(role+".log")).open("w",encoding="utf-8");handles.append(log)
        process=subprocess.Popen(base+["--script","tests/network_client.gd","--","--join=127.0.0.1","--port=18081","--nick="+role,"--skin="+skin],stdout=log,stderr=subprocess.STDOUT)
        processes.append(process);clients.append((role,process))
    for role,process in clients:
        code=process.wait(timeout=30)
        for handle in handles:handle.flush()
        lines=(OUT/(role+".log")).read_text(encoding="utf-8",errors="replace").splitlines()
        line=next((line for line in lines if line.startswith("TEMPLATE_CLIENT "+role+" ")),"")
        checks=json.loads(line.split(" ",2)[2]) if line else {}
        results[role]={"exit_code":code,"checks":checks,"passed":code==0 and bool(checks) and all(checks.values())}
    time.sleep(.3)
finally:
    for process in reversed(processes):
        if process.poll() is None:
            process.terminate()
            try:process.wait(timeout=5)
            except subprocess.TimeoutExpired:process.kill();process.wait()
    for handle in handles:handle.close()
server_output=(OUT/"server.log").read_text(encoding="utf-8",errors="replace")
results["server_errors"]=[line for line in server_output.splitlines() if "ERROR:" in line]
results["passed"]=len(results)==3 and all(results[role]["passed"] for role in ("ClientA","ClientB")) and not results["server_errors"]
(OUT/"report.json").write_text(json.dumps(results,indent=2),encoding="utf-8")
print(json.dumps(results))
raise SystemExit(0 if results["passed"] else 1)
