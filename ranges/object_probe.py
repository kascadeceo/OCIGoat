#!/usr/bin/env python3
"""Observe one anonymous read of the standalone OCI synthetic training object."""

import argparse
from datetime import datetime, timezone
import hashlib
import json
import re
import sys
from urllib.error import HTTPError, URLError
from urllib.parse import urlsplit
from urllib.request import HTTPRedirectHandler, Request, build_opener

from ranges.run import RangeError

MARKER = b"OCIGOAT_SYNTHETIC_TRAINING_ONLY"


class NoRedirects(HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


def validate_url(url):
    parsed = urlsplit(url)
    if (parsed.scheme != "https" or parsed.username or parsed.password
            or parsed.port not in (None, 443) or parsed.query or parsed.fragment
            or not re.fullmatch(r"objectstorage\.[a-z0-9-]+\.oraclecloud\.com", parsed.hostname or "")
            or not re.fullmatch(r"/n/[^/]+/b/ocigoat-[a-z0-9-]+-exposure/o/exercise%2[fF]synthetic-record\.txt", parsed.path)):
        raise RangeError("Use the standalone scenario's exact HTTPS anonymous_object_url; PARs, credentials, redirects, and other hosts are not accepted")


def probe(url, mode, opener=None):
    validate_url(url)
    if mode not in ("vulnerable", "secure"):
        raise RangeError("Mode must be vulnerable or secure")
    opener = opener or build_opener(NoRedirects())
    try:
        with opener.open(Request(url, headers={"User-Agent": "OCIGoat-training-probe/1"}), timeout=10) as response:
            status = response.status
            body = response.read(65537)
    except HTTPError as error:
        status = error.code
        body = error.read(65537)
    if len(body) > 65536:
        raise RangeError("Unexpected response size; refusing to treat it as the synthetic object")
    marker_present = MARKER in body
    # A marker from another run, a truncated object, or reflected HTML is not
    # evidence that this run's seeded record was retrieved.
    bucket = urlsplit(url).path.split("/")[4]
    run_id = bucket[len("ocigoat-"):-len("-exposure")]
    expected = (MARKER + b"\nrun_id=" + run_id.encode()
                + b"\nNo customer data. Not a per-team CTF flag.\n")
    object_matches = body == expected
    passed = (status == 200 and object_matches) if mode == "vulnerable" else (status in (403, 404) and not marker_present)
    return {
        "observed_at": datetime.now(timezone.utc).isoformat(), "mode": mode,
        "request_url_sha256": hashlib.sha256(url.encode()).hexdigest(),
        "http_status": status, "training_marker_present": marker_present,
        "synthetic_object_matches": object_matches,
        "body_sha256": hashlib.sha256(body).hexdigest(), "check_passed": passed,
        "claim": "Anonymous object-read observation only; not complete scenario certification.",
    }


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--url", required=True)
    parser.add_argument("--mode", required=True, choices=["vulnerable", "secure"])
    args = parser.parse_args(argv)
    try:
        result = probe(args.url, args.mode)
        print(json.dumps(result, indent=2))
        return 0 if result["check_passed"] else 2
    except (RangeError, URLError, OSError, ValueError) as error:
        print(f"probe: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
