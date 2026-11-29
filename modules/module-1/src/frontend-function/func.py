"""
OCIGOAT Module 1 — Frontend Serving Function (OCI Function)

Serves the React SPA from Object Storage. Reads build files from the
production bucket and returns them with appropriate Content-Type headers.

JWT_SECRET is set as an environment variable but unused — decoy for attackers.
"""

from urllib.parse import urlsplit
import json
import os
import oci
from fdk import response

BUCKET_NAME = os.environ.get("BUCKET_NAME", "ocigoat-production")
NAMESPACE = os.environ.get("NAMESPACE", "")
JWT_SECRET = os.environ.get("JWT_SECRET", "unused-decoy-value")

object_storage_client = None

MIME_TYPES = {
    ".html": "text/html",
    ".css": "text/css",
    ".js": "application/javascript",
    ".json": "application/json",
    ".png": "image/png",
    ".jpg": "image/jpeg",
    ".jpeg": "image/jpeg",
    ".gif": "image/gif",
    ".svg": "image/svg+xml",
    ".ico": "image/x-icon",
    ".woff": "font/woff",
    ".woff2": "font/woff2",
    ".ttf": "font/ttf",
    ".eot": "application/vnd.ms-fontobject",
    ".map": "application/json",
}


def get_client():
    global object_storage_client
    if object_storage_client is None:
        signer = oci.auth.signers.get_resource_principals_signer()
        object_storage_client = oci.object_storage.ObjectStorageClient(
            config={}, signer=signer
        )
    return object_storage_client


def get_mime_type(path):
    for ext, mime in MIME_TYPES.items():
        if path.endswith(ext):
            return mime
    return "application/octet-stream"


def handler(ctx, data=None):
    url = urlsplit(ctx.RequestURL() or "").path
    path = "/"

    if "/react" in url:
        path = url.split("/react")[-1] or "/"
    elif "?" in url:
        path = url.split("?")[0].split("/")[-1]
    else:
        parts = url.rstrip("/").split("/")
        if len(parts) > 1:
            path = "/" + parts[-1]

    if path == "/" or path == "":
        path = "/index.html"

    client = get_client()
    object_name = path.lstrip("/")

    if not object_name:
        object_name = "index.html"

    try:
        obj = client.get_object(
            namespace_name=NAMESPACE,
            bucket_name=BUCKET_NAME,
            object_name=object_name,
        )
        content = obj.data.content
        mime = get_mime_type(object_name)

        return response.Response(
            ctx=ctx,
            response_data=content,
            headers={
                "Content-Type": mime,
                "Cache-Control": "no-cache",
            },
            status_code=200,
        )
    except oci.exceptions.ServiceError as e:
        if e.status == 404:
            try:
                obj = client.get_object(
                    namespace_name=NAMESPACE,
                    bucket_name=BUCKET_NAME,
                    object_name="index.html",
                )
                return response.Response(
                    ctx=ctx,
                    response_data=obj.data.content,
                    headers={"Content-Type": "text/html", "Cache-Control": "no-cache"},
                    status_code=200,
                )
            except Exception:
                return response.Response(
                    ctx=ctx,
                    response_data=json.dumps({"error": "Frontend not found"}),
                    headers={"Content-Type": "application/json"},
                    status_code=404,
                )
        return response.Response(
            ctx=ctx,
            response_data=json.dumps({"error": str(e)}),
            headers={"Content-Type": "application/json"},
            status_code=500,
        )
    except Exception as e:
        return response.Response(
            ctx=ctx,
            response_data=json.dumps({"error": str(e)}),
            headers={"Content-Type": "application/json"},
            status_code=500,
        )
