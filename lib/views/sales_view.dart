import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/business_models.dart';
import '../services/analysis_service.dart';
import '../services/database_service.dart';
import 'app_shell.dart';

/// Sales Log: the product list, the pack sizes (units) and the prices come from the
/// official price list and are fixed. The user types ONLY the opening and closing
/// count (number of packs) of each pack size. Sold = opening - closing, and
/// revenue = sold x the price of that pack. Everything is saved automatically.
class SalesView extends StatelessWidget {
  final List<Inventory> inventory;
  final VoidCallback onChanged;
  const SalesView({super.key, required this.inventory, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final lines = StockCalc.lines(inventory);
    final total = lines.fold<double>(0, (s, l) => s + l.revenue);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sales Log'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined),
            tooltip: 'Futa Zote',
            onPressed: inventory.isEmpty ? null : () => _clearAll(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 40),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 6),
            decoration: BoxDecoration(color: const Color(0xFFD8E5F4), borderRadius: BorderRadius.circular(10)),
            child: Row(children: [
              const Expanded(child: Text('JUMLA YA MAUZO', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
              Text(money(total), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF174A7E))),
            ]),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 4, 4, 10),
            child: Text('Jaza idadi ya pakiti/chupa tu: Opening (mwanzo) na Closing (iliyobaki). Bei na vipimo vimeshawekwa. Closing ikiachwa wazi, hakuna mauzo yanayohesabiwa.', style: TextStyle(fontSize: 12, color: Colors.black54)),
          ),
          ...lines.map(_productCard),
        ],
      ),
    );
  }

  Widget _productCard(ProductLine l) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(l.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
            if (l.revenue > 0) Text(money(l.revenue), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF174A7E))),
          ]),
          const Divider(height: 14),
          for (final p in l.packs) _PackRow(key: ValueKey('${p.item.product}|${p.item.size}'), line: p, onChanged: onChanged),
        ]),
      ),
    );
  }

  Future<void> _clearAll(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Futa Sales Log Zote?'),
        content: const Text('Taarifa zote za sasa zitahifadhiwa kwanza kwenye "Rekodi za Hesabu" (menu ya juu), kisha opening na closing zote zitafutwa. Endelea?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('GHAIRI')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('FUTA')),
        ],
      ),
    );
    if (ok == true) {
      final title = 'Sales Log - ${DateTime.now().toIso8601String().substring(0, 16).replaceFirst('T', ' ')}';
      await DatabaseService.instance.archiveCurrentState(title);
      await DatabaseService.instance.clearInventory();
      onChanged();
    }
  }
}

/// One pack size: fixed size + price, two number fields (opening, closing) and the
/// calculated result. Saves when the field loses focus, on "next/done", or after a short pause.
class _PackRow extends StatefulWidget {
  final PackLine line;
  final VoidCallback onChanged;
  const _PackRow({super.key, required this.line, required this.onChanged});
  @override
  State<_PackRow> createState() => _PackRowState();
}

class _PackRowState extends State<_PackRow> {
  late final TextEditingController _o = TextEditingController(text: _openText(widget.line));
  late final TextEditingController _c = TextEditingController(text: _closeText(widget.line));
  final FocusNode _fo = FocusNode();
  final FocusNode _fc = FocusNode();
  Timer? _timer;
  late String _lastO = _o.text;
  late String _lastC = _c.text;

  static String _openText(PackLine l) => l.counted ? StockCalc.qty(l.opening) : '';
  static String _closeText(PackLine l) => l.closing == null ? '' : StockCalc.qty(l.closing!);

  @override
  void initState() {
    super.initState();
    _fo.addListener(_onFocus);
    _fc.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(covariant _PackRow old) {
    super.didUpdateWidget(old);
    // A change from another device (or a "clear"): show it, unless the user is typing here.
    if (!_fo.hasFocus && !_fc.hasFocus && !(_timer?.isActive ?? false)) {
      final no = _openText(widget.line), nc = _closeText(widget.line);
      if (_o.text != no) _o.text = no;
      if (_c.text != nc) _c.text = nc;
      _lastO = no;
      _lastC = nc;
    }
  }

  void _onFocus() {
    if (!_fo.hasFocus && !_fc.hasFocus) _save();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 900), _save);
  }

  static double? _parse(String s) => s.isEmpty ? null : double.tryParse(s.replaceAll(',', '.'));

  Future<void> _save() async {
    _timer?.cancel();
    final o = _o.text.trim(), c = _c.text.trim();
    if (o == _lastO && c == _lastC) return;
    _lastO = o;
    _lastC = c;
    await DatabaseService.instance.saveCount(widget.line.item, _parse(o), _parse(c));
    widget.onChanged();
  }

  @override
  void dispose() {
    final pending = _o.text.trim() != _lastO || _c.text.trim() != _lastC;
    if (pending) {
      DatabaseService.instance.saveCount(widget.line.item, _parse(_o.text.trim()), _parse(_c.text.trim())).then((_) => widget.onChanged());
    }
    _timer?.cancel();
    _o.dispose();
    _c.dispose();
    _fo.dispose();
    _fc.dispose();
    super.dispose();
  }

  Widget _field(TextEditingController c, FocusNode f, String label, TextInputAction action, VoidCallback onDone) {
    return SizedBox(
      width: 104,
      child: TextField(
        controller: c,
        focusNode: f,
        textInputAction: action,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
        onChanged: (_) => _schedule(),
        onSubmitted: (_) => onDone(),
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        decoration: InputDecoration(
          isDense: true,
          labelText: label,
          suffixText: widget.line.item.noun,
          suffixStyle: const TextStyle(fontSize: 10, color: Colors.black45),
          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.line;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.item.size, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              Text(money(l.price), style: const TextStyle(fontSize: 12, color: Color(0xFF174A7E), fontWeight: FontWeight.w600)),
              Text(l.item.basis, style: const TextStyle(fontSize: 10, color: Colors.black45)),
            ]),
          ),
          _field(_o, _fo, 'Opening', TextInputAction.next, () {
            _save();
            _fc.requestFocus();
          }),
          const SizedBox(width: 8),
          _field(_c, _fc, 'Closing', TextInputAction.done, () {
            _save();
            FocusScope.of(context).unfocus();
          }),
        ]),
        if (l.counted)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: l.closingAboveOpening
                ? const Text('Closing ni kubwa kuliko Opening: hakuna mauzo yaliyohesabiwa. Kagua namba.', style: TextStyle(color: Color(0xFFB0453B), fontSize: 12))
                : l.closing == null
                    ? const Text('Closing bado haijajazwa.', style: TextStyle(color: Color(0xFFB07A00), fontSize: 12))
                    : Text('Zimeuzwa ${l.soldText}  →  ${money(l.revenue)}', style: const TextStyle(color: Color(0xFF174A7E), fontWeight: FontWeight.w600, fontSize: 12.5)),
          ),
        const Divider(height: 14),
      ]),
    );
  }
}
