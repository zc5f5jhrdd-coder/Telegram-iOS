#!/usr/bin/env python3
# Re-sign every .mobileprovision in profiles/ with ExpirationDate pushed forward.
# The CMS wrapper is re-produced with the SelfSigned.p12 cert/key already in certs/.

import datetime, plistlib, re, subprocess, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).parent
CERT = ROOT / "certs" / "SelfSigned.p12"
PROFILES = ROOT / "profiles"

PUB = Path("/tmp/fcs_pub.pem")
KEY = Path("/tmp/fcs_key.pem")

def extract_pem():
    subprocess.check_call([
        "openssl", "pkcs12", "-in", str(CERT), "-nokeys", "-clcerts",
        "-passin", "pass:", "-out", str(PUB), "-legacy"
    ])
    subprocess.check_call([
        "openssl", "pkcs12", "-in", str(CERT), "-nocerts", "-nodes",
        "-passin", "pass:", "-out", str(KEY), "-legacy"
    ])

def bump_one(path: Path):
    raw = path.read_bytes()
    m = re.search(rb'<\?xml.*?</plist>', raw, re.DOTALL)
    if not m:
        print(f"  {path.name}: no XML payload found", file=sys.stderr)
        return False
    pl = plistlib.loads(m.group(0))
    old_exp = pl.get("ExpirationDate")
    new_exp = datetime.datetime(2028, 10, 30, 17, 0, 0)
    pl["ExpirationDate"] = new_exp
    pl["CreationDate"]   = datetime.datetime.utcnow().replace(microsecond=0)

    with tempfile.NamedTemporaryFile(suffix=".plist", delete=False) as tf:
        tf.write(plistlib.dumps(pl, fmt=plistlib.FMT_XML))
        plist_path = tf.name

    out_der = path.with_suffix(".new")
    subprocess.check_call([
        "openssl", "smime", "-sign",
        "-in", plist_path,
        "-signer", str(PUB),
        "-inkey", str(KEY),
        "-outform", "DER",
        "-nodetach",
        "-out", str(out_der),
    ])
    out_der.replace(path)
    print(f"  {path.name}: {old_exp} -> {new_exp}")
    return True

def main():
    extract_pem()
    for p in sorted(PROFILES.glob("*.mobileprovision")):
        bump_one(p)

if __name__ == "__main__":
    main()
