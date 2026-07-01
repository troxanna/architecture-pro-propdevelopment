#!/usr/bin/env python3

import json
from pathlib import Path

AUDIT_LOG = Path("audit.log")
OUTPUT = Path("audit-extract.json")

suspicious_events = []

def is_suspicious(event: dict) -> bool:
    verb = event.get("verb")
    object_ref = event.get("objectRef") or {}
    resource = object_ref.get("resource")
    subresource = object_ref.get("subresource")
    request_object = event.get("requestObject") or {}

    # 1. Доступ к secrets
    if resource == "secrets" and verb in {"get", "list"}:
        return True

    # 2. kubectl exec
    if resource == "pods" and subresource == "exec" and verb == "create":
        return True

    # 3. Создание privileged pod
    if resource == "pods" and verb == "create":
        spec = request_object.get("spec") or {}
        containers = spec.get("containers") or []
        for container in containers:
            security_context = container.get("securityContext") or {}
            if security_context.get("privileged") is True:
                return True

    # 4. Создание RoleBinding / ClusterRoleBinding
    if resource in {"rolebindings", "clusterrolebindings"} and verb in {"create", "update", "patch"}:
        return True

    # 5. Изменения RBAC-ролей
    if resource in {"roles", "clusterroles"} and verb in {"create", "update", "patch", "delete"}:
        return True

    # 6. Попытка удаления audit-policy.yaml
    request_uri = event.get("requestURI", "")
    if "audit-policy" in request_uri.lower():
        return True

    return False


with AUDIT_LOG.open("r", encoding="utf-8") as file:
    for line in file:
        line = line.strip()
        if not line:
            continue

        try:
            event = json.loads(line)
        except json.JSONDecodeError:
            continue

        if is_suspicious(event):
            suspicious_events.append({
                "timestamp": event.get("requestReceivedTimestamp"),
                "user": event.get("user", {}),
                "verb": event.get("verb"),
                "requestURI": event.get("requestURI"),
                "objectRef": event.get("objectRef"),
                "sourceIPs": event.get("sourceIPs"),
                "userAgent": event.get("userAgent"),
                "responseStatus": event.get("responseStatus"),
                "requestObject": event.get("requestObject"),
            })

with OUTPUT.open("w", encoding="utf-8") as file:
    json.dump(suspicious_events, file, ensure_ascii=False, indent=2)

print(f"Extracted {len(suspicious_events)} suspicious events to {OUTPUT}")