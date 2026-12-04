import 'package:dobrak_mandiri_app/core/constants/app_constants.dart';
import 'package:dobrak_mandiri_app/core/theme/app_theme.dart';
import 'package:dobrak_mandiri_app/data/models/product.dart';
import 'package:dobrak_mandiri_app/providers/inventory_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Dialog form tambah atau edit produk inventaris PT. Dobrak Mandiri.
class ProductFormDialog extends StatefulWidget {
  const ProductFormDialog({
    super.key,
    this.existingProduct,
  });

  final Product? existingProduct;

  @override
  State<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _skuController;
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _stockController;
  late final TextEditingController _minStockController;
  late final TextEditingController _locationController;

  final _nameFocus = FocusNode();
  final _priceFocus = FocusNode();
  final _stockFocus = FocusNode();
  final _minStockFocus = FocusNode();
  final _locationFocus = FocusNode();

  late String _selectedCategory;
  late String _selectedUnit;
  late List<String> _categoryOptions;
  late List<String> _unitOptions;

  String? _submitError;
  String? _skuServerError;

  bool get _isEditing => widget.existingProduct != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingProduct;
    final providerCategories = context.read<InventoryProvider>().categories;

    _categoryOptions = {
      ...AppConstants.defaultCategories,
      ...providerCategories,
      if (existing != null) existing.category,
    }.toList();

    _unitOptions = {
      ...AppConstants.defaultUnits,
      if (existing != null) existing.unit,
    }.toList();

    _selectedCategory = existing?.category ?? _categoryOptions.first;
    _selectedUnit = existing?.unit ?? _unitOptions.first;

    _skuController = TextEditingController(
      text: existing?.sku ??
          'SKU-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
    );
    _nameController = TextEditingController(text: existing?.name ?? '');
    _priceController = TextEditingController(
      text: existing != null ? existing.price.toStringAsFixed(0) : '',
    );
    _stockController = TextEditingController(
      text: existing != null ? '${existing.stock}' : '0',
    );
    _minStockController = TextEditingController(
      text: '${existing?.minStock ?? AppConstants.defaultMinStock}',
    );
    _locationController = TextEditingController(
      text: existing?.location ?? 'Gudang Utama',
    );
  }

  @override
  void dispose() {
    _skuController.dispose();
    _nameController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _minStockController.dispose();
    _locationController.dispose();
    _nameFocus.dispose();
    _priceFocus.dispose();
    _stockFocus.dispose();
    _minStockFocus.dispose();
    _locationFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _submitError = null;
      _skuServerError = null;
    });
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final provider = context.read<InventoryProvider>();
    final product = Product(
      id: widget.existingProduct?.id ?? 0,
      sku: _skuController.text.trim(),
      name: _nameController.text.trim(),
      category: _selectedCategory,
      price: double.parse(_priceController.text.replaceAll('.', '').trim()),
      stock: int.parse(_stockController.text.trim()),
      minStock: int.parse(_minStockController.text.trim()),
      location: _locationController.text.trim().isEmpty
          ? 'Gudang Utama'
          : _locationController.text.trim(),
      unit: _selectedUnit,
    );

    final result = _isEditing
        ? await provider.updateProduct(product)
        : await provider.addProduct(product);

    if (!mounted) return;

    if (result.isSuccess) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
    } else {
      final isSkuError = result.message.toLowerCase().contains('sku');
      setState(() {
        _submitError = result.message;
        _skuServerError = isSkuError ? result.message : null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final isMutating = context.watch<InventoryProvider>().isMutating;

    return AlertDialog(
      title: Text(_isEditing ? 'Edit Data Produk' : 'Tambah Barang Baru'),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 420,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _skuController,
                  enabled: !isMutating,
                  textInputAction: TextInputAction.next,
                  onFieldSubmitted: (_) =>
                      FocusScope.of(context).requestFocus(_nameFocus),
                  decoration: InputDecoration(
                    labelText: 'Kode SKU',
                    errorText: _skuServerError,
                  ),
                  onChanged: (_) {
                    if (_skuServerError != null || _submitError != null) {
                      setState(() {
                        _skuServerError = null;
                        _submitError = null;
                      });
                    }
                  },
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'SKU wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nameController,
                  focusNode: _nameFocus,
                  enabled: !isMutating,
                  textInputAction: TextInputAction.next,
                  onFieldSubmitted: (_) =>
                      FocusScope.of(context).requestFocus(_priceFocus),
                  decoration: const InputDecoration(labelText: 'Nama Produk'),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Nama wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _selectedCategory,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                  items: _categoryOptions
                      .map(
                        (cat) => DropdownMenuItem(value: cat, child: Text(cat)),
                      )
                      .toList(),
                  onChanged: isMutating
                      ? null
                      : (v) {
                          if (v != null) setState(() => _selectedCategory = v);
                        },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _priceController,
                        focusNode: _priceFocus,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        onFieldSubmitted: (_) =>
                            FocusScope.of(context).requestFocus(_stockFocus),
                        enabled: !isMutating,
                        decoration:
                            const InputDecoration(labelText: 'Harga Jual (Rp)'),
                        validator: (v) {
                          final parsed = double.tryParse(
                            (v ?? '').replaceAll('.', '').trim(),
                          );
                          if (parsed == null || parsed < 0) {
                            return 'Harga tidak valid';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedUnit,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Satuan'),
                        items: _unitOptions
                            .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                            .toList(),
                        onChanged: isMutating
                            ? null
                            : (v) {
                                if (v != null) setState(() => _selectedUnit = v);
                              },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _stockController,
                        focusNode: _stockFocus,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        onFieldSubmitted: (_) =>
                            FocusScope.of(context).requestFocus(_minStockFocus),
                        enabled: !isMutating,
                        decoration:
                            const InputDecoration(labelText: 'Stok Saat Ini'),
                        validator: (v) {
                          final parsed = int.tryParse((v ?? '').trim());
                          if (parsed == null || parsed < 0) {
                            return 'Stok >= 0';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _minStockController,
                        focusNode: _minStockFocus,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        onFieldSubmitted: (_) =>
                            FocusScope.of(context).requestFocus(_locationFocus),
                        enabled: !isMutating,
                        decoration:
                            const InputDecoration(labelText: 'Batas Minimum'),
                        validator: (v) {
                          final parsed = int.tryParse((v ?? '').trim());
                          if (parsed == null || parsed < 0) {
                            return 'Min >= 0';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _locationController,
                  focusNode: _locationFocus,
                  enabled: !isMutating,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) {
                    if (!isMutating) _submit();
                  },
                  decoration: const InputDecoration(
                    labelText: 'Lokasi Rak / Gudang',
                    hintText: 'Contoh: Gudang Utama',
                  ),
                ),
                if (_submitError != null && _skuServerError == null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: c.dangerBg,
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      border: Border.all(color: c.danger),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: c.danger,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _submitError!,
                            style: TextStyle(
                              fontSize: 12,
                              color: c.danger,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: isMutating ? null : () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: c.mutedInk),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: isMutating ? null : _submit,
          child: isMutating
              ? SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    color: c.onBrand,
                    strokeWidth: 2,
                  ),
                )
              : Text(_isEditing ? 'Simpan Perubahan' : 'Simpan Barang'),
        ),
      ],
    );
  }
}
