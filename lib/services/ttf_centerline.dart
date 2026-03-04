import 'dart:typed_data';

typedef Pt = ({double x, double y});

class _BinaryGrid {
  _BinaryGrid(this.width, this.height)
      : pixels = List.filled(width * height, false);

  final int width;
  final int height;
  final List<bool> pixels;

  bool at(int x, int y) =>
      x >= 0 && x < width && y >= 0 && y < height && pixels[y * width + x];

  void set(int x, int y, bool v) {
    if (x >= 0 && x < width && y >= 0 && y < height) {
      pixels[y * width + x] = v;
    }
  }
}

class TtfCenterlineExtractor {
  TtfCenterlineExtractor(this._data) {
    _parse();
  }

  final ByteData _data;

  late int _unitsPerEm;
  late int _locFormat;
  late int _numGlyphs;
  late int _glyfOff;
  late int _locaOff;
  late int _cmapSubtableOff;
  late int _hmtxOff;
  late int _numHMetrics;

  void _parse() {
    final numTables = _data.getUint16(4);
    final tables = <String, int>{};
    for (var i = 0; i < numTables; i++) {
      final o = 12 + i * 16;
      final tag = String.fromCharCodes([
        _data.getUint8(o),
        _data.getUint8(o + 1),
        _data.getUint8(o + 2),
        _data.getUint8(o + 3),
      ]);
      tables[tag] = _data.getUint32(o + 8);
    }

    final head = tables['head']!;
    _unitsPerEm = _data.getUint16(head + 18);
    _locFormat = _data.getInt16(head + 50);

    _numGlyphs = _data.getUint16(tables['maxp']! + 4);
    _glyfOff = tables['glyf']!;
    _locaOff = tables['loca']!;
    _hmtxOff = tables['hmtx']!;
    _numHMetrics = _data.getUint16(tables['hhea']! + 34);

    _cmapSubtableOff = _findCmapSubtable(tables['cmap']!);
  }

  int _findCmapSubtable(int cmapOff) {
    final n = _data.getUint16(cmapOff + 2);
    for (var i = 0; i < n; i++) {
      final o = cmapOff + 4 + i * 8;
      final pid = _data.getUint16(o);
      final eid = _data.getUint16(o + 2);
      if (pid == 3 && eid == 1 || pid == 0) {
        final off = cmapOff + _data.getUint32(o + 4);
        if (_data.getUint16(off) == 4) return off;
      }
    }
    return cmapOff;
  }

  int _glyphIndex(int charCode) {
    if (charCode > 0xFFFF) return 0;
    final off = _cmapSubtableOff;
    final segCount = _data.getUint16(off + 6) ~/ 2;
    final endOff = off + 14;
    final startOff = endOff + segCount * 2 + 2;
    final deltaOff = startOff + segCount * 2;
    final rangeOff = deltaOff + segCount * 2;

    for (var i = 0; i < segCount; i++) {
      final end = _data.getUint16(endOff + i * 2);
      if (charCode > end) continue;
      final start = _data.getUint16(startOff + i * 2);
      if (charCode < start) return 0;
      final rangeVal = _data.getUint16(rangeOff + i * 2);
      if (rangeVal == 0) {
        return (charCode + _data.getInt16(deltaOff + i * 2)) & 0xFFFF;
      }
      final gi = _data.getUint16(
        rangeOff + i * 2 + rangeVal + (charCode - start) * 2,
      );
      if (gi == 0) return 0;
      return (gi + _data.getInt16(deltaOff + i * 2)) & 0xFFFF;
    }
    return 0;
  }

  int _glyphDataOffset(int gi) {
    if (_locFormat == 0) {
      return _data.getUint16(_locaOff + gi * 2) * 2;
    }
    return _data.getUint32(_locaOff + gi * 4);
  }

  double _advanceWidth(int charCode) {
    final gi = _glyphIndex(charCode);
    final idx = gi < _numHMetrics ? gi : _numHMetrics - 1;
    return _data.getUint16(_hmtxOff + idx * 4).toDouble();
  }

