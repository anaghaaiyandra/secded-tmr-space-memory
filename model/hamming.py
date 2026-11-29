"""(39,32) Extended Hamming SECDED reference model."""

PARITY_POSITIONS = (1, 2, 4, 8, 16, 32)
DATA_POSITIONS = tuple(p for p in range(1, 39) if p not in PARITY_POSITIONS)
OVERALL_POS = 39


def _popcount(x: int) -> int:
    return bin(x).count("1")


def encode(data32: int) -> int:
    """Encode a 32-bit integer into a 39-bit SECDED codeword."""
    data32 &= 0xFFFFFFFF
    word = 0
    syndrome = 0

    for i, pos in enumerate(DATA_POSITIONS):
        if (data32 >> i) & 1:
            word |= 1 << (pos - 1)
            syndrome ^= pos

    for k, pos in enumerate(PARITY_POSITIONS):
        if (syndrome >> k) & 1:
            word |= 1 << (pos - 1)

    if _popcount(word & ((1 << 38) - 1)) & 1:
        word |= 1 << (OVERALL_POS - 1)

    return word


def decode(word39: int) -> tuple[int, str]:
    """Decode a 39-bit SECDED codeword -> (data32, status).

    status is one of: 'ok', 'single', 'double'.
    """
    word39 &= (1 << 39) - 1

    syndrome = 0
    for pos in range(1, 39):
        if (word39 >> (pos - 1)) & 1:
            syndrome ^= pos

    overall_err = _popcount(word39) & 1

    if syndrome == 0 and overall_err == 0:
        status = "ok"
    elif 1 <= syndrome <= 38 and overall_err == 1:
        word39 ^= 1 << (syndrome - 1)
        status = "single"
    elif syndrome == 0 and overall_err == 1:
        status = "single"
    elif 1 <= syndrome <= 38 and overall_err == 0:
        status = "double"
    else:  # 39 <= syndrome <= 63
        status = "double"

    data32 = 0
    for i, pos in enumerate(DATA_POSITIONS):
        if (word39 >> (pos - 1)) & 1:
            data32 |= 1 << i

    return data32, status
