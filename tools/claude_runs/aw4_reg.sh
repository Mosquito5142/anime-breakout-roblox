# aw4_reg.sh <name> <groups...> : one part of the regression, result in awakening_wave3/unit_<name>.txt
o=tools/claude_runs/awakening_wave3/unit_$1.txt; shift
python tools/claude_runs/aw1_unit.py "$@" > $o 2>&1; echo "$*: ok $(grep -c '^ok' $o)"; grep -E "FAIL|script errors" $o | cut -c1-250
