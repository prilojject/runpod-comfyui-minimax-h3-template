import json, os, urllib.request
here = os.path.dirname(__file__)
readme = open(os.path.join(here, "template-readme.md")).read()
inp = {
  "name": "ComfyUI + MiniMax-H3 (Image-to-Video & Text-to-Video)",
  "imageName": "ghcr.io/prilojject/runpod-comfyui-minimax-h3-template:latest",
  "isPublic": True,
  "isServerless": False,
  "containerDiskInGb": 30,
  "volumeInGb": 80,
  "volumeMountPath": "/workspace",
  "ports": "8188/http,22/tcp",
  "dockerArgs": "",
  "env": [
    {"key": "MODEL_REPO", "value": "Comfy-Org/MiniMax-H3"},
    {"key": "MODEL_REVISION", "value": "main"},
    {"key": "DOWNLOAD_OPTIONAL", "value": "true"},
  ],
  "readme": readme,
  "category": "NVIDIA",
}
json.dump(inp, open(os.path.join(here, "runpod-template.json"), "w"), indent=2)
q = """mutation($i: SaveTemplateInput){ saveTemplate(input:$i){ id name isPublic imageName containerDiskInGb volumeInGb volumeMountPath ports isServerless env { key value } } }"""
r = urllib.request.Request("https://api.runpod.io/graphql", json.dumps({"query": q, "variables": {"i": inp}}).encode(),
    {"Authorization": "Bearer " + os.environ["RUNPOD_API_KEY"], "Content-Type": "application/json", "User-Agent": "rp-helper"})
out = urllib.request.urlopen(r, timeout=60).read().decode()
print(out)
open(os.path.join(here, "saved.json"), "w").write(out)
