// Port of rust/src/sign/protobuf.rs — ordered, encode-only protobuf writer used
// by x-argus. `writeVarint` masks to 32 bits first, matching the upstream byte
// layout (values larger than 2^32 are truncated, negatives keep their low 32).
import 'dart:convert' show utf8;

const int _mask32 = 0xFFFFFFFF;

class _PbField {
  _PbField(this.idx, this.typ, this.vUint, this.vBytes);
  final int idx;
  final int typ;
  final int vUint;
  final int vBytes;
}

class ProtoBuf {
  final List<_PbField> _fields = <_PbField>[];
  final List<List<int>> _blobs = <List<int>>[];

  void putVarint(int idx, int v) {
    _fields.add(_PbField(idx, 0, v, 0));
  }

  void _putBlob(int idx, List<int> data) {
    _blobs.add(data);
    _fields.add(_PbField(idx, 2, 0, _blobs.length - 1));
  }

  void putUtf8(int idx, String s) => _putBlob(idx, utf8.encode(s));

  void putBytes(int idx, List<int> data) => _putBlob(idx, List<int>.from(data));

  void putProtobuf(int idx, ProtoBuf nested) => _putBlob(idx, nested.toBuf());

  List<int> toBuf() {
    final out = <int>[];
    for (final f in _fields) {
      final key = (f.idx << 3) | (f.typ & 7);
      _writeVarint(out, key);
      switch (f.typ) {
        case 5:
          final v = f.vUint & _mask32;
          out
            ..add(v & 0xFF)
            ..add((v >> 8) & 0xFF)
            ..add((v >> 16) & 0xFF)
            ..add((v >> 24) & 0xFF);
          break;
        case 1:
          final v = f.vUint;
          for (int i = 0; i < 8; i++) {
            out.add((v >>> (i * 8)) & 0xFF);
          }
          break;
        case 0:
          _writeVarint(out, f.vUint);
          break;
        case 2:
          final blob = _blobs[f.vBytes];
          _writeVarint(out, blob.length);
          out.addAll(blob);
          break;
      }
    }
    return out;
  }
}

void _writeVarint(List<int> dst, int v) {
  var x = v & _mask32;
  while (x >= 128) {
    dst.add((x & 127) | 128);
    x >>= 7;
  }
  dst.add(x & 127);
}
