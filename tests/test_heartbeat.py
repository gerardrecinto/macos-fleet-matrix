import pytest

from mfm.heartbeat import hosts_to_remove


def test_fresh_host_is_kept():
    assert hosts_to_remove({"m1-01": 100.0}, timeout=30, now=120.0) == []


def test_stale_host_is_removed():
    assert hosts_to_remove({"m1-01": 100.0, "m1-02": 80.0}, timeout=30, now=120.0) == ["m1-02"]


def test_host_without_heartbeat_is_removed():
    assert hosts_to_remove({"m1-01": None}, timeout=30, now=120.0) == ["m1-01"]


def test_boundary_is_still_fresh_and_results_are_sorted():
    last_seen = {"m1-03": None, "m1-01": 90.0, "m1-02": 89.9}
    assert hosts_to_remove(last_seen, timeout=30, now=120.0) == ["m1-02", "m1-03"]


@pytest.mark.parametrize("timeout", [0, -1, float("nan"), float("inf")])
def test_timeout_must_be_positive_and_finite(timeout):
    with pytest.raises(ValueError, match="timeout"):
        hosts_to_remove({"m1-01": 100.0}, timeout=timeout, now=120.0)
