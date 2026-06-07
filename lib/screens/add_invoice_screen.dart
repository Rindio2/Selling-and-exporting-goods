import 'package:flutter/material.dart';
import '../models/invoice.dart';
import '../models/invoice_item.dart';
import '../services/invoice_service.dart';
import '../utils/currency_formatter.dart';
import '../widgets/brand_logo.dart';
import 'invoice_item_form_dialog.dart';

class AddInvoiceScreen extends StatefulWidget {
  const AddInvoiceScreen({super.key, this.invoice});

  final Invoice? invoice;

  @override
  State<AddInvoiceScreen> createState() => _AddInvoiceScreenState();
}

class _AddInvoiceScreenState extends State<AddInvoiceScreen> {
  final TextEditingController _buyerController = TextEditingController();
  final List<InvoiceItem> _items = [];
  final InvoiceService _invoiceService = InvoiceService();

  bool get _isEditing => widget.invoice != null;

  @override
  void initState() {
    super.initState();
    final invoice = widget.invoice;
    if (invoice != null) {
      _buyerController.text = invoice.buyerName;
      _items.addAll(invoice.items);
    }
  }

  @override
  void dispose() {
    _buyerController.dispose();
    super.dispose();
  }

  void _addItem() async {
    final result = await showDialog<InvoiceItem>(
      context: context,
      builder: (context) => const InvoiceItemFormDialog(),
    );

    if (result != null) {
      setState(() {
        _items.add(result);
      });
    }
  }

  void _editItem(int index) async {
    final result = await showDialog<InvoiceItem>(
      context: context,
      builder: (context) => InvoiceItemFormDialog(item: _items[index]),
    );

    if (result != null) {
      setState(() {
        _items[index] = result;
      });
    }
  }

  void _deleteItem(int index) {
    setState(() {
      _items.removeAt(index);
    });
  }

  double _getSubtotal() {
    return _items.fold(
      0,
      (sum, item) => sum + item.quantity * item.pricePerUnit,
    );
  }

  double _getGrandTotal() {
    return _items.fold(0, (sum, item) => sum + item.totalPrice);
  }

  double _getTotalDiscount() {
    return _items.fold(0, (sum, item) => sum + item.discount);
  }

  int _getTotalQuantity() {
    return _items.fold(0, (sum, item) => sum + item.quantity);
  }

