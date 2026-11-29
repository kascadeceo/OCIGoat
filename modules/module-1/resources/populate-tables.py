#!/usr/bin/env python3
"""
OCIGOAT Module 1 — Populate NoSQL Tables with Seed Data

Connects to OCI NoSQL Database and inserts sample blog posts and users.
Supports both instance-principal and API-key authentication.

Usage:
    # With API key (default config from ~/.oci/config):
    python3 populate-tables.py \
        --compartment-id <compartment_ocid> \
        --region us-ashburn-1 \
        --users-table ocigoat_blog_users \
        --posts-table ocigoat_blog_posts

    # With instance principal (run on the compute instance):
    python3 populate-tables.py \
        --auth instance_principal \
        --compartment-id <compartment_ocid> \
        --region us-ashburn-1
"""

import argparse
import hashlib
import json
import os
import sys
import uuid
from datetime import datetime, timezone

try:
    import oci
    from oci.nosql import NosqlClient
    from oci.nosql.models import QueryDetails
except ImportError:
    print("ERROR: oci python SDK is required. Install with: pip install oci")
    sys.exit(1)

USERS_TABLE = "ocigoat_blog_users"
POSTS_TABLE = "ocigoat_blog_posts"
COMPARTMENT_ID = None


def get_client(auth_mode, region, profile="DEFAULT"):
    if auth_mode == "instance_principal":
        signer = oci.auth.signers.InstancePrincipalsSecurityTokenSigner()
        return NosqlClient(config={}, signer=signer)
    else:
        config = oci.config.from_file(profile_name=profile)
        if region:
            config["region"] = region
        return NosqlClient(config)


def hash_password(password):
    import bcrypt
    return bcrypt.hashpw(password.encode(), bcrypt.gensalt(rounds=10)).decode()


def insert_row(client, table_name, compartment_id, row_data):
    from oci.nosql.models import UpdateRowDetails
    details = UpdateRowDetails(
        compartment_id=compartment_id,
        value=row_data,
    )
    try:
        client.update_row(table_name_or_id=table_name, update_row_details=details)
        print(f"  Inserted into {table_name}: {row_data.get('email') or row_data.get('id')}")
    except Exception as e:
        raise RuntimeError(f"Failed inserting into {table_name}") from e


def seed_users(client, compartment_id, table_name):
    print("\n=== Seeding Users ===")

    users = [
        {
            "email": "admin@ocigoat.local",
            "password": hash_password("admin123"),
            "name": "OCIGOAT Admin",
            "id": str(uuid.uuid4()),
            "role": "admin",
            "banned": "false",
        },
        {
            "email": "alice@example.com",
            "password": hash_password("alicepass"),
            "name": "Alice Johnson",
            "id": str(uuid.uuid4()),
            "role": "user",
            "banned": "false",
        },
        {
            "email": "bob@example.com",
            "password": hash_password("bobpass"),
            "name": "Bob Smith",
            "id": str(uuid.uuid4()),
            "role": "user",
            "banned": "false",
        },
        {
            "email": "charlie@example.com",
            "password": hash_password("charliepass"),
            "name": "Charlie Brown",
            "id": str(uuid.uuid4()),
            "role": "user",
            "banned": "true",
        },
        {
            "email": "diana@example.com",
            "password": hash_password("dianapass"),
            "name": "Diana Prince",
            "id": str(uuid.uuid4()),
            "role": "user",
            "banned": "false",
        },
    ]

    for user in users:
        insert_row(client, table_name, compartment_id, user)