  List<List<Pt>> _glyphContours(int charCode) {
    final gi = _glyphIndex(charCode);
    final off0 = _glyphDataOffset(gi);
    final off1 = _glyphDataOffset(gi + 1);
    if (off0 == off1) return [];

    final o = _glyfOff + off0;
    final nContours = _data.getInt16(o);
    if (nContours <= 0) return [];

    final endPts = <int>[];
    for (var i = 0; i < nContours; i++) {
      endPts.add(_data.getUint16(o + 10 + i * 2));
    }
    final numPts = endPts.last + 1;

    final instrOff = o + 10 + nContours * 2;
    final instrLen = _data.getUint16(instrOff);
    var fOff = instrOff + 2 + instrLen;

    final flags = <int>[];
    while (flags.length < numPts) {
      final f = _data.getUint8(fOff++);
      flags.add(f);
      if (f & 0x08 != 0) {
        final rep = _data.getUint8(fOff++);
        for (var r = 0; r < rep; r++) {
          flags.add(f);
        }
      }
    }

    var cOff = fOff;
    final xs = <double>[];
    double cx = 0;
    for (var i = 0; i < numPts; i++) {
      final f = flags[i];
      if (f & 0x02 != 0) {
        final d = _data.getUint8(cOff++).toDouble();
        cx += (f & 0x10 != 0) ? d : -d;
      } else if (f & 0x10 == 0) {
        cx += _data.getInt16(cOff).toDouble();
        cOff += 2;
      }
      xs.add(cx);
    }

    final ys = <double>[];
    double cy = 0;
    for (var i = 0; i < numPts; i++) {
      final f = flags[i];
      if (f & 0x04 != 0) {
        final d = _data.getUint8(cOff++).toDouble();
        cy += (f & 0x20 != 0) ? d : -d;
      } else if (f & 0x20 == 0) {
        cy += _data.getInt16(cOff).toDouble();
        cOff += 2;
      }
      ys.add(cy);
    }

    final result = <List<Pt>>[];
    var pi = 0;
    for (var c = 0; c < nContours; c++) {
      final pts = <Pt>[];
      final onc = <bool>[];
      for (var i = pi; i <= endPts[c]; i++) {
        pts.add((x: xs[i], y: ys[i]));
        onc.add(flags[i] & 0x01 != 0);
      }
      result.add(_sampleContour(pts, onc));
      pi = endPts[c] + 1;
    }
    return result;
  }

  List<Pt> _sampleContour(List<Pt> pts, List<bool> onc) {
    final n = pts.length;
    if (n < 2) return pts;

    final exp = <Pt>[];
    final eoc = <bool>[];
    for (var i = 0; i < n; i++) {
      exp.add(pts[i]);
      eoc.add(onc[i]);
      final j = (i + 1) % n;
      if (!onc[i] && !onc[j]) {
        exp.add((
          x: (pts[i].x + pts[j].x) / 2,
          y: (pts[i].y + pts[j].y) / 2,
        ));
        eoc.add(true);
      }
    }

    final m = exp.length;
    int first = 0;
    for (var i = 0; i < m; i++) {
      if (eoc[i]) { first = i; break; }
    }

    final out = <Pt>[];
    var idx = first;
    for (var step = 0; step < m; step++) {
      final i = (first + step) % m;
      if (!eoc[i]) continue;

      out.add(exp[i]);
      final j = (i + 1) % m;
      if (j == first) break;
      if (!eoc[j]) {
        final p0 = exp[i];
        final p1 = exp[j];
        final k = (j + 1) % m;
        final p2 = exp[k];
        for (var t = 1; t <= 5; t++) {
          final tt = t / 6.0;
          out.add((
            x: (1 - tt) * (1 - tt) * p0.x +
                2 * (1 - tt) * tt * p1.x +
                tt * tt * p2.x,
            y: (1 - tt) * (1 - tt) * p0.y +
                2 * (1 - tt) * tt * p1.y +
                tt * tt * p2.y,
          ));
        }
        step++;
      }
    }

    return out;
  }

  static const _rasterPad = 1;

