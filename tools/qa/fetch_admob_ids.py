#!/usr/bin/env python3
"""Fetch this app's real AdMob app/unit IDs by exact name + platform.

Writes them to $GITHUB_ENV (masked) for the build step. Never prints a
full ID: only platform, format and the last 4 digits. Fails closed if
the exact-name app is missing/duplicated or any of the 5 formats is
absent, so a release build can never fall back to test IDs silently.
"""
import collections, json, os, sys, urllib.parse, urllib.request

APP_NAME = "attendance"
FORMATS = {
    "BANNER": "BANNER",
    "INTERSTITIAL": "INTERSTITIAL",
    "REWARDED": "REWARDED",
    "NATIVE": "NATIVE",
    "APP_OPEN": "APPOPEN",
}

def main():
    data = urllib.parse.urlencode({
        "client_id": os.environ["ADMOB_CLIENT_ID"],
        "client_secret": os.environ["ADMOB_CLIENT_SECRET"],
        "refresh_token": os.environ["ADMOB_REFRESH_TOKEN"],
        "grant_type": "refresh_token",
    }).encode()
    tok = json.load(urllib.request.urlopen(
        "https://oauth2.googleapis.com/token", data=data))["access_token"]

    def get(path):
        r = urllib.request.Request(
            "https://admob.googleapis.com" + path,
            headers={"Authorization": "Bearer " + tok})
        return json.load(urllib.request.urlopen(r))

    acc = get("/v1/accounts")["account"][0]["name"]

    def listall(kind, key):
        out, page = [], ""
        while True:
            q = "?pageSize=1000" + (
                "&pageToken=" + urllib.parse.quote(page) if page else "")
            d = get(f"/v1/{acc}/{kind}{q}")
            out += d.get(key, [])
            page = d.get("nextPageToken", "")
            if not page:
                return out

    apps = listall("apps", "apps")
    units = listall("adUnits", "adUnits")
    byapp = collections.defaultdict(list)
    for u in units:
        byapp[u.get("appId")].append(u)

    def name_of(a):
        man = a.get("manualAppInfo") or {}
        lnk = a.get("linkedAppInfo") or {}
        return a.get("displayName") or man.get("displayName") or lnk.get("displayName") or ""

    env_lines = []
    for platform in ("ANDROID", "IOS"):
        matches = [a for a in apps
                   if a.get("platform") == platform and name_of(a) == APP_NAME]
        if len(matches) != 1:
            print(f"::error::AdMob {platform}: {len(matches)} apps named "
                  f"{APP_NAME!r} exactly, expected 1")
            return 1
        app = matches[0]
        app_id = app["appId"]
        print(f"::add-mask::{app_id}")
        env_lines.append(f"ADMOB_APP_ID_{platform}={app_id}")
        print(f"AdMob {platform} app tail=...{app_id[-4:]} "
              f"approval={app.get('appApprovalState')}")
        found = {}
        for u in byapp.get(app_id, []):
            fmt = u.get("adFormat")
            if fmt in FORMATS:
                if fmt in found:
                    print(f"::error::AdMob {platform}: duplicate {fmt} unit")
                    return 1
                found[fmt] = u["adUnitId"]
        missing = [f for f in FORMATS if f not in found]
        if missing:
            print(f"::error::AdMob {platform}: missing formats {missing}")
            return 1
        for fmt, suffix in FORMATS.items():
            uid = found[fmt]
            print(f"::add-mask::{uid}")
            env_lines.append(f"ADMOB_{suffix}_{platform}={uid}")
            print(f"AdMob {platform} {fmt} unit tail=...{uid[-4:]}")
    env_file = os.environ.get("GITHUB_ENV")
    if env_file:
        with open(env_file, "a") as f:
            f.write("\n".join(env_lines) + "\n")
    print("AdMob IDs pinned for ANDROID+IOS, 5 formats each (masked).")
    return 0

if __name__ == "__main__":
    sys.exit(main())
