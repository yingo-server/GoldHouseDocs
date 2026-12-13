// Port of rust/src/sign/simon.rs — Simon block cipher (128-bit key, 64-bit
// block, 72 rounds) used by x-argus. Words are kept as Dart `int` in two's
// complement; `<<` wraps to 64 bits and `>>>` is the logical right shift.

// dart2js 无法表示 64 位字面量；web 端精度受限（签名仅 Android/桌面可用）
final int _simonZ = int.parse('3DC94C3A046D678B', radix: 16);

int _rotl64(int v, int n) {
  final k = n & 63;
  if (k == 0) return v;
  return (v << k) | (v >>> (64 - k));
}

int _rotr64(int v, int n) {
  final k = n & 63;
  if (k == 0) return v;
  return (v >>> k) | (v << (64 - k));
}

/// Expands `key` (whose first 4 words must already be set) to 72 round keys.
/// Mutates and returns the supplied 72-length list.
List<int> simonKeyExpansion(List<int> key) {
  for (int i = 4; i < 72; i++) {
    var tmp = _rotr64(key[i - 1], 3);
    tmp ^= key[i - 3];
    tmp ^= _rotr64(tmp, 1);
    final notVal = ~key[i - 4];
    final bitVal = (_simonZ >> ((i - 4) % 62)) & 1;
    key[i] = notVal ^ tmp ^ bitVal ^ 3;
  }
  return key;
}

/// Encrypts one 128-bit block. Standard mode only (the only mode Argus uses).
List<int> simonEnc(List<int> pt, List<int> k) {
  final key = List<int>.filled(72, 0);
  key[0] = k[0];
  key[1] = k[1];
  key[2] = k[2];
  key[3] = k[3];
  simonKeyExpansion(key);

  var xi = pt[0];
  var xi1 = pt[1];
  for (int r = 0; r < 72; r++) {
    final tmp = xi1;
    final f = _rotl64(xi1, 1) & _rotl64(xi1, 8);
    xi1 = xi ^ f ^ _rotl64(xi1, 2) ^ key[r];
    xi = tmp;
  }
  return <int>[xi, xi1];
}

/// Inverse of [simonEnc]; kept for offline diff/verify tooling.
List<int> simonDec(List<int> ct, List<int> k) {
  final key = List<int>.filled(72, 0);
  key[0] = k[0];
  key[1] = k[1];
  key[2] = k[2];
  key[3] = k[3];
  simonKeyExpansion(key);

  var xLeft = ct[0];
  var xRight = ct[1];
  for (int i = 71; i >= 0; i--) {
    final tmp = xLeft;
    final f = _rotl64(xLeft, 1) & _rotl64(xLeft, 8);
    xLeft = xRight ^ f ^ _rotl64(xLeft, 2) ^ key[i];
    xRight = tmp;
  }
  return <int>[xLeft, xRight];
}
