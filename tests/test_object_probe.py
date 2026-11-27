import io
import unittest
from unittest.mock import MagicMock, Mock
from urllib.error import HTTPError, URLError

from ranges.object_probe import MARKER, probe, validate_url
from ranges.run import RangeError

URL = "https://objectstorage.us-ashburn-1.oraclecloud.com/n/synthetic/b/ocigoat-test-one-exposure/o/exercise%2Fsynthetic-record.txt"


OBJECT = MARKER + b"\nrun_id=test-one\nNo customer data. Not a per-team CTF flag.\n"


class ProbeTests(unittest.TestCase):
    def response(self, status, body):
        opener = MagicMock()
        response = opener.open.return_value.__enter__.return_value
        response.status = status
        response.read.return_value = body
        return opener

    def test_vulnerable_requires_marker(self):
        self.assertTrue(probe(URL, "vulnerable", self.response(200, OBJECT))["check_passed"])
        self.assertFalse(probe(URL, "vulnerable", self.response(200, b"generic page"))["check_passed"])

    def test_marker_alone_wrong_run_and_wrapped_content_are_not_proof(self):
        for body in (MARKER, OBJECT.replace(b"test-one", b"other-run"),
                     b"<html>" + OBJECT + b"</html>", OBJECT[:-1]):
            with self.subTest(body=body):
                self.assertFalse(probe(URL, "vulnerable", self.response(200, body))["check_passed"])

    def test_secure_requires_denial_and_marker_absence(self):
        opener = Mock()
        opener.open.side_effect = HTTPError(URL, 404, "NotFound", {}, io.BytesIO(b"NotFound"))
        self.assertTrue(probe(URL, "secure", opener)["check_passed"])
        self.assertFalse(probe(URL, "secure", self.response(200, OBJECT))["check_passed"])

    def test_network_failure_is_not_secure_success(self):
        opener = Mock()
        opener.open.side_effect = URLError("unreachable")
        with self.assertRaises(URLError):
            probe(URL, "secure", opener)

    def test_redirect_is_not_secure_success(self):
        opener = Mock()
        opener.open.side_effect = HTTPError(URL, 302, "redirect", {}, io.BytesIO(b""))
        self.assertFalse(probe(URL, "secure", opener)["check_passed"])

    def test_no_signed_urls_other_hosts_or_other_resources(self):
        for url in (URL + "?token=synthetic", URL.replace("oraclecloud.com", "example.com"),
                    URL.replace("/b/ocigoat-", "/b/customer-"), URL.replace("https:", "http:")):
            with self.subTest(url=url), self.assertRaises(RangeError):
                validate_url(url)

    def test_result_does_not_disclose_body_or_resource_url(self):
        result = probe(URL, "vulnerable", self.response(200, OBJECT))
        self.assertNotIn(URL, str(result))
        self.assertNotIn(MARKER.decode(), str(result))


if __name__ == "__main__":
    unittest.main()
