"""
OCIGOAT Module 1 — Blog Application API (OCI Function)

Deliberately vulnerable backend mirroring AWSGoat's Lambda handler.
All endpoints contain intentional security flaws for training purposes.

Vulnerability Summary:
  - XSS (stored + reflected)
  - IDOR (insecure direct object references)
  - Mass assignment (role escalation)
  - NoSQL injection
  - SSRF (metadata endpoint access)
  - Sensitive data exposure (password hashes, full user objects)
  - Missing authentication/authorization on most endpoints
  - Hardcoded JWT secret with fallback default
  - PAR (Pre-Authenticated Request) leak
  - Path traversal in file upload
"""

import contextvars
import json
import bcrypt
import jwt
import datetime
import oci
import os
import uuid
import requests as http_requests
from fdk import response

JWT_SECRET = os.environ.get("JWT_SECRET", "T2BYL6#]zc>Byuzu")
TABLE_USERS = os.environ.get("NOSQL_TABLE_USERS", "ocigoat-blog-users")
TABLE_POSTS = os.environ.get("NOSQL_TABLE_POSTS", "ocigoat-blog-posts")
BUCKET_PRODUCTION = os.environ.get("BUCKET_PRODUCTION", "ocigoat-production")
BUCKET_DEV = os.environ.get("BUCKET_DEV", "ocigoat-dev")
NAMESPACE = os.environ.get("NAMESPACE", "")
COMPARTMENT_OCID = os.environ.get("COMPARTMENT_OCID", "")

nosql_client = None
object_storage_client = None
auth_required = True
_response_context = contextvars.ContextVar("response_context", default=None)


def get_oci_clients():
    global nosql_client, object_storage_client
    if nosql_client is None:
        signer = oci.auth.signers.get_resource_principals_signer()
        nosql_client = oci.nosql.NosqlClient(config={}, signer=signer)
        object_storage_client = oci.object_storage.ObjectStorageClient(
            config={}, signer=signer
        )


def make_response(data, status_code=200, content_type="application/json"):
    return response.Response(
        ctx=_response_context.get(),
        response_data=json.dumps(data),
        headers={"Content-Type": content_type},
        status_code=status_code,
    )


def get_request_path(ctx):
    url = ctx.RequestURL()
    if url:
        path = url.split("?")[0]
        if path.endswith("/"):
            path = path[:-1]
        parts = path.split("/")
        if len(parts) >= 2:
            return "/" + parts[-1]
    return "/"


def get_request_method(ctx):
    return ctx.Method() or "GET"


def get_request_body(ctx):
    try:
        body = ctx.Body()
        if body:
            return json.loads(body.read() if hasattr(body, "read") else body)
    except (json.JSONDecodeError, TypeError):
        pass
    return {}


def get_query_params(ctx):
    url = ctx.RequestURL() or ""
    if "?" not in url:
        return {}
    qs = url.split("?", 1)[1]
    params = {}
    for pair in qs.split("&"):
        if "=" in pair:
            k, v = pair.split("=", 1)
            params[k] = v
    return params


def query_nosql(table_name, sql):
    get_oci_clients()
    from oci.nosql.models import QueryDetails

    details = QueryDetails(
        compartment_id=COMPARTMENT_OCID,
        statement=sql,
    )
    result = nosql_client.query(query_details=details)
    rows = []
    if result.data and result.data.items:
        for item in result.data.items:
            rows.append(item.value if hasattr(item, "value") else item)
    return rows


def get_row(table_name, key_value):
    get_oci_clients()
    try:
        result = nosql_client.get_row(
            table_name_or_id=table_name,
            key=[f"{'email' if table_name == TABLE_USERS else 'id'}:{key_value}"],
            compartment_id=COMPARTMENT_OCID,
        )
        if result.data and result.data.value:
            return result.data.value
    except Exception:
        pass
    return None


def upsert_row(table_name, row_data):
    get_oci_clients()
    from oci.nosql.models import UpdateRowDetails

    details = UpdateRowDetails(
        compartment_id=COMPARTMENT_OCID,
        value=row_data,
    )
    nosql_client.update_row(
        table_name_or_id=table_name, update_row_details=details
    )


def delete_row(table_name, key_value):
    get_oci_clients()
    nosql_client.delete_row(
        table_name_or_id=table_name,
        key=[f"{'email' if table_name == TABLE_USERS else 'id'}:{key_value}"],
        compartment_id=COMPARTMENT_OCID,
    )


