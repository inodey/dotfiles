#!/usr/bin/env python3
import json
import os
import signal
import subprocess
import threading


def run(*cmd):
    return subprocess.run(cmd, capture_output=True, text=True).stdout


def private_pids():
    clients = json.loads(run("hyprctl", "clients", "-j") or "[]")
    return {c["pid"] for c in clients if any(t.rstrip("*") == "private" for t in c.get("tags", []))}


def ancestors(pid):
    chain = set()
    while pid and pid > 1 and pid not in chain:
        chain.add(pid)
        try:
            with open(f"/proc/{pid}/stat") as f:
                pid = int(f.read().rsplit(")", 1)[1].split()[1])
        except (OSError, ValueError, IndexError):
            break
    return chain


def owner_pid(props, clients):
    pid = props.get("application.process.id")
    if pid is None:
        client = clients.get(props.get("client.id"), {})
        pid = client.get("application.process.id") or client.get("pipewire.sec.pid")
    try:
        return int(pid)
    except (TypeError, ValueError):
        return None


cut = {}
lock = threading.Lock()


def sweep():
    with lock:
        hidden = private_pids()
        graph = json.loads(run("pw-dump") or "[]")
        nodes, clients, ports, links = {}, {}, {}, []
        for obj in graph:
            kind = obj.get("type", "")
            props = (obj.get("info") or {}).get("props") or {}
            if kind.endswith(":Node"):
                nodes[obj["id"]] = props
            elif kind.endswith(":Client"):
                clients[str(obj["id"])] = props
                clients[obj["id"]] = props
            elif kind.endswith(":Port"):
                ports[obj["id"]] = props
            elif kind.endswith(":Link"):
                links.append(obj)

        def is_private(node_id):
            props = nodes.get(node_id, {})
            if props.get("media.class") != "Stream/Output/Audio":
                return False
            pid = owner_pid(props, clients)
            return pid is not None and bool(ancestors(pid) & hidden)

        for link in links:
            info = link.get("info") or {}
            out_node, in_node = info.get("output-node-id"), info.get("input-node-id")
            if not is_private(out_node):
                continue
            if not nodes.get(in_node, {}).get("media.class", "").startswith("Stream/Input"):
                continue
            pair = (info.get("output-port-id"), info.get("input-port-id"))
            cut[pair] = out_node
            run("pw-link", "-d", str(link["id"]))

        for pair, out_node in list(cut.items()):
            if out_node not in nodes or pair[0] not in ports or pair[1] not in ports:
                del cut[pair]
            elif not is_private(out_node):
                run("pw-link", str(pair[0]), str(pair[1]))
                del cut[pair]


if __name__ == "__main__":
    with open(os.path.join(os.environ["XDG_RUNTIME_DIR"], "private-audio.pid"), "w") as f:
        f.write(str(os.getpid()))
    signal.signal(signal.SIGUSR1, lambda *_: threading.Thread(target=sweep).start())
    sweep()
    monitor = subprocess.Popen(["pw-link", "-lmI"], stdout=subprocess.PIPE, text=True)
    for line in monitor.stdout:
        if line.startswith("+") and ("|->" in line or "|<-" in line):
            sweep()
