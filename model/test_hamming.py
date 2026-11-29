"""Verification suite for the (39,32) SECDED Python golden model."""

import random
from hamming import decode, encode


def main() -> None:
    rng = random.Random(42)

    # 1. Sanity check against Day 3 hand-worked example (0x00000001)
    cw = encode(0x00000001)
    assert cw == 0x4000000007, f"Expected 0x4000000007, got 0x{cw:010x}"
    assert decode(cw) == (1, "ok")
    assert decode(cw ^ (1 << 4)) == (1, "single")  # Flip pos 5

    # 2. No-error test (1,000 random words)
    no_err_total = 1000
    for _ in range(no_err_total):
        d = rng.getrandbits(32)
        dec, st = decode(encode(d))
        assert dec == d and st == "ok"

    # 3. Exhaustive single-bit flips (all 39 positions across 200 words)
    single_words = 200
    single_total = single_words * 39
    for _ in range(single_words):
        d = rng.getrandbits(32)
        w = encode(d)
        for bit in range(39):
            dec, st = decode(w ^ (1 << bit))
            assert dec == d and st == "single"

    # 4. 10,000 random double-bit flips (all must be detected)
    double_total = 10000
    for _ in range(double_total):
        d = rng.getrandbits(32)
        w = encode(d)
        b1, b2 = rng.sample(range(39), 2)
        _, st = decode(w ^ (1 << b1) ^ (1 << b2))
        assert st == "double"

    # 5. 10,000 random triple-bit flips (measure miscorrection rate)
    triple_total = 10000
    miscorrected = 0
    detected_double = 0
    for _ in range(triple_total):
        d = rng.getrandbits(32)
        w = encode(d)
        b1, b2, b3 = rng.sample(range(39), 3)
        _, st = decode(w ^ (1 << b1) ^ (1 << b2) ^ (1 << b3))
        if st == "single":
            miscorrected += 1
        elif st == "double":
            detected_double += 1
        else:
            raise AssertionError("Triple flip unexpectedly reported 'ok'")

    print("ALL TESTS PASSED")
    print(f"No error (0-bit):       {no_err_total}/{no_err_total} ok (100.00%)")
    print(f"Single-bit flips (39):  {single_total}/{single_total} corrected (100.00%)")
    print(f"Double-bit flips:       {double_total}/{double_total} detected (100.00%)")
    print(
        f"Triple-bit flips:       "
        f"{miscorrected}/{triple_total} miscorrected ({miscorrected / triple_total * 100:.2f}%), "
        f"{detected_double}/{triple_total} flagged double ({detected_double / triple_total * 100:.2f}%)"
    )


if __name__ == "__main__":
    main()