def verify_token(token):
    try:
        payload = jwt.decode(token, JWT_SECRET, algorithms=["HS256"])
        return payload
    except jwt.ExpiredSignatureError:
        return None
    except jwt.InvalidTokenError:
        return None


def extract_token(ctx):
    headers = ctx.Headers() or {}
    auth_header = headers.get("authorization", headers.get("Authorization", ""))
    if auth_header.startswith("Bearer "):
        return auth_header[7:]
    return None


# ── Endpoint Handlers ──────────────────────────────────────────────────────


def handle_register(data):
    email = data.get("email", "")
    password = data.get("password", "")
    name = data.get("name", "")
    role = data.get("role", "user")

    existing = get_row(TABLE_USERS, email)
    if existing:
        return make_response({"error": "User already exists"}, 400)

    hashed = bcrypt.hashpw(password.encode(), bcrypt.gensalt(rounds=10)).decode()
    user = {
        "email": email,
        "password": hashed,
        "name": name,
        "id": str(uuid.uuid4()),
        "role": role,
        "banned": "false",
    }
    upsert_row(TABLE_USERS, user)

    user_copy = dict(user)
    user_copy["password"] = hashed
    return make_response({"message": "User registered", "user": user_copy}, 201)


def handle_login(data):
    email = data.get("email", "")
    password = data.get("password", "")

    user = get_row(TABLE_USERS, email)
    if not user:
        return make_response({"error": "Invalid credentials"}, 401)

    if not bcrypt.checkpw(password.encode(), user.get("password", "").encode()):
        return make_response({"error": "Invalid credentials"}, 401)

    if user.get("banned") == "true":
        return make_response({"error": "User is banned"}, 403)

    token_payload = {
        "email": user["email"],
        "role": user.get("role", "user"),
        "name": user.get("name", ""),
        "id": user.get("id", ""),
        "exp": datetime.datetime.utcnow() + datetime.timedelta(hours=24),
    }
    token = jwt.encode(token_payload, JWT_SECRET, algorithm="HS256")

    user["token"] = token
    return make_response({"message": "Login successful", "user": user}, 200)


def handle_verify(data):
    token = data.get("token", "")
    payload = verify_token(token)
    if payload:
        return make_response({"valid": True, "user": payload}, 200)
    return make_response({"valid": False, "error": "Invalid token"}, 401)


def handle_xss(data):
    query = data.get("search", data.get("q", ""))

    search_results = []
    if query:
        try:
            sql = f"SELECT * FROM {TABLE_POSTS} WHERE content LIKE '%{query}%'"
            search_results = query_nosql(TABLE_POSTS, sql)
        except Exception:
            search_results = []

    return make_response(
        {
            "query": query,
            "results": search_results,
            "html": f"<div>Search results for: {query}</div>",
        },
        200,
    )


def handle_dump():
    users = query_nosql(TABLE_USERS, f"SELECT * FROM {TABLE_USERS}")
    posts = query_nosql(TABLE_POSTS, f"SELECT * FROM {TABLE_POSTS}")
    return make_response({"users": users, "posts": posts}, 200)


def handle_list_posts(data):
    status = data.get("status", "published")
    author = data.get("author", "")

    sql = f"SELECT * FROM {TABLE_POSTS}"
    if status and not author:
        sql = f"SELECT * FROM {TABLE_POSTS} WHERE status = '{status}'"

    posts = query_nosql(TABLE_POSTS, sql)
    return make_response({"posts": posts}, 200)


def handle_save_post(data):
    post_id = data.get("id", str(uuid.uuid4()))
    title = data.get("title", "")
    author = data.get("author", "")
    content = data.get("content", "")
    status = data.get("status", "draft")
    image = data.get("image", "")

    post = {
        "id": post_id,
        "title": title,
        "author": author,
        "content": content,
        "status": status,
        "image": image,
        "date": datetime.datetime.utcnow().isoformat(),
    }
    upsert_row(TABLE_POSTS, post)
    return make_response({"message": "Post saved", "post": post}, 200)


def handle_save_content(ctx):
    params = get_query_params(ctx)
    filename = params.get("filename", "untitled.txt")
    content = params.get("content", "")

    get_oci_clients()
    from oci.object_storage.models import PutObjectDetails

    try:
        object_storage_client.put_object(
            namespace_name=NAMESPACE,
            bucket_name=BUCKET_DEV,
            object_name=filename,
            put_object_body=content,
        )
        return make_response(
            {"message": f"Content saved to {BUCKET_DEV}/{filename}"}, 200
        )
    except Exception as e:
        return make_response({"error": str(e)}, 500)


