# Fetch this app's AdMob app/unit IDs by exact name + platform and pin them
# as defaults in AdConfig, gradle fallback and iOS Release xcconfig.
# CI dart-defines/secrets still override. Logs show only last 4 digits.
import os, json, urllib.request, urllib.parse, collections, pathlib, re, sys
EXACT = os.environ["ADMOB_EXACT_NAME"]
AD_CONFIG = os.environ["AD_CONFIG_PATH"]
data = urllib.parse.urlencode({"client_id": os.environ["ADMOB_CLIENT_ID"],
 "client_secret": os.environ["ADMOB_CLIENT_SECRET"],
 "refresh_token": os.environ["ADMOB_REFRESH_TOKEN"], "grant_type": "refresh_token"}).encode()
tok = json.load(urllib.request.urlopen("https://oauth2.googleapis.com/token", data=data))["access_token"]
def get(path):
    r = urllib.request.Request("https://admob.googleapis.com" + path, headers={"Authorization": "Bearer " + tok})
    return json.load(urllib.request.urlopen(r))
acc = get("/v1/accounts")["account"][0]["name"]
def listall(kind, key):
    out, page = [], ""
    while True:
        q = "?pageSize=1000" + (("&pageToken=" + urllib.parse.quote(page)) if page else "")
        d = get(f"/v1/{acc}/{kind}{q}"); out += d.get(key, []); page = d.get("nextPageToken", "")
        if not page: return out
apps, units = listall("apps", "apps"), listall("adUnits", "adUnits")
byapp = collections.defaultdict(list)
for u in units: byapp[u.get("appId")].append(u)
found = {}
for a in apps:
    man = a.get("manualAppInfo") or {}
    name = (a.get("displayName") or man.get("displayName") or "").strip()
    if name != EXACT: continue
    if a.get("platform") in found: print("AMBIGUOUS", a.get("platform")); sys.exit(1)
    found[a.get("platform")] = a
    print(f"FOUND platform={a.get('platform')} name={name!r} app_tail=...{a.get('appId','')[-4:]} approval={a.get('appApprovalState')}")
if set(found) != {"ANDROID", "IOS"}: print("MISSING", sorted(found)); sys.exit(1)
fmt = {"BANNER":"BANNER","INTERSTITIAL":"INTERSTITIAL","REWARDED":"REWARDED","NATIVE":"NATIVE","APP_OPEN":"APP_OPEN"}
vals = {}
for platform, a in found.items():
    vals[f"ADMOB_APP_ID_{platform}"] = a["appId"]
    seen = {}
    for u in byapp.get(a["appId"], []):
        k = fmt.get(u.get("adFormat"))
        if k:
            if k in seen: print("AMBIGUOUS unit", platform, k); sys.exit(1)
            seen[k] = u["adUnitId"]; vals[f"ADMOB_{k}_{platform}"] = u["adUnitId"]
            if k == "APP_OPEN": vals[f"ADMOB_APPOPEN_{platform}"] = u["adUnitId"]
            print(f"UNIT platform={platform} format={k} tail=...{u['adUnitId'][-4:]}")
    if set(seen) != set(fmt): print("UNITS_INCOMPLETE", platform, sorted(seen)); sys.exit(1)
p = pathlib.Path(AD_CONFIG); t = p.read_text()
def repl(m):
    name = m.group(1)
    return f"String.fromEnvironment('{name}', defaultValue: '{vals[name]}')" if name in vals else m.group(0)
t2 = re.sub(r"String\.fromEnvironment\(\s*'(ADMOB_[A-Z_]+)'\s*(?:,\s*defaultValue:\s*'[^']*')?\s*,?\s*\)", repl, t)
if t2 == t and "defaultValue: 'ca-app-pub-" not in t: print("NO_DART_PIN"); sys.exit(1)
p.write_text(t2)
g = pathlib.Path("android/app/build.gradle.kts"); t = g.read_text()
real = vals["ADMOB_APP_ID_ANDROID"]
if "pinnedAdmobAppId" in t:
    t = re.sub(r'val pinnedAdmobAppId = "[^"]*"', f'val pinnedAdmobAppId = "{real}"', t)
else:
    t = t.replace("val admobAppId: String =", f'val pinnedAdmobAppId = "{real}"\nval admobAppId: String =', 1)
    t = t.replace("if (wantsRelease && !allowTest)", "if (wantsRelease && !allowTest && pinnedAdmobAppId.isEmpty())", 1)
    t = t.replace('"ca-app-pub-3940256099942544~3347511713"',
                  'if (allowTest) "ca-app-pub-3940256099942544~3347511713" else pinnedAdmobAppId', 1)
g.write_text(t)
rel = pathlib.Path("ios/Flutter/Release.xcconfig"); t = rel.read_text()
line = f"ADMOB_APP_ID_IOS={vals['ADMOB_APP_ID_IOS']}"
t = re.sub(r"ADMOB_APP_ID_IOS=.*", line, t) if "ADMOB_APP_ID_IOS=" in t else t.rstrip() + "\n" + line + "\n"
rel.write_text(t)
dbg = pathlib.Path("ios/Flutter/Debug.xcconfig")
if dbg.exists():
    t = dbg.read_text()
    if "ADMOB_APP_ID_IOS=" not in t:
        dbg.write_text(t.rstrip() + "\nADMOB_APP_ID_IOS=ca-app-pub-3940256099942544~1458002511\n")
print("PINNED units=5+5 android_tail=...%s ios_tail=...%s" % (real[-4:], vals["ADMOB_APP_ID_IOS"][-4:]))
