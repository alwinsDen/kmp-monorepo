#!/usr/bin/env python3
"""Make an OpenAPI 3.1 spec emit-compilable for kroegerama/openapi-kmp-gen.

kmpgen (<=1.7.0-rc01) generates illegal Kotlin (`data class X()`) for schemas
that end up with zero constructor parameters. This script rewrites the three
shapes that cause it:

  C. propertyless `type: object`
     -> add `additionalProperties: {}` (free-form bucket; generator emits a
        JsonObject typealias, its own documented mapping)

  A. oneOf variants (anyOf+discriminator too) whose ONLY property is the
     wrapper's discriminator (explicit propertyName, else fallback "type")
     -> the generator strips the discriminator property from variants
        (@JsonClassDiscriminator), leaving the variant empty
     -> add `additionalProperties: {}` to the variant (bucket becomes the one
        constructor parameter). Handles inline arms in place and $ref arms
        via a post-pass over components.schemas.

  B. anyOf/allOf wrappers WITHOUT a discriminator (kmpgen "merges" the arms
     into one object). When the merged result would have zero properties:
       - a single non-null arm            -> replace the node with that arm
       - all non-null arms string-typed   -> replace with `type: string`
                                             (null arm -> type: [string, null])
       - otherwise (heterogeneous unions) -> drop the anyOf/allOf key so the
                                             node typelesss -> JsonElement
                                             (runtime-correct "any JSON")

Usage: patch-openapi-empty-objects.py <in.yaml> <out.yaml>
"""
import sys
import copy

import yaml

META_KEYS = ("description", "example", "default", "deprecated", "title")
NULL = "null"


class NoAliasDumper(yaml.SafeDumper):
    def ignore_aliases(self, data):
        return True


def type_list(node):
    t = node.get("type")
    if t is None:
        return []
    return t if isinstance(t, list) else [t]


def is_object(node):
    return "object" in type_list(node)


def props_of(node):
    p = node.get("properties")
    return p if isinstance(p, dict) else {}


def is_null_arm(arm):
    return NULL in type_list(arm)


def is_string_arm(arm, schemas):
    """True if the arm resolves to plain string/enum (or string|null)."""
    if not isinstance(arm, dict):
        return False
    if "$ref" in arm:
        target = resolve_ref(arm["$ref"], schemas)
        return target is not None and is_string_arm(target, schemas)
    if "anyOf" in arm or "oneOf" in arm or "allOf" in arm:
        return False
    if "enum" in arm:
        types = type_list(arm)
        return not types or all(t in ("string", NULL) for t in types)
    types = type_list(arm)
    return bool(types) and all(t in ("string", NULL) for t in types)


def has_real_properties(node, schemas):
    """Would kmpgen's merge produce >=1 property from this arm?"""
    if not isinstance(node, dict):
        return False
    if "$ref" in node:
        target = resolve_ref(node["$ref"], schemas)
        return target is not None and has_real_properties(target, schemas)
    if props_of(node):
        return True
    for key in ("anyOf", "allOf"):
        arms = node.get(key)
        if isinstance(arms, list) and any(
            has_real_properties(a, schemas) for a in arms if isinstance(a, dict)
        ):
            return True
    return False


def resolve_ref(ref, schemas):
    if not isinstance(ref, str):
        return None
    name = ref.rsplit("/", 1)[-1]
    seen = set()
    while name not in seen:
        seen.add(name)
        node = schemas.get(name)
        if node is None:
            return None
        ref = node.get("$ref")
        if not isinstance(ref, str):
            return node
        name = ref.rsplit("/", 1)[-1]
    return None


def wrapper_kind(node):
    """(kind, arms_key, discriminator) for oneOf/anyOf/allOf nodes."""
    if "oneOf" in node:
        disc = node.get("discriminator")
        disc = disc.get("propertyName") if isinstance(disc, dict) else None
        return "sealed", "oneOf", disc or "type"
    if "anyOf" in node:
        disc = node.get("discriminator")
        disc = disc.get("propertyName") if isinstance(disc, dict) else None
        if disc:
            return "sealed", "anyOf", disc
        return "merge", "anyOf", None
    if "allOf" in node:
        return "merge", "allOf", None
    return None, None, None


def fix(node, schemas, named_disc):
    if not isinstance(node, dict):
        return

    kind, key, disc = wrapper_kind(node)

    if kind == "sealed":
        for arm in node[key]:
            if not isinstance(arm, dict):
                continue
            if "$ref" in arm:
                name = arm["$ref"].rsplit("/", 1)[-1]
                named_disc.setdefault(name, set()).add(disc)
                continue
            arm_props = props_of(arm)
            if (
                arm_props
                and all(p == disc for p in arm_props)
                and "additionalProperties" not in arm
            ):
                arm["additionalProperties"] = {}

    elif kind == "merge":
        arms = [a for a in node[key] if isinstance(a, dict)]
        non_null = [a for a in arms if not is_null_arm(a)]
        if arms and not any(has_real_properties(a, schemas) for a in arms):
            meta = {k: v for k, v in node.items() if k in META_KEYS}
            if len(non_null) == 1:
                node.clear()
                node.update(copy.deepcopy(non_null[0]))
                node.update(meta)
                fix(node, schemas, named_disc)
                return
            if non_null and all(is_string_arm(a, schemas) for a in non_null):
                nullable = len(non_null) < len(arms)
                node.clear()
                node["type"] = ["string", NULL] if nullable else "string"
                node.update(meta)
                return
            # heterogeneous union -> typeless (kmpgen emits JsonElement)
            node.pop(key, None)

    elif (
        is_object(node)
        and "$ref" not in node
        and "enum" not in node
        and "additionalProperties" not in node
        and not props_of(node)
        and "oneOf" not in node
        and "anyOf" not in node
        and "allOf" not in node
    ):
        node["additionalProperties"] = {}

    for value in list(node.values()):
        if isinstance(value, (dict, list)):
            fix(value, schemas, named_disc)
    if isinstance(node.get("properties"), dict):
        for value in node["properties"].values():
            if isinstance(value, (dict, list)):
                fix(value, schemas, named_disc)


def main():
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    with open(sys.argv[1]) as f:
        doc = yaml.safe_load(f)

    schemas = doc.get("components", {}).get("schemas", {})
    named_disc = {}
    fix(doc, schemas, named_disc)

    # post-pass: $ref variants whose only properties are the discriminator(s)
    for name, node in schemas.items():
        discs = named_disc.get(name)
        if not discs:
            continue
        node_props = props_of(node)
        if (
            node_props
            and all(p in discs for p in node_props)
            and "additionalProperties" not in node
            and not any(k in node for k in ("oneOf", "anyOf", "allOf"))
        ):
            node["additionalProperties"] = {}

    with open(sys.argv[2], "w") as f:
        yaml.dump(
            doc,
            f,
            Dumper=NoAliasDumper,
            sort_keys=False,
            allow_unicode=True,
            width=120,
        )


if __name__ == "__main__":
    main()
