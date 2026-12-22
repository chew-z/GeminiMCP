"""Grant the existing Codex workspace-write profile access to ~/Projekty."""
import json
import os
from pathlib import Path
import tempfile
import tomllib

config = Path(os.environ.get("CODEX_HOME") or Path.home() / ".codex") / "config.toml"
root = str(Path.home() / "Projekty")
original = config.read_bytes()
settings = tomllib.loads(original.decode())
if settings.get("default_permissions") != "workspace-write":
    raise SystemExit("Expected workspace-write as default. No changes made.")
profile = settings["permissions"]["workspace-write"]
if profile.get("filesystem", {}).get(root) == "write":
    raise SystemExit("Project writes already enabled.")
if "filesystem" in profile or profile.get("extends") != ":workspace":
    raise SystemExit("Custom filesystem settings found. No changes made.")
updated = original + f'\n[permissions.workspace-write.filesystem]\n{json.dumps(root)} = "write"\n'.encode()
profile["filesystem"] = {root: "write"}
if tomllib.loads(updated.decode()) != settings:
    raise SystemExit("Unexpected config change.")
with tempfile.NamedTemporaryFile(dir=config.parent, prefix="config.backup.", delete=False) as backup:
    backup.write(original)
print("Backup:", backup.name)
with tempfile.NamedTemporaryFile(dir=config.parent, delete=False) as pending:
    pending.write(updated)
if config.read_bytes() != original:
    raise SystemExit("Config changed during update. Stopping.")
os.replace(pending.name, config)
print("Enabled project writes for new sessions:", root)
