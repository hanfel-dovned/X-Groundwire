"""ed25519 group arithmetic: extended coordinates, 8-bit fixed-base table.  Public API: padd, enc, dec, base_mul.

From the reference twin (design ref/xref.py), which generated vectors.json.  Not constant time: it is used to
derive public keys and names during mining and checking, never to sign.
"""
p = 2 ** 255 - 19
d = -121665 * pow(121666, p - 2, p) % p
d2 = 2 * d % p


def _xrec(y, sign):
    xx = (y * y - 1) * pow(d * y * y + 1, p - 2, p) % p
    x = pow(xx, (p + 3) // 8, p)
    if (x * x - xx) % p:
        x = x * pow(2, (p - 1) // 4, p) % p
    if (x * x - xx) % p:
        raise ValueError("not on curve")
    if x & 1 != sign:
        x = p - x
    return x


_By = 4 * pow(5, p - 2, p) % p
_Bx = _xrec(_By, 0)
B = (_Bx, _By, 1, _Bx * _By % p)
ID = (0, 1, 1, 0)


def padd(P, Q):
    X1, Y1, Z1, T1 = P
    X2, Y2, Z2, T2 = Q
    A = (Y1 - X1) * (Y2 - X2) % p
    Bb = (Y1 + X1) * (Y2 + X2) % p
    C = T1 * d2 * T2 % p
    D = 2 * Z1 * Z2 % p
    E = Bb - A
    F = D - C
    G = D + C
    H = Bb + A
    return (E * F % p, G * H % p, F * G % p, E * H % p)


def enc(P):
    X, Y, Z, _ = P
    zi = pow(Z, p - 2, p)
    x = X * zi % p
    y = Y * zi % p
    return y | ((x & 1) << 255)


def dec(a):
    y = a & ((1 << 255) - 1)
    x = _xrec(y % p, a >> 255)
    return (x, y % p, 1, x * y % p)


_TAB = None


def base_mul(s):
    global _TAB
    if _TAB is None:
        tab = []
        base = B
        for _ in range(32):
            row = [ID]
            acc = ID
            for _ in range(255):
                acc = padd(acc, base)
                row.append(acc)
            tab.append(row)
            base = padd(acc, base)
        _TAB = tab
    R = ID
    i = 0
    while s:
        b = s & 255
        if b:
            R = padd(R, _TAB[i][b])
        s >>= 8
        i += 1
    return R
