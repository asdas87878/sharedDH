"""Pushes only what a new creature needs into the open Studio place (Edit), without Rojo and without touching any other
script: src/shared/Config.luau and the named creatures' data modules (src/shared/Creatures/<Id>.json, made a
ModuleScript that returns the same table Rojo's JSON module would). For agents sharing one Studio (NULLROOM m2).
    python tools/creatures/push_fish.py Id [Id ...]      (--no-config: only the data modules)
"""
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RUN = str(Path.home() / "Projects/studio-runner/studio-run.mjs")


def lua(s):
    eq = "=" * 6
    while f"]{eq}]" in s:
        eq += "="
    return f"[{eq}[" + s + f"]{eq}]"


def run(code):
    path = Path(__import__("tempfile").gettempdir()) / "push_fish.luau"
    path.write_text(code)
    r = subprocess.run(["node", RUN, str(path)], capture_output=True, text=True, timeout=180)
    return (r.stdout + r.stderr).strip(), r.returncode == 0


def main():
    ids = [a for a in sys.argv[1:] if not a.startswith("--")]
    code = 'local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")\nlocal out = {}\n'
    if "--no-config" not in sys.argv:
        src = (ROOT / "src/shared/Config.luau").read_text()
        code += f'do local s = shared:FindFirstChild("Config") local same = s.Source == {lua(src)} if not same then local text = {lua(src)} game:GetService("ScriptEditorService"):UpdateSourceAsync(s, function() return text end) end table.insert(out, "Config " .. (if same then "same" else "pushed")) end\n'
    for i in ids:
        data = (ROOT / f"src/shared/Creatures/{i}.json").read_text()
        source = 'return game:GetService("HttpService"):JSONDecode(' + lua(data) + ")"
        code += (
            f'do local f = shared:FindFirstChild("Creatures") local m = f:FindFirstChild("{i}") if not m then m = Instance.new("ModuleScript") m.Name = "{i}" m.Parent = f end '
            f'local same = m.Source == {lua(source)} if not same then local text = {lua(source)} game:GetService("ScriptEditorService"):UpdateSourceAsync(m, function() return text end) end table.insert(out, "{i} " .. (if same then "same" else "pushed")) end\n'
        )
    code += 'return table.concat(out, ", ")\n'
    text, ok = run(code)
    print(text[-1500:])
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
