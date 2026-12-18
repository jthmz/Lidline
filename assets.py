#!/usr/bin/env python3
"""Embed a reviewed, fixed shell program in a launchd plist without shell expansion."""
from pathlib import Path
import plistlib
ROOT = Path(__file__).resolve().parent
def compile_assets():
    power = ROOT / "Power"
    payload = plistlib.dumps(dict(
        Label="app.lidline.power",
        ProgramArguments=["/bin/sh", "-c", (power/"monitor.sh").read_text()],
        KeepAlive=True, RunAtLoad=True, ThrottleInterval=4, ExitTimeOut=9,
        ProcessType="Background")).decode().rstrip()
    install = (power/"install.in").read_text().replace("@@PLIST@@", payload)
    return install, (power/"remove.sh").read_text()
if __name__ == "__main__":
    import base64
    out = ROOT / "build"
    out.mkdir(exist_ok=True)
    with (out/"Assets.swift").open("w",encoding="utf8") as f:
        f.write("import Foundation\n")
        for name, item in zip(["installScript","removeScript","page"],
                              [*compile_assets(), (ROOT/"App/panel.html").read_text(encoding="utf8")]):
            blob = base64.b64encode(item.encode()).decode()
            f.write(f'let {name} = String(decoding: Data(base64Encoded: "{blob}")!, as: UTF8.self)\n')
