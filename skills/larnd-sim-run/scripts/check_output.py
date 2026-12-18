#!/usr/bin/env python3
"""Check a larnd-sim output HDF5 against the events selected from its input."""

import argparse
import sys

import h5py
import numpy as np

REQUIRED = ("packets", "mc_packets_assn", "segments")


def event_ids(dataset):
    for field in ("event_id", "eventID", "spillID"):
        if field in dataset.dtype.names:
            return field, np.unique(dataset[field])
    raise KeyError(f"no event-ID field in {dataset.name}: {dataset.dtype.names}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output")
    parser.add_argument("input")
    parser.add_argument("events", help='positive integer or "all"')
    args = parser.parse_args()

    failures, warnings = [], []
    with h5py.File(args.input, "r") as fin:
        field, input_ids = event_ids(fin["segments"])
    expected = input_ids if args.events == "all" else input_ids[: int(args.events)]
    if args.events != "all" and len(expected) < int(args.events):
        warnings.append(f"input has only {len(expected)} events, {args.events} requested")

    with h5py.File(args.output, "r") as fout:
        print(f"Output: {args.output}")
        for key in fout.keys():
            print(f"  {key}: {len(fout[key])} entries")
        for key in REQUIRED:
            if key not in fout:
                failures.append(f"missing dataset {key}")
        if "packets" in fout:
            data_packets = int(np.count_nonzero(fout["packets"]["packet_type"] == 0))
            print(f"  data packets: {data_packets}")
            if data_packets == 0:
                failures.append("no data packets (packet_type 0)")
        light = "light_trig" in fout
        print(f"  light simulated: {light}")
        output_ids = event_ids(fout["segments"])[1] if "segments" in fout else np.array([])

    extra = np.setdiff1d(output_ids, expected)
    missing = np.setdiff1d(expected, output_ids)
    print(f"Input event field: {field}")
    print(f"Expected events: {len(expected)} ({expected.min() if len(expected) else '-'}"
          f"..{expected.max() if len(expected) else '-'})")
    print(f"Output events:   {len(output_ids)}")
    if len(extra):
        failures.append(f"output has {len(extra)} events outside the selection: {extra[:10].tolist()}")
    if len(missing):
        warnings.append(f"{len(missing)} selected events absent from output segments "
                        f"(may have no active-volume deposits): {missing[:10].tolist()}")
    if len(output_ids) == 0:
        failures.append("output contains no events")

    for message in warnings:
        print(f"WARN: {message}")
    for message in failures:
        print(f"FAIL: {message}")
    print("Output check:", "FAIL" if failures else "PASS")
    print(f"charge_only={'0' if light else '1'}")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
