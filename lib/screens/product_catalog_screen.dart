import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../models/product_catalog_item.dart';
import '../services/product_catalog_service.dart';
import '../utils/currency_formatter.dart';
import '../widgets/brand_logo.dart';

class ProductCatalogScreen extends StatefulWidget {
  const ProductCatalogScreen({super.key});

  @override
  State<ProductCatalogScreen> createState() => _ProductCatalogScreenState();
}

class _ProductCatalogScreenState extends State<ProductCatalogScreen> {
  final ProductCatalogService _catalogService = ProductCatalogService();
  final TextEditingController _searchController = TextEditingController();
  late Future<List<ProductCatalogItem>> _productsFuture;
  String _searchText = '';

  @override
  void initState() {
    super.initState();
    _loadProducts();
    _searchController.addListener(() {
      setState(() {
        _searchText = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _loadProducts() {
    _productsFuture = _catalogService.getAllProducts();
  }

  void _refreshProducts() {
    setState(_loadProducts);
  }

  void _importExcel() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
      withData: true,
    );
    final bytes = result?.files.single.bytes;
    if (bytes == null) {
      return;
    }

    try {
      final result = await _catalogService.importFromExcelBytes(bytes);
      if (!mounted) {
        return;
      }
      _refreshProducts();
      if (result.savedCount == 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('không có trường thông tin cần lưu')),
        );
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Đã đọc ${result.parsedRows} dòng. Lưu ${result.savedCount} sản phẩm, bỏ qua ${result.skippedCount}.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Lỗi import Excel: $e')));
    }
  }

  void _editProduct([ProductCatalogItem? product]) async {
    final result = await showDialog<ProductCatalogItem>(
      context: context,
      builder: (context) => ProductCatalogFormDialog(product: product),
    );
    if (result == null) {
      return;
    }

    await _catalogService.saveProduct(result);
    if (!mounted) {
      return;
    }
    _refreshProducts();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          product == null ? 'Đã thêm sản phẩm' : 'Đã cập nhật sản phẩm',
        ),
      ),
    );
  }

  void _deleteProduct(ProductCatalogItem product) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa sản phẩm'),
        content: Text(
          'Xóa "${product.productName}" (${product.unit}) khỏi kho?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () async {
              await _catalogService.deleteProduct(product.id);
              if (!dialogContext.mounted) {
                return;
              }
              Navigator.pop(dialogContext);
              if (!mounted) {
                return;
              }
              _refreshProducts();
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('Đã xóa sản phẩm')));
            },
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
  }

  void _deleteAllProducts() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa dữ liệu đã import'),
        content: const Text(
          'Bạn có chắc chắn muốn xóa toàn bộ kho sản phẩm để import file Excel mới?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () async {
              await _catalogService.deleteAllProducts();
              if (!dialogContext.mounted) {
                return;
              }
              Navigator.pop(dialogContext);
              if (!mounted) {
                return;
              }
              _searchController.clear();
              _refreshProducts();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Đã xóa dữ liệu kho sản phẩm')),
              );
            },
            child: const Text('Xóa tất cả'),
          ),
        ],
      ),
    );
  }

  List<ProductCatalogItem> _filterProducts(List<ProductCatalogItem> products) {
    if (_searchText.isEmpty) {
      return products;
    }

    return products.where((product) {
      return product.productName.toLowerCase().contains(_searchText) ||
          product.unit.toLowerCase().contains(_searchText);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const BrandTitle(title: 'Kho Sản Phẩm'),
        actions: [
          IconButton(
            tooltip: 'Import Excel',
            onPressed: _importExcel,
            icon: const Icon(Icons.upload_file),
          ),
          IconButton(
            tooltip: 'Xóa dữ liệu đã import',
            onPressed: _deleteAllProducts,
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
          IconButton(
            tooltip: 'Thêm sản phẩm',
            onPressed: () => _editProduct(),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<List<ProductCatalogItem>>(
          future: _productsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final products = _filterProducts(snapshot.data ?? []);
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _CatalogToolbar(
                        controller: _searchController,
                        total: snapshot.data?.length ?? 0,
                        onImport: _importExcel,
                        onClear: _deleteAllProducts,
                        onAdd: () => _editProduct(),
                      ),
                      const SizedBox(height: 14),
                      if (products.isEmpty)
                        const _EmptyCatalog()
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: products.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            return _ProductCatalogCard(
                              product: products[index],
                              index: index + 1,
                              onEdit: () => _editProduct(products[index]),
                              onDelete: () => _deleteProduct(products[index]),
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

class ProductCatalogFormDialog extends StatefulWidget {
  const ProductCatalogFormDialog({super.key, this.product});

  final ProductCatalogItem? product;

  @override
  State<ProductCatalogFormDialog> createState() =>
      _ProductCatalogFormDialogState();
}

class _ProductCatalogFormDialogState extends State<ProductCatalogFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _unitController;
  late final TextEditingController _priceController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.product?.productName ?? '',
    );
    _unitController = TextEditingController(text: widget.product?.unit ?? '');
    _priceController = TextEditingController(
      text: widget.product == null ? '' : formatCurrency(widget.product!.price),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _unitController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  String _createId(String productName, String unit) {
    return '${productName.trim().toLowerCase()}_${unit.trim().toLowerCase()}'
        .replaceAll(RegExp(r'[^a-z0-9à-ỹ_]+', caseSensitive: false), '-');
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.product == null ? 'Thêm sản phẩm' : 'Sửa sản phẩm'),
      content: SizedBox(
        width: 380,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Tên hàng',
                  prefixIcon: Icon(Icons.inventory_2_outlined),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Nhập tên hàng'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _unitController,
                decoration: const InputDecoration(
                  labelText: 'ĐVT',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Nhập ĐVT' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _priceController,
                keyboardType: TextInputType.number,
                inputFormatters: [CurrencyInputFormatter()],
                decoration: const InputDecoration(
                  labelText: 'Giá bán',
                  prefixIcon: Icon(Icons.sell_outlined),
                  suffixText: '₫',
                ),
                validator: (value) => parseFormattedCurrency(value ?? '') <= 0
                    ? 'Giá phải lớn hơn 0'
                    : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        FilledButton.icon(
          onPressed: () {
            if (!_formKey.currentState!.validate()) {
              return;
            }

            final productName = _nameController.text.trim();
            final unit = _unitController.text.trim();
            Navigator.pop(
              context,
              ProductCatalogItem(
                id: widget.product?.id ?? _createId(productName, unit),
                productName: productName,
                unit: unit,
                price: parseFormattedCurrency(_priceController.text),
              ),
            );
          },
          icon: const Icon(Icons.check),
          label: const Text('Lưu'),
        ),
      ],
    );
  }
}

class _CatalogToolbar extends StatelessWidget {
  const _CatalogToolbar({
    required this.controller,
    required this.total,
    required this.onImport,
    required this.onClear,
    required this.onAdd,
  });

  final TextEditingController controller;
  final int total;
  final VoidCallback onImport;
  final VoidCallback onClear;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isCompact = constraints.maxWidth < 560;
            final countText = Text(
              '$total sản phẩm trong kho',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: Color(0xFF111827),
              ),
            );
            final actions = Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: isCompact ? WrapAlignment.start : WrapAlignment.end,
              children: [
                FilledButton.icon(
                  onPressed: onImport,
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Import Excel'),
                ),
                OutlinedButton.icon(
                  onPressed: onClear,
                  icon: const Icon(Icons.delete_sweep_outlined),
                  label: const Text('Xóa dữ liệu'),
                ),
                IconButton.filledTonal(
                  tooltip: 'Thêm sản phẩm',
                  onPressed: onAdd,
                  icon: const Icon(Icons.add),
                ),
              ],
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isCompact) ...[
                  countText,
                  const SizedBox(height: 12),
                  actions,
                ] else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: countText),
                      const SizedBox(width: 12),
                      actions,
                    ],
                  ),
                const SizedBox(height: 14),
                TextField(
                  controller: controller,
                  decoration: const InputDecoration(
                    labelText: 'Tìm tên hàng hoặc ĐVT',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ProductCatalogCard extends StatelessWidget {
  const _ProductCatalogCard({
    required this.product,
    required this.onEdit,
    required this.onDelete,
    required this.index,
  });

  final ProductCatalogItem product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final int index;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 40,
              alignment: Alignment.center,
              child: Text(
                '$index',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF6B7280),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.productName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'ĐVT: ${product.unit}',
                    style: const TextStyle(color: Color(0xFF6B7280)),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '${formatCurrency(product.price)}₫',
              style: TextStyle(
                color: colorScheme.primary,
                fontWeight: FontWeight.w900,
              ),
            ),
            PopupMenuButton<String>(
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
    );
  }
}

class _EmptyCatalog extends StatelessWidget {
  const _EmptyCatalog();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 46),
        child: Column(
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 48,
              color: Color(0xFF9CA3AF),
            ),
            SizedBox(height: 12),
            Text(
              'Chưa có dữ liệu sản phẩm',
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