  ({_BinaryGrid grid, double originX, double originY, double scale})
      _rasterize(List<List<Pt>> contours, {int targetHeight = 200}) {
    double xMin = double.infinity, xMax = double.negativeInfinity;
    double yMin = double.infinity, yMax = double.negativeInfinity;
    for (final c in contours) {
      for (final p in c) {
        if (p.x < xMin) xMin = p.x;
        if (p.x > xMax) xMax = p.x;
        if (p.y < yMin) yMin = p.y;
        if (p.y > yMax) yMax = p.y;
      }
    }

    final h = yMax - yMin;
    final w = xMax - xMin;
    if (h <= 0 || w <= 0) {
      return (
        grid: _BinaryGrid(1, 1),
        originX: 0,
        originY: 0,
        scale: 1,
      );
    }

    final scale = targetHeight / h;
    final gridW = (w * scale).ceil() + _rasterPad * 2;
    final gridH = (h * scale).ceil() + _rasterPad * 2;
    final grid = _BinaryGrid(gridW, gridH);

    for (var row = 0; row < gridH; row++) {
      final scanY = yMin + (row - _rasterPad + 0.5) / scale;
      final xs = <double>[];
      for (final contour in contours) {
        final n = contour.length;
        for (var i = 0; i < n; i++) {
          final a = contour[i];
          final b = contour[(i + 1) % n];
          if ((a.y <= scanY && b.y > scanY) ||
              (b.y <= scanY && a.y > scanY)) {
            final t = (scanY - a.y) / (b.y - a.y);
            xs.add(a.x + t * (b.x - a.x));
          }
        }
      }

      xs.sort();
      for (var i = 0; i + 1 < xs.length; i += 2) {
        final col0 = ((xs[i] - xMin) * scale + _rasterPad).floor();
        final col1 = ((xs[i + 1] - xMin) * scale + _rasterPad).ceil();
        for (var col = col0; col < col1; col++) {
          grid.set(col, row, true);
        }
      }
    }

    return (grid: grid, originX: xMin, originY: yMin, scale: scale);
  }

  static void _zhangSuenThin(_BinaryGrid grid) {
    final w = grid.width;
    final h = grid.height;
    var changed = true;

    while (changed) {
      changed = false;

      final del1 = <int>[];
      for (var y = 1; y < h - 1; y++) {
        for (var x = 1; x < w - 1; x++) {
          if (!grid.at(x, y)) continue;
          final p2 = grid.at(x, y - 1) ? 1 : 0;
          final p3 = grid.at(x + 1, y - 1) ? 1 : 0;
          final p4 = grid.at(x + 1, y) ? 1 : 0;
          final p5 = grid.at(x + 1, y + 1) ? 1 : 0;
          final p6 = grid.at(x, y + 1) ? 1 : 0;
          final p7 = grid.at(x - 1, y + 1) ? 1 : 0;
          final p8 = grid.at(x - 1, y) ? 1 : 0;
          final p9 = grid.at(x - 1, y - 1) ? 1 : 0;
          final b = p2 + p3 + p4 + p5 + p6 + p7 + p8 + p9;
          if (b < 2 || b > 6) continue;
          final nb = [p2, p3, p4, p5, p6, p7, p8, p9, p2];
          var a = 0;
          for (var i = 0; i < 8; i++) {
            if (nb[i] == 0 && nb[i + 1] == 1) a++;
          }
          if (a != 1) continue;
          if (p2 * p4 * p6 != 0) continue;
          if (p4 * p6 * p8 != 0) continue;
          del1.add(y * w + x);
        }
      }
      for (final idx in del1) {
        grid.pixels[idx] = false;
        changed = true;
      }

      final del2 = <int>[];
      for (var y = 1; y < h - 1; y++) {
        for (var x = 1; x < w - 1; x++) {
          if (!grid.at(x, y)) continue;
          final p2 = grid.at(x, y - 1) ? 1 : 0;
          final p3 = grid.at(x + 1, y - 1) ? 1 : 0;
          final p4 = grid.at(x + 1, y) ? 1 : 0;
          final p5 = grid.at(x + 1, y + 1) ? 1 : 0;
          final p6 = grid.at(x, y + 1) ? 1 : 0;
          final p7 = grid.at(x - 1, y + 1) ? 1 : 0;
          final p8 = grid.at(x - 1, y) ? 1 : 0;
          final p9 = grid.at(x - 1, y - 1) ? 1 : 0;
          final b = p2 + p3 + p4 + p5 + p6 + p7 + p8 + p9;
          if (b < 2 || b > 6) continue;
          final nb = [p2, p3, p4, p5, p6, p7, p8, p9, p2];
          var a = 0;
          for (var i = 0; i < 8; i++) {
            if (nb[i] == 0 && nb[i + 1] == 1) a++;
          }
          if (a != 1) continue;
          if (p2 * p4 * p8 != 0) continue;
          if (p2 * p6 * p8 != 0) continue;
          del2.add(y * w + x);
        }
      }
      for (final idx in del2) {
        grid.pixels[idx] = false;
        changed = true;
      }
    }
  }

  static int _neighborCount(_BinaryGrid g, int x, int y) {
    var d = 0;
    for (var dy = -1; dy <= 1; dy++) {
      for (var dx = -1; dx <= 1; dx++) {
        if (dx == 0 && dy == 0) continue;
        if (g.at(x + dx, y + dy)) d++;
      }
    }
    return d;
  }

