"""Compare two completed immutable-checkout receipts. Run outside Work."""
import argparse
import json
from pathlib import Path


BASELINE = "51dc9ac9b3cb19076a8f2762dd92012fc38faa53"


def first_difference(left, right, path="days"):
    if type(left) is not type(right):
        return path, left, right
    if isinstance(left, dict):
        for key in sorted(left.keys() | right.keys()):
            if key not in left or key not in right:
                return f"{path}.{key}", left.get(key), right.get(key)
            different = first_difference(left[key], right[key], f"{path}.{key}")
            if different:
                return different
    elif isinstance(left, list):
        if len(left) != len(right):
            return f"{path}.length", len(left), len(right)
        for index, (before, after) in enumerate(zip(left, right)):
            different = first_difference(before, after, f"{path}[{index}]")
            if different:
                return different
    elif left != right:
        return path, left, right
    return None


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("baseline", type=Path)
    parser.add_argument("candidate", type=Path)
    parser.add_argument("--candidate-sha", required=True)
    args = parser.parse_args()
    before = json.loads(args.baseline.read_text(encoding="utf-8"))
    after = json.loads(args.candidate.read_text(encoding="utf-8"))
    if before["sha"] != BASELINE or after["sha"] != args.candidate_sha:
        parser.exit(1, "Checkout identities disagree\n")
    if (before["host"], before["seed"]) != (after["host"], after["seed"]):
        parser.exit(1, "Campaign and seed must match\n")
    if any([row["day"] for row in evidence["days"]] != list(range(1, 8))
           for evidence in (before, after)):
        parser.exit(1, "A full seven-day replay is required\n")
    different = first_difference(before["days"], after["days"])
    if different:
        path, old, new = different
        parser.exit(1, f"{path}\nbaseline={old!r}\ncandidate={new!r}\n")
    print(f"Identical seven-day authority snapshots: {before['host']} seed {before['seed']}")


if __name__ == "__main__":
    main()
