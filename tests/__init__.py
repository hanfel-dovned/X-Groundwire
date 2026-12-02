"""Python tests for the xgw tooling.  Run from the repo root: `python3 -m unittest` (or `make test-py`)."""
import os
import sys

_TOOLS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "tools")
if _TOOLS not in sys.path:
    sys.path.insert(0, _TOOLS)
