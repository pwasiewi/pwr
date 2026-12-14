# SPDX-License-Identifier: Apache-2.0
"""Standard-library stand-in for the three orjson calls vLLM makes.

dev-python/orjson is masked for removal in ::gentoo (bug 988247); the ebuild
installs this file as vllm/utils/_json_compat.py and rewrites `import orjson`.
"""

import json
from typing import Any

OPT_NON_STR_KEYS = 1
OPT_SERIALIZE_NUMPY = 2


def _default(obj: Any) -> Any:
    # numpy scalars and arrays, without importing numpy here
    for attr in ("tolist", "item"):
        fn = getattr(obj, attr, None)
        if callable(fn):
            return fn()
    raise TypeError(f"Type is not JSON serializable: {type(obj).__name__}")


def _str_keys(obj: Any) -> Any:
    # orjson's OPT_NON_STR_KEYS also accepts keys json.dumps refuses (numpy scalars)
    if isinstance(obj, dict):
        return {
            (k if isinstance(k, (str, int, float, bool)) or k is None else str(_default(k))): _str_keys(v)
            for k, v in obj.items()
        }
    if isinstance(obj, (list, tuple)):
        return [_str_keys(v) for v in obj]
    return obj


def dumps(obj: Any, option: int = 0) -> bytes:
    if option & OPT_NON_STR_KEYS:
        obj = _str_keys(obj)
    default = _default if option & OPT_SERIALIZE_NUMPY else None
    kwargs = {"default": default, "ensure_ascii": False, "separators": (",", ":")}
    try:
        text = json.dumps(obj, allow_nan=False, **kwargs)
    except ValueError:
        # orjson writes NaN and the infinities as null
        plain = json.loads(json.dumps(obj, **kwargs), parse_constant=lambda _name: None)
        text = json.dumps(plain, allow_nan=False, ensure_ascii=False, separators=(",", ":"))
    return text.encode("utf-8")


def loads(data: Any) -> Any:
    return json.loads(data)
