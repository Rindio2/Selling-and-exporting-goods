import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/invoice.dart';
import '../services/excel_export_service.dart';
import '../services/invoice_service.dart';
import '../utils/currency_formatter.dart';
import '../widgets/brand_logo.dart';
import 'add_invoice_screen.dart';

class InvoiceListScreen extends StatefulWidget {
  const InvoiceListScreen({super.key});

  @override
  State<InvoiceListScreen> createState() => _InvoiceListScreenState();
}

class _InvoiceListScreenState extends State<InvoiceListScreen> {
  final InvoiceService _invoiceService = InvoiceService();
  final ExcelExportService _excelService = ExcelExportService();
  late Future<List<Invoice>> _invoicesFuture;
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadInvoices();
  }

  void _loadInvoices() {
    setState(() {
      _invoicesFuture = _invoiceService.getInvoicesByDate(_selectedDate);
    });
  }

  bool get _isToday {
    return _isSameDate(_selectedDate, DateTime.now());
  }

  String get _selectedDateLabel {
    if (_isToday) {
      return 'Hôm nay';
    }
    return DateFormat('dd/MM/yyyy').format(_selectedDate);
  }

  bool _isSameDate(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }

  void _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked == null || !mounted) {
      return;
    }

    setState(() {
      _selectedDate = DateTime(picked.year, picked.month, picked.day);
      _invoicesFuture = _invoiceService.getInvoicesByDate(_selectedDate);
    });
  }

  void _selectToday() {
    final now = DateTime.now();
    setState(() {
      _selectedDate = DateTime(now.year, now.month, now.day);
      _invoicesFuture = _invoiceService.getInvoicesByDate(_selectedDate);
    });
  }

  void _deleteInvoice(String id) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xác Nhận Xóa'),
        content: const Text('Bạn có chắc chắn muốn xóa bill này?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () async {
              await _invoiceService.deleteInvoice(id);
              if (!dialogContext.mounted) {
                return;
              }
              Navigator.pop(dialogContext);
              if (!mounted) {
                return;
              }
              _loadInvoices();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Xóa bill thành công')),
              );
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
  }

  void _deleteAllInvoices() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xác Nhận Xóa Theo Ngày'),
        content: Text(
          'Bạn có chắc chắn muốn xóa tất cả bill ngày ${DateFormat('dd/MM/yyyy').format(_selectedDate)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () async {
              await _invoiceService.deleteInvoicesByDate(_selectedDate);
              if (!dialogContext.mounted) {
                return;
              }
              Navigator.pop(dialogContext);
              if (!mounted) {
                return;
              }
              _loadInvoices();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Xóa bill theo ngày thành công')),
              );
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
  }

  void _editInvoice(Invoice invoice) async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => AddInvoiceScreen(invoice: invoice),
      ),
    );

    if (updated == true && mounted) {
      _loadInvoices();
    }
  }

  void _exportToExcel(List<Invoice> invoices) async {
    if (invoices.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Không có bill để xuất')));
      return;
    }

    try {
      final filePath = await _excelService.exportInvoicesToExcel(
        invoices,
        reportDate: _selectedDate,
      );
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Xuất file thành công: $filePath')),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Lỗi xuất file: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: BrandTitle(
          title: _isToday ? 'Danh Sách Bill Hôm Nay' : 'Danh Sách Bill',
        ),
        actions: [
          IconButton(
            tooltip: 'Làm mới',
            onPressed: _loadInvoices,
            icon: const Icon(Icons.refresh),
          ),
          PopupMenuButton<String>(
            tooltip: 'Tùy chọn',
            onSelected: (value) {
              if (value == 'export') {
                _invoicesFuture.then((invoices) => _exportToExcel(invoices));
              } else if (value == 'deleteAll') {
                _deleteAllInvoices();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'export', child: Text('Xuất Excel')),
              PopupMenuItem(value: 'deleteAll', child: Text('Xóa Ngày Này')),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<List<Invoice>>(
          future: _invoicesFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(child: Text('Lỗi: ${snapshot.error}'));
            }

            final invoices = snapshot.data ?? [];

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _DateFilterBar(
                        label: _selectedDateLabel,
                        dateText: DateFormat(
                          'dd/MM/yyyy',
                        ).format(_selectedDate),
                        isToday: _isToday,
                        onPickDate: _pickDate,
                        onSelectToday: _selectToday,
                      ),
                      const SizedBox(height: 14),
                      _InvoiceStats(invoices: invoices),
                      const SizedBox(height: 14),
                      if (invoices.isEmpty)
                        const _EmptyInvoices()
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: invoices.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            return _InvoiceCard(
                              invoice: invoices[index],
                              onEdit: () => _editInvoice(invoices[index]),
                              onDelete: () =>
                                  _deleteInvoice(invoices[index].id),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DateFilterBar extends StatelessWidget {
  const _DateFilterBar({
    required this.label,
    required this.dateText,
    required this.isToday,
    required this.onPickDate,
    required this.onSelectToday,
  });

  final String label;
  final String dateText;
  final bool isToday;
  final VoidCallback onPickDate;
  final VoidCallback onSelectToday;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 560;
            final info = Row(
              children: [
                Icon(Icons.calendar_month_outlined, color: colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(
                          color: Color(0xFF111827),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        dateText,
                        style: const TextStyle(color: Color(0xFF6B7280)),
                      ),
                    ],
                  ),
                ),
              ],
            );
            final actions = Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: onPickDate,
                  icon: const Icon(Icons.event),
                  label: const Text('Chọn ngày'),
                ),
                if (!isToday)
                  TextButton.icon(
                    onPressed: onSelectToday,
                    icon: const Icon(Icons.today),
                    label: const Text('Hôm nay'),
                  ),
              ],
            );

            if (isNarrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  info,
                  const SizedBox(height: 12),
                  Align(alignment: Alignment.centerLeft, child: actions),
                ],
              );
            }

            return Row(
              children: [
                Expanded(child: info),
                const SizedBox(width: 12),
                actions,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _InvoiceStats extends StatelessWidget {
  const _InvoiceStats({required this.invoices});

  final List<Invoice> invoices;

  @override
  Widget build(BuildContext context) {
    final grandTotal = invoices.fold<double>(
      0,
      (sum, invoice) => sum + invoice.totalPrice,
    );
    final totalItems = invoices.fold<int>(
      0,
      (sum, invoice) => sum + invoice.items.length,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 640;
        final tiles = [
          _StatTile(
            label: 'Tổng Bill',
            value: '${invoices.length}',
            icon: Icons.receipt_long_outlined,
          ),
          _StatTile(
            label: 'Tổng Hàng',
            value: '$totalItems',
            icon: Icons.inventory_2_outlined,
          ),
          _StatTile(
            label: 'Tổng Tiền',
            value: '${formatCurrency(grandTotal)}₫',
            icon: Icons.payments_outlined,
            emphasized: true,
          ),
        ];

        if (isNarrow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < tiles.length; i++) ...[
                tiles[i],
                if (i != tiles.length - 1) const SizedBox(height: 10),
              ],
            ],
          );
        }

        return Row(
          children: [
            for (var i = 0; i < tiles.length; i++) ...[
              Expanded(child: tiles[i]),
              if (i != tiles.length - 1) const SizedBox(width: 10),
            ],
          ],
        );
      },
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final color = emphasized
        ? Theme.of(context).colorScheme.secondary
        : Theme.of(context).colorScheme.primary;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: Color(0xFF6B7280),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      value,
                      style: TextStyle(
                        color: color,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InvoiceCard extends StatelessWidget {
  const _InvoiceCard({
    required this.invoice,
    required this.onEdit,
    required this.onDelete,
  });

  final Invoice invoice;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final timeFormat = DateFormat('HH:mm');
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        title: Text(
          invoice.buyerName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(timeFormat.format(invoice.createdAt)),
              Text('${invoice.items.length} dòng hàng'),
            ],
          ),
        ),
        trailing: SizedBox(
          width: 138,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${formatCurrency(invoice.totalPrice)}₫',
                    style: TextStyle(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Tùy chọn',
                icon: const Icon(Icons.more_vert),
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
            ],
          ),
        ),
        children: [
          const Divider(height: 1),
          const SizedBox(height: 8),
          ...invoice.items.map(
            (item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.productName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${item.quantity} ${item.unit} x ${formatCurrency(item.pricePerUnit)}₫',
                          style: const TextStyle(color: Color(0xFF6B7280)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (item.discount > 0)
                        Text(
                          'Giảm ${formatCurrency(item.discount)}₫',
                          style: const TextStyle(
                            color: Color(0xFFB45309),
                            fontSize: 12,
                          ),
                        ),
                      Text(
                        '${formatCurrency(item.totalPrice)}₫',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyInvoices extends StatelessWidget {
  const _EmptyInvoices();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 46),
        child: Column(
          children: const [
            Icon(Icons.receipt_long, size: 48, color: Color(0xFF9CA3AF)),
            SizedBox(height: 12),
            Text(
              'Chưa có bill trong ngày',
              style: TextStyle(
                color: Color(0xFF6B7280),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
