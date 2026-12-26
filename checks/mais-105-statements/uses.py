"""For a Lean file, list which declarations use each theorem named in a `#print axioms` line.

Usage: python uses.py FILE.lean [FILE.lean ...]

It reads text only and runs no Lean. Comments are stripped, the file is cut at each declaration,
and names are matched as whole words, so it can report a use that is only a shared name. A theorem
reported as used by nothing really is never named by another declaration in the file.
It also lists every declaration that names both a measure and a causal-model object (for MAIS-O24).
"""
import re
import sys

sys.stdout.reconfigure(encoding="utf8")
DECL = re.compile(
    r"^(?:@\[[^\]]*\]\s*)?(?:(?:noncomputable|private|protected)\s+)*"
    r"(?:def|abbrev|structure|inductive|theorem|lemma|instance)\s+(\S+)", re.M)
MEASURE = re.compile(r"\bvolume\b|∀ᵐ|\bMeasure\b")
MODEL = re.compile(r"\bCBN\b|\bcpt\b|\bDAG\b|\bInMarginClass\b|\bdelta\b|\bwitnessDAG\b|\bchainDAG\b")

for path in sys.argv[1:]:
    text = open(path, encoding="utf8").read()
    text = re.sub(r"/-.*?-/", "", text, flags=re.S)
    text = re.sub(r"--.*", "", text)
    heads = [x.split(".")[-1] for x in re.findall(r"#print axioms (\S+)", text)]
    text = re.sub(r"#print axioms.*", "", text)
    found = list(DECL.finditer(text))
    body = {m[1]: text[m.end():(found[i + 1].start() if i + 1 < len(found) else len(text))]
            for i, m in enumerate(found)}
    words = {n: {w.split(".")[-1] for w in re.findall(r"[\w'₀-₉.]+", b)} for n, b in body.items()}
    print(f"## {path.replace(chr(92), '/').split('/')[-1]}: {len(body)} declarations")
    for h in heads:
        users = [n for n in words if n != h and h in words[n]]
        print(f"  {h}: {', '.join(users) or 'used by nothing'}")
    both = [n for n, b in body.items() if MEASURE.search(b) and MODEL.search(b)]
    print("  names both a measure and a model:", ", ".join(both) or "none")