  void _saveInvoice() async {
    FocusScope.of(context).unfocus();

    if (_buyerController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập tên khách hàng')),
      );
      return;
    }

    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng thêm ít nhất 1 hàng')),
      );
      return;
    }

    final invoice = Invoice(
      id:
          widget.invoice?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      buyerName: _buyerController.text.trim(),
      items: List.of(_items),
      createdAt: widget.invoice?.createdAt ?? DateTime.now(),
      totalDiscount: _getTotalDiscount(),
    );

    try {
      if (_isEditing) {
        await _invoiceService.updateInvoice(invoice);
      } else {
        await _invoiceService.saveInvoice(invoice);
      }

      if (!mounted) {
        return;
      }

      if (_isEditing) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cập nhật bill thành công')),
        );
        Navigator.pop(context, true);
        return;
      }

      setState(() {
        _buyerController.clear();
        _items.clear();
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Lưu bill thành công')));
    } catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Lỗi lưu bill: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: BrandTitle(title: _isEditing ? 'Sửa Bill' : 'Tạo Bill Mới'),
        actions: [
          IconButton(
            tooltip: 'Thêm hàng',
            onPressed: _addItem,
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 900;
            final invoiceContent = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _CustomerSection(controller: _buyerController),
                const SizedBox(height: 14),
                _ItemsSection(
                  items: _items,
                  onAdd: _addItem,
                  onEdit: _editItem,
                  onDelete: _deleteItem,
                ),
              ],
            );
            final summary = _SummaryPanel(
              subtotal: _getSubtotal(),
              discount: _getTotalDiscount(),
              total: _getGrandTotal(),
              itemLines: _items.length,
              quantity: _getTotalQuantity(),
              onSave: _saveInvoice,
              saveLabel: _isEditing ? 'Cập Nhật Bill' : 'Lưu Bill',
            );

            final content = isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 7, child: invoiceContent),
                      const SizedBox(width: 16),
                      Expanded(flex: 3, child: summary),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      invoiceContent,
                      const SizedBox(height: 14),
                      summary,
                    ],
                  );

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: content,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CustomerSection extends StatelessWidget {
  const _CustomerSection({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionHeader(
              icon: Icons.person_outline,
              title: 'Khách hàng',
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Tên Khách Hàng',
                prefixIcon: Icon(Icons.account_circle_outlined),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ItemsSection extends StatelessWidget {
  const _ItemsSection({
    required this.items,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  final List<InvoiceItem> items;
  final VoidCallback onAdd;
  final ValueChanged<int> onEdit;
  final ValueChanged<int> onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: _SectionHeader(
                    icon: Icons.inventory_2_outlined,
                    title: 'Chi Tiết Hàng Hóa',
                  ),
                ),
                FilledButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add),
                  label: const Text('Thêm Hàng'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (items.isEmpty)
              const _EmptyItems()
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final item = items[index];
                  return _InvoiceItemRow(
                    item: item,
                    index: index,
                    onEdit: () => onEdit(index),
                    onDelete: () => onDelete(index),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _InvoiceItemRow extends StatelessWidget {
  const _InvoiceItemRow({
    required this.item,
    required this.index,
    required this.onEdit,
    required this.onDelete,
  });

  final InvoiceItem item;
  final int index;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colorScheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${index + 1}',
              style: TextStyle(
                color: colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  children: [
                    Text(
                      '${item.quantity} ${item.unit}',
                      style: const TextStyle(color: Color(0xFF6B7280)),
                    ),
                    Text(
                      '${formatCurrency(item.pricePerUnit)}₫/đv',
                      style: const TextStyle(color: Color(0xFF6B7280)),
                    ),
                    if (item.discount > 0)
                      Text(
                        'Giảm ${formatCurrency(item.discount)}₫',
                        style: const TextStyle(color: Color(0xFFB45309)),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${formatCurrency(item.totalPrice)}₫',
                style: TextStyle(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(
                width: 40,
                height: 36,
                child: PopupMenuButton<String>(
                  tooltip: 'Tùy chọn',
                  icon: const Icon(Icons.more_horiz),
                  onSelected: (value) {
                    if (value == 'edit') {
                      onEdit();
                    } else if (value == 'delete') {
                      onDelete();
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'edit', child: Text('Sửa')),
                    PopupMenuItem(value: 'delete', child: Text('Xóa')),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryPanel extends StatelessWidget {
  const _SummaryPanel({
    required this.subtotal,
    required this.discount,
    required this.total,
    required this.itemLines,
    required this.quantity,
    required this.onSave,
    required this.saveLabel,
  });

  final double subtotal;
  final double discount;
  final double total;
  final int itemLines;
  final int quantity;
  final VoidCallback onSave;
  final String saveLabel;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _SectionHeader(
              icon: Icons.payments_outlined,
              title: 'Thanh toán',
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _MetricTile(label: 'Dòng hàng', value: '$itemLines'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricTile(label: 'Số lượng', value: '$quantity'),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _AmountLine(label: 'Tạm tính', value: subtotal),
            const SizedBox(height: 10),
            _AmountLine(label: 'Giảm giá', value: discount),
            const Divider(height: 26),
            Text(
              'TỔNG TIỀN',
              style: TextStyle(
                color: colorScheme.secondary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                '${formatCurrency(total)}₫',
                style: const TextStyle(
                  color: Color(0xFF111827),
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onSave,
              icon: const Icon(Icons.save_outlined),
              label: Text(saveLabel),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Color(0xFF111827),
            ),
          ),
        ],
      ),
    );
  }
}

class _AmountLine extends StatelessWidget {
  const _AmountLine({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Color(0xFF6B7280))),
        Text(
          '${formatCurrency(value)}₫',
          style: const TextStyle(
            color: Color(0xFF111827),
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF111827),
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyItems extends StatelessWidget {
  const _EmptyItems();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 34),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Column(
        children: [
          Icon(Icons.inventory_2_outlined, size: 38, color: Color(0xFF9CA3AF)),
          SizedBox(height: 10),
          Text(
            'Chưa có hàng hóa',
            style: TextStyle(
              color: Color(0xFF6B7280),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
