"""Check the example's source or merged manifest before shipping it."""

import plistlib
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

example = Path(__file__).resolve().parents[1] / "packages/tiktok_login/example"
manifest = (Path(sys.argv[1]) if len(sys.argv) > 1 else
            example / "android/app/src/main/AndroidManifest.xml")
root = ET.parse(manifest).getroot()
android = "{http://schemas.android.com/apk/res/android}"
activity, = [a for a in root.findall("application/activity")
             if a.get(android + "name", "").endswith(".MainActivity")]
metadata = {el.get(android + "name"): el.get(android + "value")
            for el in activity.findall("meta-data")}
if metadata.get("flutter_deeplinking_enabled") != "false":
    sys.exit("OAuth App Links must not enter Flutter navigation")
if not any(p.get(android + "name") == "android.permission.INTERNET"
           for p in root.findall("uses-permission")):
    sys.exit("The example backend requires INTERNET in release builds")
if not any(data.get(android + "scheme") == "https" and
           data.get(android + "host") and data.get(android + "path")
           for data in activity.findall("intent-filter/data")):
    sys.exit("Missing HTTPS callback with a fixed host and path")
with (example / "ios/Runner/Info.plist").open("rb") as source:
    if plistlib.load(source).get("FlutterDeepLinkingEnabled") is not False:
        sys.exit("OAuth Universal Links must not enter Flutter navigation")
