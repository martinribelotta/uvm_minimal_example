"""
cocotb configuration file (cocotbfile.py)

This file provides additional configuration for the cocotb simulation.
It is loaded automatically when running cocotb-run.
"""

import os
from pathlib import Path

# Get the directory where this script is located
SCRIPT_DIR = Path(__file__).parent.absolute()
RTL_DIR = SCRIPT_DIR / "rtl"
TB_DIR = SCRIPT_DIR / "tb"

# Configure simulator and paths
os.environ.setdefault("SIM", "icarus")
os.environ.setdefault("TOPLEVEL_LANG", "verilog")
os.environ.setdefault("TOPLEVEL", "tb_top")

# Set verbosity (cocotb logging)
# Options: DEBUG, INFO, WARNING, ERROR, CRITICAL
os.environ.setdefault("LOGLEVEL", "INFO")

# Additional simulator flags (optional)
# os.environ["EXTRA_ARGS"] = "-g2009"  # For Icarus Verilog

# Print configuration summary
if __name__ == "__main__":
    print("=" * 70)
    print("cocotb Configuration")
    print("=" * 70)
    print(f"Script directory: {SCRIPT_DIR}")
    print(f"RTL directory:    {RTL_DIR}")
    print(f"TB directory:     {TB_DIR}")
    print(f"Simulator:        {os.environ.get('SIM', 'not set')}")
    print(f"Top module:       {os.environ.get('TOPLEVEL', 'not set')}")
    print("=" * 70)
