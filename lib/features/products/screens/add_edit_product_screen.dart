import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/models/product.dart';
import '../../../core/models/category.dart';
import '../../../core/providers/inventory_provider.dart';
import '../../../core/services/category_service.dart';
import '../../../core/utils/snackbar_utils.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/widgets/barcode_scanner_view.dart';
import '../../../core/widgets/text_input_dialog.dart';

/// Add/Edit Product Screen - Layar tambah/edit produk
class AddEditProductScreen extends StatefulWidget {
  final Product? product;

  const AddEditProductScreen({super.key, this.product});

  @override
  State<AddEditProductScreen> createState() => _AddEditProductScreenState();
}

class _AddEditProductScreenState extends State<AddEditProductScreen> {
  final CategoryService _categoryService = CategoryService();
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _stockController = TextEditingController();
  final TextEditingController _discountController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();

  List<Category> _categories = [];
  String? _selectedCategoryId;
  String? _imagePath;
  bool _isLoading = false;
  bool _isLoadingCategories = true;
  final ImagePicker _picker = ImagePicker();

  // Format mata uang Rupiah
  final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: '',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _retrieveLostImageIfAny();
    _codeController.addListener(_onCodeChanged);
    _nameController.addListener(_onNameChanged);

    if (widget.product != null) {
      _nameController.text = widget.product!.name;
      _priceController.text = _currencyFormat.format(
        widget.product!.price.toInt(),
      );
      _stockController.text = widget.product!.stock.toString();
      _discountController.text = widget.product!.discount.toStringAsFixed(0);
      _selectedCategoryId = widget.product!.categoryId;
      _imagePath = widget.product!.imagePath;
      _codeController.text = widget.product!.code ?? '';
    }
  }

  @override
  void dispose() {
    _nameController.removeListener(_onNameChanged);
    _nameController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _discountController.dispose();
    _codeController.removeListener(_onCodeChanged);
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      _categories = await _categoryService.getAllCategories();
    } catch (e) {
      if (!mounted) return;
      SnackBarUtils.showError(context, 'Error loading categories: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingCategories = false;
        });
      }
    }
  }

  /// Menampilkan dialog untuk memilih sumber gambar (Kamera atau Galeri)
  Future<void> _showImageSourceDialog() async {
    await showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Pilih Sumber Gambar',
                  style: Theme.of(
                    ctx,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildImageSourceOption(
                      context: ctx,
                      icon: Icons.camera_alt_rounded,
                      label: 'Kamera',
                      onTap: () {
                        Navigator.pop(ctx);
                        _pickImage(ImageSource.camera);
                      },
                    ),
                    _buildImageSourceOption(
                      context: ctx,
                      icon: Icons.photo_library_rounded,
                      label: 'Galeri',
                      onTap: () {
                        Navigator.pop(ctx);
                        _pickImage(ImageSource.gallery);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildImageSourceOption({
    required BuildContext context,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 100,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: colorScheme.primaryContainer.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colorScheme.primary.withValues(alpha: 0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: colorScheme.primary),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Pulihkan foto jika Android menghentikan Activity sementara saat aplikasi kamera dibuka
  Future<void> _retrieveLostImageIfAny() async {
    if (!Platform.isAndroid) return;
    try {
      final response = await _picker.retrieveLostData();
      if (response.isEmpty || response.file == null) return;
      final savedPath = await _persistPickedImage(response.file!);
      if (mounted) {
        setState(() => _imagePath = savedPath);
      }
    } catch (_) {}
  }

  /// Salin langsung file gambar hasil native resize image_picker (instan <5ms, bebas ANR & OOM)
  Future<String> _persistPickedImage(XFile pickedFile) async {
    final appDir = await getApplicationDocumentsDirectory();
    final productsDir = Directory(path.join(appDir.path, 'products'));
    if (!await productsDir.exists()) {
      await productsDir.create(recursive: true);
    }

    final ext = path.extension(pickedFile.path).toLowerCase();
    final safeExt = (ext == '.png' || ext == '.webp' || ext == '.jpeg' || ext == '.jpg')
        ? ext
        : '.jpg';
    final fileName = '${DateTime.now().millisecondsSinceEpoch}$safeExt';
    final outPath = path.join(productsDir.path, fileName);

    final sourceFile = File(pickedFile.path);
    await sourceFile.copy(outPath);
    return outPath;
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      if (source == ImageSource.camera) {
        final status = await Permission.camera.request();
        if (!status.isGranted) {
          if (!mounted) return;
          if (status.isPermanentlyDenied) {
            SnackBarUtils.showWarning(
              context,
              'Izin kamera ditolak permanen. Aktifkan di Pengaturan Aplikasi.',
            );
            await openAppSettings();
          } else {
            SnackBarUtils.showWarning(
              context,
              'Izin kamera diperlukan untuk mengambil foto',
            );
          }
          return;
        }
      }

      // Native hardware-accelerated resize oleh Android/iOS (jauh lebih cepat & aman dari ANR/OOM)
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1080,
        maxHeight: 1080,
        imageQuality: 80,
      );

      if (image != null) {
        final savedPath = await _persistPickedImage(image);
        if (!mounted) return;
        setState(() {
          _imagePath = savedPath;
        });
      }
    } catch (e) {
      if (!mounted) return;
      SnackBarUtils.showError(context, 'Gagal memproses gambar: $e');
    }
  }

  void _removeImage() {
    setState(() {
      _imagePath = null;
    });
  }

  void _onNameChanged() {
    if (!mounted) return;
    setState(() {});
  }

  void _onCodeChanged() {
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _openCodeScanner() async {
    final granted = await Permission.camera.request();
    if (!granted.isGranted) {
      if (!mounted) return;
      SnackBarUtils.showWarning(
        context,
        'Izin kamera diperlukan untuk scan kode',
      );
      return;
    }

    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.black,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.65,
          child: Stack(
            children: [
              Positioned.fill(
                child: BarcodeScannerView(
                  onDetect: (code) {
                    _codeController.text = code;
                    Navigator.of(ctx).pop();
                  },
                ),
              ),
              Positioned(
                right: 8,
                top: 8,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _saveProduct() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final name = _nameController.text.trim();
      // Parse harga dengan menghilangkan format titik ribuan secara aman
      final priceText = _priceController.text
          .replaceAll('.', '')
          .replaceAll(',', '')
          .trim();
      final price = double.tryParse(priceText);
      final stock = int.tryParse(_stockController.text.trim());
      if (price == null || price < 0) {
        throw Exception('Harga produk tidak valid');
      }
      if (stock == null || stock < 0) {
        throw Exception('Stok produk tidak valid');
      }
      final discount = (double.tryParse(_discountController.text.trim()) ?? 0)
          .clamp(0.0, 100.0)
          .toDouble();
      final code = _codeController.text.trim();

      String? validCategoryId;
      String? categoryName;
      if (_selectedCategoryId != null) {
        for (final c in _categories) {
          if (c.id == _selectedCategoryId) {
            validCategoryId = c.id;
            categoryName = c.name;
            break;
          }
        }
      }

      if (widget.product == null) {
        // Create new product via InventoryProvider agar seluruh layar tersinkron
        await context.read<InventoryProvider>().createProduct(
          name: name,
          code: code.isEmpty ? null : code,
          categoryId: validCategoryId,
          categoryName: categoryName,
          price: price,
          stock: stock,
          discount: discount,
          imagePath: _imagePath,
        );
      } else {
        // Update existing product dengan dukungan penghapusan foto, kode, & kategori secara eksplisit
        final updatedProduct = widget.product!.copyWith(
          name: name,
          code: code.isEmpty ? null : code,
          clearCode: code.isEmpty,
          categoryId: validCategoryId,
          categoryName: categoryName,
          clearCategory: validCategoryId == null,
          price: price,
          stock: stock,
          discount: discount,
          imagePath: _imagePath,
          clearImagePath: _imagePath == null,
        );
        await context.read<InventoryProvider>().updateProduct(updatedProduct);
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      SnackBarUtils.showError(
        context,
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _showAddCategoryDialog() async {
    final result = await TextInputDialog.show(
      context,
      title: 'Tambah Kategori',
      labelText: 'Nama Kategori',
      hintText: 'Contoh: Makanan',
      confirmText: 'Tambah',
    );

    if (result == null || result.trim().isEmpty || !mounted) return;

    try {
      final newCategory = await context
          .read<InventoryProvider>()
          .createCategory(result.trim());
      await _loadCategories();

      if (!mounted) return;
      setState(() {
        _selectedCategoryId = newCategory.id;
      });

      SnackBarUtils.showSuccess(context, 'Kategori berhasil ditambahkan');
    } catch (e) {
      if (!mounted) return;
      SnackBarUtils.showError(
        context,
        e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                    // Header with back button
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back),
                          onPressed: () => Navigator.pop(context),
                          tooltip: 'Kembali',
                        ),
                        const SizedBox(width: 8),
                        Text(
                          widget.product == null
                              ? 'Tambah Produk'
                              : 'Edit Produk',
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Foto Produk (rasio 3:2, cacheWidth hemat RAM, seragam Dark & Light Mode)
                    Center(
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          GestureDetector(
                            onTap: _showImageSourceDialog,
                            child: Container(
                              width: 240,
                              height: 160,
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.surface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Theme.of(context).colorScheme.outline,
                                ),
                              ),
                              child: _imagePath != null
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(11),
                                      child: Image.file(
                                        File(_imagePath!),
                                        width: 240,
                                        height: 160,
                                        cacheWidth: 480,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => Center(
                                          child: Text(
                                            'Gagal memuat gambar',
                                            style: TextStyle(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                      ),
                                    )
                                  : Center(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.add_photo_alternate_outlined,
                                            size: 36,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            'Ketuk untuk pilih foto produk',
                                            style: TextStyle(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                            ),
                          ),
                          // Tombol hapus gambar (touch target 44x44dp)
                          if (_imagePath != null)
                            Positioned(
                              top: -12,
                              right: -12,
                              child: Material(
                                color: const Color(0xFFC62828),
                                shape: const CircleBorder(),
                                child: IconButton(
                                  onPressed: _removeImage,
                                  tooltip: 'Hapus gambar',
                                  constraints: const BoxConstraints(
                                    minWidth: 40,
                                    minHeight: 40,
                                  ),
                                  icon: const Icon(
                                    Icons.close,
                                    size: 18,
                                    color: Color(0xFFFFFFFF),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Nama Produk (tanpa prefixIcon dekoratif)
                    TextFormField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: 'Nama Produk *',
                        hintText: 'Contoh: Nasi Goreng',
                        suffixIcon: _nameController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                tooltip: 'Bersihkan',
                                onPressed: () {
                                  _nameController.clear();
                                  setState(() {});
                                },
                              )
                            : null,
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Nama produk harus diisi';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // Kode Barang (Opsional) + Tombol Scan
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _codeController,
                            decoration: InputDecoration(
                              labelText: 'Kode Barang (opsional)',
                              hintText: 'Input manual atau scan',
                              suffixIcon: _codeController.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear),
                                      tooltip: 'Bersihkan',
                                      onPressed: () {
                                        _codeController.clear();
                                        setState(() {});
                                      },
                                    )
                                  : null,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.qr_code_scanner_rounded),
                          tooltip: 'Scan Barcode/QR',
                          onPressed: _openCodeScanner,
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Kategori (nilai tervalidasi agar bebas AssertionError & otomatis terpilih saat kategori baru dibuat)
                    _isLoadingCategories
                        ? const LinearProgressIndicator()
                        : Builder(
                            builder: (context) {
                              final hasMatch = _selectedCategoryId != null &&
                                  _categories.any(
                                    (c) => c.id == _selectedCategoryId,
                                  );
                              final effectiveCategoryId =
                                  hasMatch ? _selectedCategoryId : null;

                              return Row(
                                children: [
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      key: ValueKey(
                                        'cat-${_categories.length}-$effectiveCategoryId',
                                      ),
                                      initialValue: effectiveCategoryId,
                                      decoration: const InputDecoration(
                                        labelText: 'Kategori',
                                      ),
                                      items: _categories.map((category) {
                                        return DropdownMenuItem(
                                          value: category.id,
                                          child: Text(category.name),
                                        );
                                      }).toList(),
                                      onChanged: (value) {
                                        setState(() {
                                          _selectedCategoryId = value;
                                        });
                                      },
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle_outline),
                                    onPressed: _showAddCategoryDialog,
                                    tooltip: 'Tambah Kategori',
                                  ),
                                ],
                              );
                            },
                          ),

                    const SizedBox(height: 16),

                    // Harga dengan format Rupiah
                    TextFormField(
                      controller: _priceController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        _RupiahInputFormatter(),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Harga *',
                        hintText: '0',
                        prefixText: 'Rp ',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Harga harus diisi';
                        }
                        final cleanValue = value
                            .replaceAll('.', '')
                            .replaceAll(',', '');
                        if (double.tryParse(cleanValue) == null) {
                          return 'Harga tidak valid';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // Stok
                    TextFormField(
                      controller: _stockController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Stok *',
                        hintText: '0',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Stok harus diisi';
                        }
                        if (int.tryParse(value) == null) {
                          return 'Stok tidak valid';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // Diskon
                    TextFormField(
                      controller: _discountController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Diskon',
                        hintText: '0',
                        suffixText: '%',
                        helperText: 'Opsional (0-100)',
                      ),
                      validator: (value) {
                        if (value != null && value.isNotEmpty) {
                          final discount = double.tryParse(value);
                          if (discount == null ||
                              discount < 0 ||
                              discount > 100) {
                            return 'Diskon harus antara 0-100';
                          }
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 32),

                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _saveProduct,
                        child: Text(
                          widget.product == null
                              ? 'Tambah Produk'
                              : 'Simpan Perubahan',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
                ),
              ),
      ),
    );
  }
}

/// Input formatter untuk mata uang Rupiah
/// Menambahkan titik sebagai pemisah ribuan
class _RupiahInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Jika kosong, kembalikan kosong
    if (newValue.text.isEmpty) {
      return newValue;
    }

    // Hapus semua karakter non-digit
    final digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');

    if (digitsOnly.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    // Parse ke integer
    final number = int.tryParse(digitsOnly) ?? 0;

    // Format dengan pemisah ribuan
    final formatted = _formatWithThousandSeparator(number);

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  /// Format angka dengan pemisah ribuan (titik)
  String _formatWithThousandSeparator(int number) {
    final numberStr = number.toString();
    final buffer = StringBuffer();
    int count = 0;

    for (int i = numberStr.length - 1; i >= 0; i--) {
      if (count > 0 && count % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(numberStr[i]);
      count++;
    }

    return buffer.toString().split('').reversed.join();
  }
}
