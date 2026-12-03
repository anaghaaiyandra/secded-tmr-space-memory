import random

PARITY_POSITIONS = {1, 2, 4, 8, 16, 32}
DATA_POSITIONS = [pos for pos in range(1, 39) if pos not in PARITY_POSITIONS]


def encode_39_32(data: int) -> int:
    h = 0
    for d_idx, pos in enumerate(DATA_POSITIONS):
        if (data >> d_idx) & 1:
            h |= 1 << (pos - 1)
    for k in range(6):
        p_pos = 1 << k
        parity = 0
        for pos in DATA_POSITIONS:
            if ((pos >> k) & 1) and ((h >> (pos - 1)) & 1):
                parity ^= 1
        if parity:
            h |= 1 << (p_pos - 1)
    overall_p = bin(h).count("1") & 1
    return h | (overall_p << 38)


def decode_39_32(cw: int) -> tuple[int, bool, bool]:
    syn = 0
    for k in range(6):
        p = 0
        for pos in range(1, 39):
            if ((pos >> k) & 1) and ((cw >> (pos - 1)) & 1):
                p ^= 1
        syn |= p << k

    overall_p = bin(cw).count("1") & 1
    fixed = cw
    single_err = False
    double_err = False

    if syn == 0 and overall_p == 0:
        pass
    elif syn != 0 and overall_p == 1:
        if syn <= 38:
            single_err = True
            fixed ^= 1 << (syn - 1)
        else:
            double_err = True
    elif syn == 0 and overall_p == 1:
        single_err = True
        fixed ^= 1 << 38
    else:
        double_err = True

    data_out = 0
    for d_idx, pos in enumerate(DATA_POSITIONS):
        if (fixed >> (pos - 1)) & 1:
            data_out |= 1 << d_idx
    return data_out, single_err, double_err


def run_self_test(trials: int = 200) -> None:
    rng = random.Random(42)
    for _ in range(trials):
        word = rng.getrandbits(32)
        cw = encode_39_32(word)

        # 0-bit check
        d, se, de = decode_39_32(cw)
        assert d == word and not se and not de

        # All 39 1-bit error positions
        for b in range(39):
            d, se, de = decode_39_32(cw ^ (1 << b))
            assert d == word and se and not de, f"1-bit fail at bit {b}"

        # 2-bit error checks
        for _ in range(10):
            b1, b2 = rng.sample(range(39), 2)
            _, se, de = decode_39_32(cw ^ (1 << b1) ^ (1 << b2))
            assert not se and de, f"2-bit fail at ({b1}, {b2})"

    print(f"PASS: Verified {trials} random 32-bit words x (0-bit, all 39 1-bit, and 2-bit errors).")


if __name__ == "__main__":
    run_self_test()