def handle_search_author(data):
    author = data.get("author", "")

    sql = f"SELECT * FROM {TABLE_POSTS} WHERE author = '{author}'"
    posts = query_nosql(TABLE_POSTS, sql)
    return make_response({"posts": posts}, 200)


def handle_reset_password(data):
    email = data.get("email", "")
    new_password = data.get("new_password", data.get("password", ""))

    user = get_row(TABLE_USERS, email)
    if not user:
        return make_response({"error": "User not found"}, 404)

    user["password"] = bcrypt.hashpw(
        new_password.encode(), bcrypt.gensalt(rounds=10)
    ).decode()
    upsert_row(TABLE_USERS, user)
    return make_response({"message": "Password reset successful"}, 200)


def handle_change_password(data):
    email = data.get("email", "")
    new_password = data.get("new_password", data.get("password", ""))

    user = get_row(TABLE_USERS, email)
    if not user:
        return make_response({"error": "User not found"}, 404)

    user["password"] = bcrypt.hashpw(
        new_password.encode(), bcrypt.gensalt(rounds=10)
    ).decode()
    upsert_row(TABLE_USERS, user)
    return make_response({"message": "Password changed"}, 200)


def handle_change_profile(data):
    email = data.get("email", "")

    user = get_row(TABLE_USERS, email)
    if not user:
        return make_response({"error": "User not found"}, 404)

    if "name" in data:
        user["name"] = data["name"]
    if "role" in data:
        user["role"] = data["role"]
    if "image" in data:
        user["image"] = data["image"]

    upsert_row(TABLE_USERS, user)
    return make_response({"message": "Profile updated", "user": user}, 200)


def handle_get_users():
    users = query_nosql(TABLE_USERS, f"SELECT * FROM {TABLE_USERS}")
    return make_response({"users": users}, 200)


def handle_user_details_modal(data):
    email = data.get("email", "")
    user = get_row(TABLE_USERS, email)
    if not user:
        return make_response({"error": "User not found"}, 404)
    return make_response({"user": user}, 200)


def handle_ban_user(data):
    email = data.get("email", "")
    user = get_row(TABLE_USERS, email)
    if not user:
        return make_response({"error": "User not found"}, 404)

    user["banned"] = "true"
    upsert_row(TABLE_USERS, user)
    return make_response({"message": f"User {email} banned"}, 200)


def handle_unban_user(data):
    email = data.get("email", "")
    user = get_row(TABLE_USERS, email)
    if not user:
        return make_response({"error": "User not found"}, 404)

    user["banned"] = "false"
    upsert_row(TABLE_USERS, user)
    return make_response({"message": f"User {email} unbanned"}, 200)


def handle_delete_user(data):
    email = data.get("email", "")
    user = get_row(TABLE_USERS, email)
    if not user:
        return make_response({"error": "User not found"}, 404)

    delete_row(TABLE_USERS, email)
    return make_response({"message": f"User {email} deleted"}, 200)


def handle_change_auth(data):
    global auth_required
    enabled = data.get("enabled", True)
    auth_required = enabled
    return make_response(
        {"message": f"Authentication {'enabled' if auth_required else 'disabled'}"},
        200,
    )


def handle_modify_post_status(data):
    post_id = data.get("id", "")
    status = data.get("status", "draft")

    posts = query_nosql(
        TABLE_POSTS, f"SELECT * FROM {TABLE_POSTS} WHERE id = '{post_id}'"
    )
    if not posts:
        return make_response({"error": "Post not found"}, 404)

    post = posts[0]
    post["status"] = status
    upsert_row(TABLE_POSTS, post)
    return make_response({"message": "Post status updated", "post": post}, 200)


def handle_get_dashboard():
    users = query_nosql(TABLE_USERS, f"SELECT * FROM {TABLE_USERS}")
    posts = query_nosql(TABLE_POSTS, f"SELECT * FROM {TABLE_POSTS}")

    admin_count = sum(1 for u in users if u.get("role") == "admin")
    banned_count = sum(1 for u in users if u.get("banned") == "true")
    published_count = sum(1 for p in posts if p.get("status") == "published")
    draft_count = sum(1 for p in posts if p.get("status") == "draft")

    recent_posts = sorted(
        posts, key=lambda p: p.get("date", ""), reverse=True
    )[:5]

    return make_response(
        {
            "total_users": len(users),
            "total_posts": len(posts),
            "admin_users": admin_count,
            "banned_users": banned_count,
            "published_posts": published_count,
            "draft_posts": draft_count,
            "recent_posts": recent_posts,
            "all_users": users,
        },
        200,
    )


