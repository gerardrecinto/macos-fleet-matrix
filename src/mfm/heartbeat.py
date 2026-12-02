"""Heartbeat tracking for hosts that stop reporting."""
from __future__ import annotations

from collections.abc import Mapping
from time import time


def hosts_to_remove(
    last_seen: Mapping[str, float | None],
    timeout: float,
    *,
    now: float | None = None,
) -> list[str]:
    """Return hosts whose last heartbeat is missing or older than ``timeout`` seconds.

    ``last_seen`` maps a host ID to its last heartbeat timestamp. A host with no
    heartbeat (``None``) is returned: an unknown host fails closed instead of
    being kept in the fleet forever. Results are sorted for stable callers.

    ``now`` is injectable for tests; it defaults to the current epoch time.
    Raises ``ValueError`` for a non-positive or non-finite timeout.
    """
    if not timeout > 0 or timeout == float("inf"):
        raise ValueError("timeout must be a positive finite number")
    current = time() if now is None else now
    return sorted(
        host
        for host, last in last_seen.items()
        if last is None or current - last > timeout
    )
