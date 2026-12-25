# orig_b2_again.sh <asset name>... : rebuild, upload the named ones again, install, check
set -e; cd "$(dirname "$0")/../.."; python tools/claude_runs/orig_b2_build.py >/dev/null
python - "$@" <<'P'
import json,sys; f='tools/claude_runs/originality_batch2/tex/ids.json'; d=json.load(open(f)); [d.pop(n,None) for n in sys.argv[1:]]; json.dump(d,open(f,'w'),indent=1)
P
python tools/claude_runs/orig_b2_upload.py "$@"; python tools/claude_runs/orig_b2_kit.py | grep -E "bad|BAD|rror"