def seed_posts(client, compartment_id, table_name):
    print("\n=== Seeding Posts ===")

    now = datetime.now(timezone.utc).isoformat()

    posts = [
        {
            "id": str(uuid.uuid4()),
            "title": "Welcome to OCIGOAT Blog",
            "author": "admin@ocigoat.local",
            "content": "<p>Welcome to the OCIGOAT blog! This is a deliberately vulnerable application for security training.</p><script>alert('XSS in post content!')</script>",
            "status": "published",
            "image": "/react/static/placeholder.png",
            "date": now,
        },
        {
            "id": str(uuid.uuid4()),
            "title": "OCI Functions Best Practices",
            "author": "alice@example.com",
            "content": "<p>When using OCI Functions, always follow the principle of least privilege. Avoid wildcard IAM policies.</p>",
            "status": "published",
            "image": "/react/static/placeholder.png",
            "date": now,
        },
        {
            "id": str(uuid.uuid4()),
            "title": "Understanding OCI IAM",
            "author": "bob@example.com",
            "content": "<p>OCI IAM uses dynamic groups and policies to control access. Dynamic groups match resources (like functions and instances) rather than users.</p>",
            "status": "published",
            "image": "/react/static/placeholder.png",
            "date": now,
        },
        {
            "id": str(uuid.uuid4()),
            "title": "NoSQL Database on OCI",
            "author": "alice@example.com",
            "content": "<p>OCI NoSQL Database provides a fully managed, serverless NoSQL datastore. Tables are defined with DDL statements.</p>",
            "status": "published",
            "image": "/react/static/placeholder.png",
            "date": now,
        },
        {
            "id": str(uuid.uuid4()),
            "title": "Object Storage Security",
            "author": "diana@example.com",
            "content": "<p>Object Storage buckets should never be publicly accessible unless explicitly required. Pre-authenticated requests should have short expiry times.</p>",
            "status": "published",
            "image": "/react/static/placeholder.png",
            "date": now,
        },
        {
            "id": str(uuid.uuid4()),
            "title": "API Gateway Configuration",
            "author": "bob@example.com",
            "content": "<p>Always configure authentication on API Gateway routes. Leaving routes unauthenticated exposes your backend to abuse.</p>",
            "status": "published",
            "image": "/react/static/placeholder.png",
            "date": now,
        },
        {
            "id": str(uuid.uuid4()),
            "title": "Draft: Security Audit Findings",
            "author": "admin@ocigoat.local",
            "content": "<p>DRAFT - Internal security audit findings. Key secrets found in: <img src=x onerror=alert(document.cookie) /> function environment variables, Object Storage buckets, and instance metadata.</p>",
            "status": "draft",
            "image": "/react/static/placeholder.png",
            "date": now,
        },
        {
            "id": str(uuid.uuid4()),
            "title": "Compute Instance Hardening",
            "author": "diana@example.com",
            "content": "<p>Compute instances should restrict SSH access to known IP ranges. Using instance principals with over-privileged policies creates a privilege escalation path.</p>",
            "status": "published",
            "image": "/react/static/placeholder.png",
            "date": now,
        },
    ]

    for post in posts:
        insert_row(client, table_name, compartment_id, post)


def main():
    parser = argparse.ArgumentParser(description="OCIGOAT Module 1 — Seed NoSQL Tables")
    parser.add_argument("--compartment-id", required=True, help="Compartment OCID")
    parser.add_argument("--region", default="us-ashburn-1", help="OCI region")
    parser.add_argument("--auth", choices=["api_key", "instance_principal"], default="api_key")
    parser.add_argument("--profile", default="DEFAULT", help="OCI CLI profile name")
    parser.add_argument("--users-table", default=USERS_TABLE)
    parser.add_argument("--posts-table", default=POSTS_TABLE)
    args = parser.parse_args()

    print(f"OCIGOAT Table Seeder — connecting with {args.auth} auth")
    client = get_client(args.auth, args.region, args.profile)

    seed_users(client, args.compartment_id, args.users_table)
    seed_posts(client, args.compartment_id, args.posts_table)

    print("\n=== Seeding Complete ===")
    print(f"Admin login: admin@ocigoat.local / admin123")
    print(f"Users table: {args.users_table}")
    print(f"Posts table: {args.posts_table}")


if __name__ == "__main__":
    main()
