// Port of rust/src/sign/sm3.rs — SM3 hash (GB/T 32905-2016).
//
// Pure Dart, byte-exact against the Rust/Go padding scheme. All u32 maths is
// masked with 0xFFFFFFFF because Dart `int` is a signed 64-bit value.
import 'dart:typed_data';

const int _mask32 = 0xFFFFFFFF;

const List<int> _sm3Iv = <int>[
  0x7380166f,
  0x4914b2b9,
  0x172442d7,
  0xda8a0600,
  0xa96f30bc,
  0x163138aa,
  0xe38dee4d,
  0xb0fb0e4e,
];

int _tj(int j) => j < 16 ? 0x79cc4519 : 0x7a879d8a;

int _rotl(int a, int k) {
  final n = k % 32;
  if (n == 0) return a & _mask32;
  final v = a & _mask32;
  return ((v << n) | (v >> (32 - n))) & _mask32;
}

int _ff(int x, int y, int z, int j) =>
    j < 16 ? (x ^ y ^ z) & _mask32 : ((x & y) | (x & z) | (y & z)) & _mask32;

int _gg(int x, int y, int z, int j) =>
    j < 16 ? (x ^ y ^ z) & _mask32 : ((x & y) | ((~x & _mask32) & z)) & _mask32;

int _p0(int x) => (x ^ _rotl(x, 9) ^ _rotl(x, 17)) & _mask32;

int _p1(int x) => (x ^ _rotl(x, 15) ^ _rotl(x, 23)) & _mask32;

List<int> _cf(List<int> v, Uint8List block, int off) {
  final w = List<int>.filled(68, 0);
  for (int i = 0; i < 16; i++) {
    final p = off + i * 4;
    w[i] = ((block[p] << 24) |
            (block[p + 1] << 16) |
            (block[p + 2] << 8) |
            block[p + 3]) &
        _mask32;
  }
  for (int j = 16; j < 68; j++) {
    w[j] = (_p1(w[j - 16] ^ w[j - 9] ^ _rotl(w[j - 3], 15)) ^
            _rotl(w[j - 13], 7) ^
            w[j - 6]) &
        _mask32;
  }
  final w1 = List<int>.filled(64, 0);
  for (int j = 0; j < 64; j++) {
    w1[j] = (w[j] ^ w[j + 4]) & _mask32;
  }

  int a = v[0], b = v[1], c = v[2], d = v[3];
  int e = v[4], f = v[5], g = v[6], h = v[7];

  for (int j = 0; j < 64; j++) {
    final ss1 = _rotl((_rotl(a, 12) + e + _rotl(_tj(j), j)) & _mask32, 7);
    final ss2 = (ss1 ^ _rotl(a, 12)) & _mask32;
    final tt1 = (_ff(a, b, c, j) + d + ss2 + w1[j]) & _mask32;
    final tt2 = (_gg(e, f, g, j) + h + ss1 + w[j]) & _mask32;
    d = c;
    c = _rotl(b, 9);
    b = a;
    a = tt1;
    h = g;
    g = _rotl(f, 19);
    f = e;
    e = _p0(tt2);
  }

  return <int>[
    (a ^ v[0]) & _mask32,
    (b ^ v[1]) & _mask32,
    (c ^ v[2]) & _mask32,
    (d ^ v[3]) & _mask32,
    (e ^ v[4]) & _mask32,
    (f ^ v[5]) & _mask32,
    (g ^ v[6]) & _mask32,
    (h ^ v[7]) & _mask32,
  ];
}

/// 32-byte SM3 digest, matching the Rust/Go padding exactly.
Uint8List sm3Hash(List<int> msg) {
  final origLen = msg.length;
  final padded = <int>[...msg, 0x80];

  final reserve = (origLen % 64) + 1;
  var rangeEnd = 56;
  if (rangeEnd < reserve) rangeEnd += 64;
  for (int i = 0; i < rangeEnd - reserve; i++) {
    padded.add(0);
  }
  final bitLen = origLen * 8;
  for (int s = 56; s >= 0; s -= 8) {
    padded.add((bitLen >> s) & 0xFF);
  }

  final bytes = Uint8List.fromList(padded);
  var v = List<int>.from(_sm3Iv);
  final blocks = padded.length ~/ 64;
  for (int i = 0; i < blocks; i++) {
    v = _cf(v, bytes, i * 64);
  }

  final out = Uint8List(32);
  for (int i = 0; i < 8; i++) {
    out[i * 4] = (v[i] >> 24) & 0xFF;
    out[i * 4 + 1] = (v[i] >> 16) & 0xFF;
    out[i * 4 + 2] = (v[i] >> 8) & 0xFF;
    out[i * 4 + 3] = v[i] & 0xFF;
  }
  return out;
}
