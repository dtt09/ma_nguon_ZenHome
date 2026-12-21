"""Embed the local enrollment endpoint and its public CA in the USB test build."""
import json
import os
import re
import ssl
from pathlib import Path
from urllib.parse import urlsplit

Import("env")

origin = os.environ["ZENHOME_DEV_ENROLLMENT_ORIGIN"].rstrip("/")
url = urlsplit(origin)
if (url.scheme != "https" or not url.hostname or not url.port or url.username
        or url.password or url.path or url.query or url.fragment):
    raise ValueError("Use an HTTPS origin including its explicit TLS port")

pem = Path(os.environ["ZENHOME_DEV_ENROLLMENT_CA_FILE"]).read_text(encoding="ascii").strip()
if not re.fullmatch(r"-----BEGIN CERTIFICATE-----[A-Za-z0-9+/=\r\n]+-----END CERTIFICATE-----", pem):
    raise ValueError("Expected a single public CA certificate in PEM format")
ssl.PEM_cert_to_DER_cert(pem)

include = Path(env.subst("$BUILD_DIR")) / "enrollment"
include.mkdir(parents=True, exist_ok=True)
header = include / "dev_enrollment_ca.h"
source = (
    "#pragma once\n"
    f"static const char DEV_ENROLLMENT_ORIGIN[] = {json.dumps(origin)};\n"
    f"static const char DEV_ENROLLMENT_CA[] = {json.dumps(pem + chr(10))};\n"
)
if not header.exists() or header.read_text(encoding="ascii") != source:
    header.write_text(source, encoding="ascii")
env.Append(CPPPATH=[str(include)], CPPDEFINES=["ZENHOME_DEV_ENROLLMENT_CA"])
