"""Builds Murlocal-<version>.zip and uploads it to CurseForge.

  python3 tools/publish.py --check            build and check only, nothing is sent
  python3 tools/publish.py --type beta        build and upload (needs CF_API_KEY and CF_PROJECT_ID in the environment)
"""
import argparse, json, os, re, sys, urllib.error, urllib.request, uuid, zipfile

FOREVER = 88568  # CurseForge version type "WoW Forever"
BASE = os.environ.get("CF_BASE", "https://wow.curseforge.com")


def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


def info():
    toc = read("Murlocal/Murlocal.toc")
    version = re.search(r"## Version: (\S+)", toc).group(1)
    interface = re.search(r"## Interface: (\d+)", toc).group(1)
    if 'G.VERSION = "%s"' % version not in read("Murlocal/Core.lua"):
        sys.exit("Version in Murlocal.toc and Core.lua differ")
    first = re.search(r'G\.CHANGES = \{\s*\{ "([^"]+)",.*?en = \{(.*?)\} \}', read("Murlocal/Changes.lua"), re.S)
    if not first or first.group(1) != version:
        sys.exit("Changes.lua has no entry for " + version)
    lines = re.findall(r'"((?:[^"\\]|\\.)*)"', first.group(2))
    return version, interface, "\n".join("- " + x.replace('\\"', '"') for x in lines)


def build(version):
    for line in read("Murlocal/Murlocal.toc").splitlines():
        line = line.strip()
        if line and not line.startswith("#") and not os.path.exists(os.path.join("Murlocal", line.replace("\\", "/"))):
            sys.exit("Missing file: " + line)
    name = "Murlocal-%s.zip" % version
    with zipfile.ZipFile(name, "w", zipfile.ZIP_DEFLATED) as z:
        for root, dirs, files in os.walk("Murlocal"):
            dirs.sort()
            for f in sorted(files):
                z.write(os.path.join(root, f))
    return name


def call(path, token, data=None, kind=None):
    req = urllib.request.Request(BASE + path, data=data, headers={"X-Api-Token": token, "User-Agent": "Murlocal-publish"})
    if kind:
        req.add_header("Content-Type", kind)
    try:
        with urllib.request.urlopen(req, timeout=120) as r:
            return json.loads(r.read().decode("utf-8"))
    except urllib.error.HTTPError as e:
        sys.exit("CurseForge answered %s: %s" % (e.code, e.read().decode("utf-8", "replace")[:500]))


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--check", action="store_true")
    p.add_argument("--type", choices=("alpha", "beta", "release"), default="beta")
    p.add_argument("--expect", help="version the tag names, must match the addon")
    a = p.parse_args()
    version, interface, changes = info()
    if a.expect and a.expect != version:
        sys.exit("Tag says %s, the addon says %s" % (a.expect, version))
    name = build(version)
    print("%s, interface %s, %s\n%s" % (name, interface, a.type, changes))
    with open("notes.md", "w", encoding="utf-8") as f:
        f.write(changes + "\n")
    if a.check:
        return
    token, project = os.environ.get("CF_API_KEY", ""), os.environ.get("CF_PROJECT_ID", "")
    if not token or not project.isdigit():
        sys.exit("CF_API_KEY (secret) or CF_PROJECT_ID (variable) is missing")
    patch = "%d.%d.%d" % (int(interface) // 10000, int(interface) // 100 % 100, int(interface) % 100)
    ids = [v["id"] for v in call("/api/game/versions", token) if v.get("gameVersionTypeID") == FOREVER and v.get("name") == patch]
    if not ids:
        sys.exit("CurseForge has no WoW Forever version " + patch)
    meta = {"changelog": changes, "changelogType": "markdown", "displayName": "Murlocal " + version, "gameVersions": ids, "releaseType": a.type}
    mark = uuid.uuid4().hex
    with open(name, "rb") as f:
        body = b"".join([
            ("--%s\r\nContent-Disposition: form-data; name=\"metadata\"\r\n\r\n%s\r\n" % (mark, json.dumps(meta))).encode("utf-8"),
            ("--%s\r\nContent-Disposition: form-data; name=\"file\"; filename=\"%s\"\r\nContent-Type: application/zip\r\n\r\n" % (mark, name)).encode("utf-8"),
            f.read(), ("\r\n--%s--\r\n" % mark).encode("utf-8")])
    print("Uploaded, file id", call("/api/projects/%s/upload-file" % project, token, body, "multipart/form-data; boundary=" + mark).get("id"))


main()
