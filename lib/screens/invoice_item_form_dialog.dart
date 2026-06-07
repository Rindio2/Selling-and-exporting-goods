import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/invoice_item.dart';
import '../models/product_catalog_item.dart';
import '../services/product_catalog_service.dart';
import '../utils/currency_formatter.dart';

class InvoiceItemFormDialog extends StatefulWidget {
  final InvoiceItem? item;

  const InvoiceItemFormDialog({super.key, this.item});

  @override
  State<InvoiceItemFormDialog> createState() => _InvoiceItemFormDialogState();
}

class _InvoiceItemFormDialogState extends State<InvoiceItemFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _productFocusNode = FocusNode();
  final _catalogService = ProductCatalogService();
  late TextEditingController _productController;
  late TextEditingController _quantityController;
  late TextEditingController _unitController;
  late TextEditingController _priceController;
  late TextEditingController _discountController;
  List<ProductCatalogItem> _catalogProducts = [];
  List<ProductCatalogItem> _selectedProductUnits = [];
  String? _selectedCatalogUnit;

  @override
  void initState() {
    super.initState();
    _productController = TextEditingController(
      text: widget.item?.productName ?? '',
    );
    _quantityController = TextEditingController(
      text: widget.item?.quantity.toString() ?? '',
    );
    _unitController = TextEditingController(text: widget.item?.unit ?? 'Cái');

    // Format giá nếu có giá trị cũ
    String priceText = '';
    if (widget.item?.pricePerUnit != null) {
      priceText = formatCurrency(widget.item!.pricePerUnit);
    }
    _priceController = TextEditingController(text: priceText);

    // Format giảm giá nếu có giá trị cũ
    String discountText = '';
    if (widget.item?.discount != null && widget.item!.discount > 0) {
      discountText = formatCurrency(widget.item!.discount);
    }
    _discountController = TextEditingController(text: discountText);
    _loadCatalogProducts();
    _productController.addListener(_syncCatalogUnitsFromProductText);
  }

  @override
  void dispose() {
    _productController.dispose();
    _productFocusNode.dispose();
    _quantityController.dispose();
    _unitController.dispose();
    _priceController.dispose();
    _discountController.dispose();
    super.dispose();
  }

  void _loadCatalogProducts() async {
    final products = await _catalogService.getAllProducts();
    if (!mounted) {
      return;
    }

    setState(() {
      _catalogProducts = products;
      final productName = _productController.text.trim().toLowerCase();
      _selectedProductUnits = _catalogProducts
          .where(
            (product) =>
                product.productName.trim().toLowerCase() == productName,
          )
          .toList();
    });
  }

  void _syncCatalogUnitsFromProductText() {
    final productName = _productController.text.trim().toLowerCase();
    final matches = _catalogProducts
        .where(
          (product) => product.productName.trim().toLowerCase() == productName,
        )
        .toList();

    if (!mounted) {
      _selectedProductUnits = matches;
      return;
    }

    setState(() {
      _selectedProductUnits = matches;
      if (matches.isEmpty) {
        _selectedCatalogUnit = null;
        return;
      }

      final currentUnit = _unitController.text.trim().toLowerCase();
      final hasCurrentUnit = matches.any(
        (product) => product.unit.trim().toLowerCase() == currentUnit,
      );
      _selectedCatalogUnit = hasCurrentUnit
          ? _unitController.text.trim()
          : null;
    });
  }

  void _applyCatalogProduct(ProductCatalogItem product) {
    setState(() {
      _productController.text = product.productName;
      _selectedProductUnits = _catalogProducts
          .where(
            (item) =>
                item.productName.trim().toLowerCase() ==
                product.productName.trim().toLowerCase(),
          )
          .toList();
      _selectedCatalogUnit = product.unit;
      _unitController.text = product.unit;
      _priceController.text = formatCurrency(product.price);
    });
  }

  void _applyCatalogUnit(String? unit) {
    if (unit == null) {
      return;
    }

    final selected = _selectedProductUnits.firstWhere(
      (product) => product.unit == unit,
      orElse: () => _selectedProductUnits.first,
    );

    setState(() {
      _selectedCatalogUnit = selected.unit;
      _unitController.text = selected.unit;
      _priceController.text = formatCurrency(selected.price);
    });
  }

  Iterable<ProductCatalogItem> _findProductOptions(String query) {
    final normalizedQuery = query.trim().toLowerCase();
    if (normalizedQuery.isEmpty) {
      return const Iterable<ProductCatalogItem>.empty();
    }

    final seenNames = <String>{};
    final options = <ProductCatalogItem>[];
    for (final product in _catalogProducts) {
      final normalizedName = product.productName.toLowerCase();
      if (!normalizedName.contains(normalizedQuery) ||
          seenNames.contains(normalizedName)) {
        continue;
      }

      seenNames.add(normalizedName);
      options.add(product);
      if (options.length >= 20) {
        break;
      }
    }

    return options;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      title: Text(widget.item == null ? 'Thêm Hàng' : 'Sửa Hàng'),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 360,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RawAutocomplete<ProductCatalogItem>(
                  textEditingController: _productController,
                  focusNode: _productFocusNode,
                  displayStringForOption: (option) => option.productName,
                  optionsBuilder: (textEditingValue) =>
                      _findProductOptions(textEditingValue.text),
                  onSelected: _applyCatalogProduct,
                  fieldViewBuilder:
                      (context, controller, focusNode, onFieldSubmitted) {
                        return TextFormField(
                          controller: controller,
                          focusNode: focusNode,
                          textInputAction: TextInputAction.next,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            labelText: 'Tên Hàng',
                            prefixIcon: Icon(Icons.inventory_2_outlined),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Nhập tên hàng';
                            }
                            return null;
                          },
                        );
                      },
                  optionsViewBuilder: (context, onSelected, options) {
                    return Align(
                      alignment: Alignment.topLeft,
                      child: Material(
                        elevation: 4,
                        borderRadius: BorderRadius.circular(8),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: 360,
                            maxHeight: 260,
                          ),
                          child: ListView.builder(
                            padding: EdgeInsets.zero,
                            shrinkWrap: true,
                            itemCount: options.length,
                            itemBuilder: (context, index) {
                              final option = options.elementAt(index);
                              return ListTile(
                                dense: true,
                                title: Text(option.productName),
                                subtitle: Text(
                                  '${option.unit} - ${formatCurrency(option.price)}₫',
                                ),
                                onTap: () => onSelected(option),
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _quantityController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Số Lượng',
                    prefixIcon: Icon(Icons.numbers),
                  ),
                  validator: (value) {
                    final quantity = int.tryParse(value ?? '');
                    if (quantity == null || quantity <= 0) {
                      return 'Số lượng phải lớn hơn 0';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                if (_selectedProductUnits.isEmpty)
                  TextFormField(
                    controller: _unitController,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Đơn Vị (thùng, chai, bịch, ...)',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                  )
                else
                  DropdownButtonFormField<String>(
                    initialValue: _selectedCatalogUnit,
                    decoration: const InputDecoration(
                      labelText: 'Đơn Vị',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    items: _selectedProductUnits
                        .map(
                          (product) => DropdownMenuItem(
                            value: product.unit,
                            child: Text(product.unit),
                          ),
                        )
                        .toList(),
                    onChanged: _applyCatalogUnit,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Chọn đơn vị'
                        : null,
                  ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _priceController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    CurrencyInputFormatter(),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Giá/Đơn Vị (VND)',
                    hintText: 'ví dụ: 450.000',
                    prefixIcon: Icon(Icons.sell_outlined),
                    suffixText: '₫',
                  ),
                  validator: (value) {
                    if (parseFormattedCurrency(value ?? '') <= 0) {
                      return 'Giá phải lớn hơn 0';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _discountController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    CurrencyInputFormatter(),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Giảm Giá (VND)',
                    hintText: 'ví dụ: 50.000',
                    prefixIcon: Icon(Icons.discount_outlined),
                    suffixText: '₫',
                  ),
                  validator: (value) {
                    final quantity =
                        int.tryParse(_quantityController.text) ?? 0;
                    final price = parseFormattedCurrency(_priceController.text);
                    final discount = parseFormattedCurrency(value ?? '');

                    if (discount < 0) {
                      return 'Giảm giá không hợp lệ';
                    }
                    if (discount > quantity * price) {
                      return 'Giảm giá không được lớn hơn thành tiền';
                    }
                    return null;
                  },
                ),
              ],
            ),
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

            final item = InvoiceItem(
              productName: _productController.text.trim(),
              quantity: int.parse(_quantityController.text),
              unit: _unitController.text.trim().isEmpty
                  ? 'Cái'
                  : _unitController.text.trim(),
              pricePerUnit: parseFormattedCurrency(_priceController.text),
              discount: parseFormattedCurrency(_discountController.text),
            );

            Navigator.pop(context, item);
          },
          icon: const Icon(Icons.check),
          label: const Text('Lưu'),
        ),
      ],
    );
  }
}