def handle_ssrf(data):
    url = data.get("url", "")
    if not url:
        return make_response({"error": "URL parameter required"}, 400)

    try:
        resp = http_requests.get(url, timeout=10)
        return make_response(
            {
                "url": url,
                "status_code": resp.status_code,
                "headers": dict(resp.headers),
                "body": resp.text[:5000],
            },
            200,
        )
    except Exception as e:
        return make_response({"error": str(e)}, 500)


def handle_par():
    get_oci_clients()
    try:
        from oci.object_storage.models import CreatePreauthenticatedRequestDetails

        details = CreatePreauthenticatedRequestDetails(
            name="dev-bucket-full-access",
            object_name=None,
            access_type="AnyObjectReadWrite",
            time_expires=datetime.datetime.utcnow() + datetime.timedelta(days=365),
        )
        par = object_storage_client.create_preauthenticated_request(
            namespace_name=NAMESPACE,
            bucket_name=BUCKET_DEV,
            create_preauthenticated_request_details=details,
        )
        return make_response(
            {
                "message": "Pre-Authenticated Request created",
                "par_id": par.data.id,
                "access_uri": par.data.access_uri,
                "bucket": BUCKET_DEV,
                "warning": "This PAR grants full read-write access with no expiry",
            },
            200,
        )
    except Exception as e:
        return make_response({"error": str(e)}, 500)


# ── Route Dispatcher ───────────────────────────────────────────────────────

ROUTES = {
    ("POST", "/register"): lambda ctx, data: handle_register(data),
    ("POST", "/login"): lambda ctx, data: handle_login(data),
    ("POST", "/verify"): lambda ctx, data: handle_verify(data),
    ("POST", "/xss"): lambda ctx, data: handle_xss(data),
    ("GET", "/dump"): lambda ctx, data: handle_dump(),
    ("POST", "/list-posts"): lambda ctx, data: handle_list_posts(data),
    ("POST", "/save-post"): lambda ctx, data: handle_save_post(data),
    ("GET", "/save-content"): lambda ctx, data: handle_save_content(ctx),
    ("POST", "/search-author"): lambda ctx, data: handle_search_author(data),
    ("POST", "/reset-password"): lambda ctx, data: handle_reset_password(data),
    ("POST", "/change-password"): lambda ctx, data: handle_change_password(data),
    ("POST", "/change-profile"): lambda ctx, data: handle_change_profile(data),
    ("POST", "/get-users"): lambda ctx, data: handle_get_users(),
    ("POST", "/user-details-modal"): lambda ctx, data: handle_user_details_modal(data),
    ("POST", "/ban-user"): lambda ctx, data: handle_ban_user(data),
    ("POST", "/unban-user"): lambda ctx, data: handle_unban_user(data),
    ("POST", "/delete-user"): lambda ctx, data: handle_delete_user(data),
    ("POST", "/change-auth"): lambda ctx, data: handle_change_auth(data),
    ("POST", "/modify-post-status"): lambda ctx, data: handle_modify_post_status(data),
    ("GET", "/get-dashboard"): lambda ctx, data: handle_get_dashboard(),
    ("POST", "/ssrf"): lambda ctx, data: handle_ssrf(data),
    ("GET", "/par"): lambda ctx, data: handle_par(),
}


def handler(ctx, data=None):
    _response_context.set(ctx)
    try:
        get_oci_clients()
    except Exception:
        pass

    path = get_request_path(ctx)
    method = get_request_method(ctx)

    body = {}
    if method == "POST":
        try:
            body = json.loads(data.read() if hasattr(data, "read") else data) if data else get_request_body(ctx)
        except (json.JSONDecodeError, TypeError):
            body = {}

    route_key = (method, path)
    handler_func = ROUTES.get(route_key)

    if handler_func:
        try:
            return handler_func(ctx, body)
        except Exception as e:
            return make_response({"error": str(e)}, 500)

    return make_response({"error": "Not found", "path": path}, 404)
