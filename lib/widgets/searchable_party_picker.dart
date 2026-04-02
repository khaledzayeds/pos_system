import 'package:flutter/material.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:provider/provider.dart';

import '../models/customer.dart';
import '../providers/customers_provider.dart';
import '../providers/suppliers_provider.dart';

enum PartyType { customer, supplier }

class SearchablePartyPicker extends StatefulWidget {
  final PartyType partyType;
  final String? selectedId;
  final void Function(String id, String name, double balance) onSelected;
  final VoidCallback? onAddNew;
  final String label;

  const SearchablePartyPicker({
    super.key,
    required this.partyType,
    required this.onSelected,
    this.selectedId,
    this.onAddNew,
    String? label,
  })  : label = label ?? (partyType == PartyType.customer ? 'العميل' : 'المورد');

  @override
  State<SearchablePartyPicker> createState() => _SearchablePartyPickerState();
}

class _SearchablePartyPickerState extends State<SearchablePartyPicker> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSelected());
  }

  @override
  void didUpdateWidget(SearchablePartyPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedId != widget.selectedId) _loadSelected();
  }

  void _loadSelected() {
    if (widget.selectedId == null) {
      _searchController.clear();
      return;
    }
    if (widget.partyType == PartyType.customer) {
      final p = context.read<CustomersProvider>().getCustomerById(widget.selectedId!);
      if (p != null) _searchController.text = p.name;
    } else {
      final p = context.read<SuppliersProvider>().getSupplierById(widget.selectedId!);
      if (p != null) _searchController.text = p.name;
    }
  }

  List<dynamic> _getSuggestions(String pattern) {
    if (widget.partyType == PartyType.customer) {
      final list = context.read<CustomersProvider>().customers;
      if (pattern.isEmpty) return list.take(10).toList();
      return list
          .where((c) =>
              c.name.toLowerCase().contains(pattern.toLowerCase()) ||
              (c.phone ?? '').contains(pattern))
          .take(10)
          .toList();
    } else {
      final list = context.read<SuppliersProvider>().suppliers;
      if (pattern.isEmpty) return list.take(10).toList();
      return list
          .where((s) =>
              s.name.toLowerCase().contains(pattern.toLowerCase()) ||
              (s.phone ?? '').contains(pattern))
          .take(10)
          .toList();
    }
  }

  double _getBalance(dynamic party) {
    return (party.balance as num?)?.toDouble() ?? 0.0;
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final icon = widget.partyType == PartyType.customer
        ? Icons.person_outline
        : Icons.store_outlined;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: TypeAheadField<dynamic>(
            textFieldConfiguration: TextFieldConfiguration(
              controller: _searchController,
              focusNode: _focusNode,
              decoration: InputDecoration(
                labelText: widget.label,
                isDense: true,
                filled: true,
                fillColor: Colors.white,
                prefixIcon: Icon(icon, color: const Color(0xFF8A9AA5), size: 18),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 16),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      )
                    : null,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                enabledBorder: OutlineInputBorder(
                  borderSide: const BorderSide(color: Color(0xFFD7E1E8)),
                  borderRadius: BorderRadius.circular(12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderSide: const BorderSide(color: Color(0xFFB8CBD5)),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onTap: () {
                _searchController.selectAll();
              },
            ),
            suggestionsCallback: (pattern) => _getSuggestions(pattern),
            itemBuilder: (_, dynamic party) {
              final balance = _getBalance(party);
              final isZero = balance.abs() < 0.01;
              final isPositive = balance > 0;
              return ListTile(
                dense: true,
                leading: CircleAvatar(
                  radius: 16,
                  backgroundColor: const Color(0xFFE8F0F4),
                  child: Text(
                    party.name.isNotEmpty ? party.name[0] : '?',
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF5F7480)),
                  ),
                ),
                title: Text(party.name,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                subtitle: (party.phone ?? '').isNotEmpty
                    ? Text(party.phone!, style: const TextStyle(fontSize: 11))
                    : null,
                trailing: isZero
                    ? const Text('0.00',
                        style: TextStyle(fontSize: 12, color: Colors.grey))
                    : Text(
                        balance.toStringAsFixed(2),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isPositive ? Colors.red.shade400 : Colors.green.shade600,
                        ),
                      ),
              );
            },
            onSuggestionSelected: (dynamic party) {
              _searchController.text = party.name;
              widget.onSelected(party.id, party.name, _getBalance(party));
            },
            noItemsFoundBuilder: (_) => const Padding(
              padding: EdgeInsets.all(12),
              child: Text('لا يوجد نتائج', style: TextStyle(color: Colors.grey)),
            ),
            hideOnEmpty: false,
            hideSuggestionsOnKeyboardHide: true,
            
            animationDuration: Duration.zero,
          ),
        ),
        if (widget.onAddNew != null) ...[
          const SizedBox(width: 6),
          Tooltip(
            message: widget.partyType == PartyType.customer
                ? 'إضافة عميل جديد'
                : 'إضافة مورد جديد',
            child: InkWell(
              onTap: widget.onAddNew,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF5F8),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFD7E1E8)),
                ),
                child: const Icon(Icons.person_add_outlined,
                    color: Color(0xFF7F98A6)),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// Extension عشان selectAll تشتغل على TextEditingController
extension _SelectAll on TextEditingController {
  void selectAll() {
    if (text.isNotEmpty) {
      selection = TextSelection(baseOffset: 0, extentOffset: text.length);
    }
  }
}