  static void _pruneShortBranches(_BinaryGrid grid, {int minLength = 10}) {
    final w = grid.width;
    final h = grid.height;
    var pruned = true;

    while (pruned) {
      pruned = false;
      for (var y = 1; y < h - 1; y++) {
        for (var x = 1; x < w - 1; x++) {
          if (!grid.at(x, y) || _neighborCount(grid, x, y) != 1) continue;

          final chain = <int>[y * w + x];
          var cx = x, cy = y;
          var px = -1, py = -1;
          var hitJunction = false;

          while (chain.length <= minLength) {
            var nx = -1, ny = -1;
            var fwd = 0;
            for (var dy2 = -1; dy2 <= 1; dy2++) {
              for (var dx2 = -1; dx2 <= 1; dx2++) {
                if (dx2 == 0 && dy2 == 0) continue;
                final tx = cx + dx2, ty = cy + dy2;
                if (tx == px && ty == py) continue;
                if (grid.at(tx, ty)) { nx = tx; ny = ty; fwd++; }
              }
            }

            if (fwd == 0) break;
            if (fwd >= 2) { hitJunction = true; break; }

            px = cx; py = cy;
            cx = nx; cy = ny;
            chain.add(cy * w + cx);
          }

          if (chain.length > minLength || !hitJunction) continue;
          for (var i = 0; i < chain.length - 1; i++) {
            grid.pixels[chain[i]] = false;
          }
          pruned = true;
        }
      }
    }
  }

  List<List<Pt>> _vectorize(
    _BinaryGrid grid, double originX, double originY, double scale,
  ) {
    final w = grid.width;
    final h = grid.height;
    final visited = List.filled(w * h, false);
    final result = <List<Pt>>[];
    const ddx = [0, 1, 0, -1, 1, 1, -1, -1];
    const ddy = [-1, 0, 1, 0, -1, 1, 1, -1];

    Pt toFont(int px, int py) => (
      x: originX + (px - _rasterPad) / scale,
      y: originY + (py - _rasterPad) / scale,
    );

    void trace(int sx, int sy) {
      final chain = <(int, int)>[(sx, sy)];
      visited[sy * w + sx] = true;
      var cx = sx, cy = sy;

      while (true) {
        int? nx, ny;
        for (var d = 0; d < 8; d++) {
          final tx = cx + ddx[d], ty = cy + ddy[d];
          if (tx < 0 || tx >= w || ty < 0 || ty >= h) continue;
          if (!grid.at(tx, ty) || visited[ty * w + tx]) continue;
          nx = tx;
          ny = ty;
          break;
        }
        if (nx == null) break;
        visited[ny! * w + nx] = true;
        chain.add((nx, ny));
        cx = nx;
        cy = ny;
      }

      if (chain.length >= 2) {
        result.add(chain.map((p) => toFont(p.$1, p.$2)).toList());
      }
    }

    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (!grid.at(x, y) || visited[y * w + x]) continue;
        if (_neighborCount(grid, x, y) == 1) trace(x, y);
      }
    }
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (!grid.at(x, y) || visited[y * w + x]) continue;
        trace(x, y);
      }
    }

    return result;
  }

  List<List<Pt>> _glyphSkeleton(int charCode) {
    final contours = _glyphContours(charCode);
    if (contours.isEmpty) return [];
    final r = _rasterize(contours);
    _zhangSuenThin(r.grid);
    _pruneShortBranches(r.grid);
    return _vectorize(r.grid, r.originX, r.originY, r.scale);
  }

  double textWidth(String text, double fontSize) {
    final pdfScale = fontSize / _unitsPerEm;
    var w = 0.0;
    for (final ch in text.codeUnits) {
      w += _advanceWidth(ch) * pdfScale;
    }
    return w;
  }

  List<List<Pt>> textCenterlines(
    String text, double fontSize, double x0, double y0,
  ) {
    final pdfScale = fontSize / _unitsPerEm;
    final paths = <List<Pt>>[];
    var x = x0;
    final cache = <int, List<List<Pt>>>{};

    for (final ch in text.codeUnits) {
      if (ch == 32) {
        x += _advanceWidth(ch) * pdfScale;
        continue;
      }

      final glyph = cache.putIfAbsent(ch, () => _glyphSkeleton(ch));
      for (final path in glyph) {
        if (path.length >= 2) {
          paths.add(path.map((p) => (
            x: x + p.x * pdfScale,
            y: y0 + p.y * pdfScale,
          )).toList());
        }
      }
      x += _advanceWidth(ch) * pdfScale;
    }

    return paths;
  }
}
