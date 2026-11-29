# Module 1: Object Storage PAR Exposure

This module creates a deliberately exposed OCI Object Storage pre-authenticated request (PAR). The learner objective is to discover that the leaked PAR URL grants access to lab objects without requiring OCI credentials.

## Vulnerability

The lab creates a bucket containing harmless training data and a PAR with broad read scope. In real environments, this often appears as a leaked URL in logs, source code, tickets, chat messages, or client-side application bundles.

## Resources

- Object Storage bucket
- Two lab objects
- One pre-authenticated request

## Learner Goal

Use the leaked PAR URL to retrieve the exposed lab object and identify the sensitive clue.

## Defender Goal

Replace broad/long-lived PAR access with least-privilege access, short expiration, sanitized object placement, and audit review.
