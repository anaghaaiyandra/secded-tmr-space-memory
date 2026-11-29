# (39,32) Hamming SECDED Notes

## Code size

- 39 total bits
- 32 data bits
- 6 Hamming parity bits
- 1 overall parity bit

32 + 6 + 1 = 39

This is a SECDED code:

- SEC: Single Error Correction
- DED: Double Error Detection

It can correct one flipped bit and detect two flipped bits.
It cannot reliably correct two flipped bits.

## Position numbering

For hand calculations, positions are numbered 1 to 39.

Hamming parity bits are at powers of 2:

- Position 1: p1
- Position 2: p2
- Position 4: p4
- Position 8: p8
- Position 16: p16
- Position 32: p32

The overall parity bit is at position 39.

All other positions from 1 to 38 are data positions.

## Codeword layout

| Position | Type |
|---:|---|
| 1 | p1 |
| 2 | p2 |
| 3 | data |
| 4 | p4 |
| 5–7 | data |
| 8 | p8 |
| 9–15 | data |
| 16 | p16 |
| 17–31 | data |
| 32 | p32 |
| 33–38 | data |
| 39 | overall parity |

## Why 6 parity bits?

Six parity bits create a 6-bit syndrome.

The syndrome can range from 0 to 63.

- Syndrome 0: no error
- Syndrome 1 to 38: single-bit error at that position
- Syndrome 39 to 63: cannot be caused by one error, so treat as double error

## Parity groups

Each parity bit checks positions whose binary representation contains that power of 2.

- p1 checks: 1, 3, 5, 7, 9, 11, 13, 15, 17, 19, 21, 23, 25, 27, 29, 31, 33, 35, 37
- p2 checks: 2, 3, 6, 7, 10, 11, 14, 15, 18, 19, 22, 23, 26, 27, 30, 31, 34, 35, 38
- p4 checks: 4, 5, 6, 7, 12, 13, 14, 15, 20, 21, 22, 23, 28, 29, 30, 31, 36, 37, 38
- p8 checks: 8, 9, 10, 11, 12, 13, 14, 15, 24, 25, 26, 27, 28, 29, 30, 31
- p16 checks: 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31
- p32 checks: 32, 33, 34, 35, 36, 37, 38

## XOR rule

0 XOR 0 = 0  
0 XOR 1 = 1  
1 XOR 0 = 1  
1 XOR 1 = 0  

Even number of 1s gives 0.  
Odd number of 1s gives 1.

## Overall parity bit

The overall parity bit is at position 39.

overall parity = XOR of positions 1 to 38

It checks all 38 Hamming bits.

## Syndrome decision table

| Syndrome | Overall parity check | Meaning | Action |
|---|---|---|---|
| 0 | Valid | No error | Return data unchanged |
| 1–38 | Invalid | Single-bit error at that position | Flip that bit; set single_err = 1 |
| 0 | Invalid | Overall parity bit is wrong | Data is still valid; set single_err = 1 |
| 1–38 | Valid | Two-bit error | Set double_err = 1; do not correct |
| 39–63 | Any | Impossible for one error | Set double_err = 1; do not correct |

## Worked example

Data:

0x00000001

Only the first data bit is 1.

The first data bit is placed at position 3.

So:

position 3 = 1

All other data positions are 0.

### Parity calculations

p1 checks position 3, so:

p1 = 1

p2 checks position 3, so:

p2 = 1

p4, p8, p16, and p32 do not include position 3, so:

p4 = 0  
p8 = 0  
p16 = 0  
p32 = 0  

### Overall parity

The 1s in positions 1 to 38 are at positions 1, 2, and 3.

overall parity = 1 XOR 1 XOR 1 = 1

Therefore:

p39 = 1

### Final codeword

p1 = 1  
p2 = 1  
p4 = 0  
p8 = 0  
p16 = 0  
p32 = 0  
overall parity p39 = 1  

data position 3 = 1  
all other data positions = 0  

## Error test

Flip position 5.

Before:

position 5 = 0

After:

position 5 = 1

The 1s are now at positions 1, 2, 3, and 5.

syndrome = 1 XOR 2 XOR 3 XOR 5  
syndrome = 5  

Therefore, the error is at position 5.

Flip position 5 back to 0.

The corrected codeword matches the original codeword.

## Relationship to Hamming(15,11)

Hamming(15,11):

- 11 data bits
- 4 parity bits
- Parity positions: 1, 2, 4, 8
- 4-bit syndrome

Hamming(39,32):

- 32 data bits
- 6 Hamming parity bits
- Parity positions: 1, 2, 4, 8, 16, 32
- 6-bit syndrome
- 1 extra overall parity bit

The method is the same:

parity checks → syndrome → error position → correct the bit
