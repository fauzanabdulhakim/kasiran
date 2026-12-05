import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/models/category.dart';
import '../../../core/models/product.dart';
import '../../../core/providers/dashboard_provider.dart';
import '../../../core/providers/inventory_provider.dart';
import '../../../core/utils/responsive_helper.dart';
import '../../../core/utils/snackbar_utils.dart';
import '../../../core/widgets/text_input_dialog.dart';
import 'add_edit_product_screen.dart';

/// Products Screen - Manajemen katalog produk & kategori berbasis InventoryProvider
/// Responsif penuh dari HP kecil (<360dp) hingga Tablet 7"-12"
class ProductsScreen extends StatefulWidget {
  final bool showBackButton;

  const ProductsScreen({super.key, this.showBackButton = false});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final NumberFormat _currency = NumberFormat('#,###', 'id_ID');

  String _searchQuery = '';
  String? _selectedCategoryId;
  bool _isGridView = false;
  bool _showFab = true;
  double _lastScrollOffset = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final inventory = context.read<InventoryProvider>();
        if (!inventory.hasLoaded) {
          inventory.loadAll();
        }
      }
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final currentOffset = _scrollController.offset;
    if ((currentOffset - _lastScrollOffset).abs() <= 10) return;

    if (currentOffset > _lastScrollOffset && _showFab && currentOffset > 50) {
      setState(() => _showFab = false);
    } else if (currentOffset < _lastScrollOffset && !_showFab) {
      setState(() => _showFab = true);
    }
    _lastScrollOffset = currentOffset;
  }

  Future<void> _navigateToAddEdit({Product? product}) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddEditProductScreen(product: product),
      ),
    );
    if (result == true && mounted) {
      context.read<InventoryProvider>().loadAll(silent: true);
      context.read<DashboardProvider>().loadDashboardData(silent: true);
    }
  }

  Future<void> _deleteProduct(Product product) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Produk'),
        content: Text('Yakin ingin menghapus "${product.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      try {
        await context.read<InventoryProvider>().deleteProduct(product.id);
        if (mounted) {
          context.read<DashboardProvider>().loadDashboardData(silent: true);
          SnackBarUtils.showSuccess(context, 'Produk berhasil dihapus');
        }
      } catch (e) {
        if (mounted) {
          SnackBarUtils.showError(context, 'Gagal menghapus produk: $e');
        }
      }
    }
  }

  Future<void> _showCategoryOptions(Category category) async {
    await showModalBottomSheet<void>(
      context: context,
      constraints: const BoxConstraints(maxWidth: 520),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text('Ubah Nama "${category.name}"'),
              onTap: () {
                Navigator.pop(ctx);
                _editCategory(category);
              },
            ),
            ListTile(
              leading: Icon(
                Icons.delete_outline,
                color: Theme.of(ctx).colorScheme.error,
              ),
              title: Text(
                'Hapus Kategori "${category.name}"',
                style: TextStyle(color: Theme.of(ctx).colorScheme.error),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _deleteCategory(category);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _editCategory(Category category) async {
    final newName = await TextInputDialog.show(
      context,
      title: 'Edit Kategori',
      labelText: 'Nama Kategori',
      initialValue: category.name,
      confirmText: 'Simpan',
    );

    if (newName == null || newName.isEmpty || newName == category.name || !mounted) {
      return;
    }

    try {
      await context
          .read<InventoryProvider>()
          .updateCategory(category.copyWith(name: newName));
      if (mounted) {
        SnackBarUtils.showSuccess(context, 'Kategori berhasil diperbarui');
      }
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(
          context,
          e.toString().replaceFirst('Exception: ', ''),
        );
      }
    }
  }

  Future<void> _deleteCategory(Category category) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Kategori'),
        content: Text(
          'Hapus kategori "${category.name}"? Produk dalam kategori ini tetap tersimpan tanpa kategori.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      try {
        await context.read<InventoryProvider>().deleteCategory(category.id);
        if (_selectedCategoryId == category.id && mounted) {
          setState(() => _selectedCategoryId = null);
        }
        if (mounted) {
          SnackBarUtils.showSuccess(context, 'Kategori berhasil dihapus');
        }
      } catch (e) {
        if (mounted) {
          SnackBarUtils.showError(context, 'Gagal menghapus kategori: $e');
        }
      }
    }
  }

  List<Product> _filterProducts(List<Product> all) {
    final q = _searchQuery.trim().toLowerCase();
    return all.where((p) {
      final matchesCategory =
          _selectedCategoryId == null || p.categoryId == _selectedCategoryId;
      if (!matchesCategory) return false;
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q) ||
          (p.code ?? '').toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Consumer<InventoryProvider>(
          builder: (context, inventory, _) {
            final filteredProducts = _filterProducts(inventory.products);

            return LayoutBuilder(
              builder: (context, constraints) {
                final hPad =
                    ResponsiveHelper.horizontalPadding(constraints.maxWidth);

                return Column(
                  children: [
                    // Header konsisten bernama "Produk" (bebas double header)
                    Padding(
                      padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 8),
                      child: Row(
                        children: [
                          if (widget.showBackButton) ...[
                            IconButton(
                              icon: const Icon(Icons.arrow_back),
                              onPressed: () => Navigator.pop(context),
                              tooltip: 'Kembali',
                            ),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: Text(
                              'Produk',
                              style: theme.textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton.filledTonal(
                            icon: Icon(
                              _isGridView
                                  ? Icons.view_list_rounded
                                  : Icons.grid_view_rounded,
                            ),
                            tooltip:
                                _isGridView ? 'Tampilan Daftar' : 'Tampilan Grid',
                            onPressed: () =>
                                setState(() => _isGridView = !_isGridView),
                          ),
                        ],
                      ),
                    ),

                    // Search Bar (nama & kode barang)
                    Padding(
                      padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 8),
                      child: TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Cari nama produk atau kode barcode...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                )
                              : null,
                        ),
                        onChanged: (v) => setState(() => _searchQuery = v),
                      ),
                    ),

                    // Daftar kategori horizontal hanya tampil jika sudah ada data produk
                    if (inventory.products.isNotEmpty) ...[
                      SizedBox(
                        height: 44,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: EdgeInsets.symmetric(horizontal: hPad),
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: const Text('Semua'),
                                selected: _selectedCategoryId == null,
                                showCheckmark: false,
                                onSelected: (_) =>
                                    setState(() => _selectedCategoryId = null),
                              ),
                            ),
                            ...inventory.categories.map(
                              (cat) => Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: GestureDetector(
                                  onLongPress: () => _showCategoryOptions(cat),
                                  child: ChoiceChip(
                                    label: Text(cat.name),
                                    selected: _selectedCategoryId == cat.id,
                                    showCheckmark: false,
                                    onSelected: (_) => setState(
                                      () => _selectedCategoryId = cat.id,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],

                    // Katalog Produk
                    Expanded(
                      child: inventory.isLoading && !inventory.hasLoaded
                          ? const Center(child: CircularProgressIndicator())
                          : RefreshIndicator(
                              onRefresh: () => inventory.loadAll(),
                              child: filteredProducts.isEmpty
                                  ? LayoutBuilder(
                                      builder: (context, emptyBox) =>
                                          SingleChildScrollView(
                                        physics:
                                            const AlwaysScrollableScrollPhysics(),
                                        child: ConstrainedBox(
                                          constraints: BoxConstraints(
                                            minHeight: emptyBox.maxHeight,
                                          ),
                                          child: Center(
                                            child: Padding(
                                              padding: const EdgeInsets.all(24),
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.inventory_2_outlined,
                                                    size: 58,
                                                    color: colorScheme
                                                        .onSurfaceVariant
                                                        .withValues(alpha: 0.45),
                                                  ),
                                                  const SizedBox(height: 12),
                                                  Text(
                                                    _searchQuery.isNotEmpty ||
                                                            _selectedCategoryId !=
                                                                null
                                                        ? 'Produk tidak ditemukan'
                                                        : 'Belum ada produk. Tekan + untuk menambah.',
                                                    style: TextStyle(
                                                      fontSize: 15,
                                                      color: colorScheme
                                                          .onSurfaceVariant,
                                                    ),
                                                    textAlign: TextAlign.center,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    )
                                  : _isGridView
                                      ? _buildGrid(
                                          products: filteredProducts,
                                          width: constraints.maxWidth,
                                          hPad: hPad,
                                        )
                                      : _buildList(
                                          products: filteredProducts,
                                          width: constraints.maxWidth,
                                          hPad: hPad,
                                        ),
                            ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: IgnorePointer(
        ignoring: !_showFab,
        child: AnimatedSlide(
          duration: const Duration(milliseconds: 240),
          offset: _showFab ? Offset.zero : const Offset(0, 2),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 240),
            opacity: _showFab ? 1 : 0,
            child: FloatingActionButton.extended(
              onPressed: () => _navigateToAddEdit(),
              icon: const Icon(Icons.add),
              label: const Text('Produk'),
            ),
          ),
        ),
      ),
    );
  }

  String _formatDiscount(double discount) {
    return discount == discount.roundToDouble()
        ? discount.toStringAsFixed(0)
        : discount.toStringAsFixed(1);
  }

  Widget _buildDiscountBadge(double discount) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFC62828),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '-${_formatDiscount(discount)}%',
        style: const TextStyle(
          color: Color(0xFFFFFFFF),
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildGrid({
    required List<Product> products,
    required double width,
    required double hPad,
  }) {
    final columns = ResponsiveHelper.productGridColumns(width);
    final colorScheme = Theme.of(context).colorScheme;

    return GridView.builder(
      controller: _scrollController,
      padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 92),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: width < 360 ? 260 : 276,
      ),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        final hasDiscount = product.discount > 0;
        return Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _navigateToAddEdit(product: product),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 5,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Hero(
                        tag: 'product-img-${product.id}',
                        child: _ProductImageBox(imagePath: product.imagePath),
                      ),
                      if (hasDiscount)
                        Positioned(
                          top: 6,
                          left: 6,
                          child: _buildDiscountBadge(product.discount),
                        ),
                      // Touch target tombol hapus memenuhi standar aksesibilitas 44x44dp
                      Positioned(
                        top: 2,
                        right: 2,
                        child: Material(
                          color: Colors.black45,
                          shape: const CircleBorder(),
                          child: IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.white,
                              size: 20,
                            ),
                            tooltip: 'Hapus Produk',
                            constraints: const BoxConstraints(
                              minWidth: 44,
                              minHeight: 44,
                            ),
                            onPressed: () => _deleteProduct(product),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          product.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (hasDiscount)
                                    Text(
                                      'Rp ${_currency.format(product.price)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: colorScheme.onSurfaceVariant,
                                        decoration: TextDecoration.lineThrough,
                                      ),
                                    ),
                                  Text(
                                    'Rp ${_currency.format(product.finalPrice)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Stok ${product.stock}',
                              style: TextStyle(
                                fontSize: 11,
                                color: product.stock <= 10
                                    ? const Color(0xFFD97706)
                                    : colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildList({
    required List<Product> products,
    required double width,
    required double hPad,
  }) {
    final imageWidth = ResponsiveHelper.listItemImageWidth(width);
    final colorScheme = Theme.of(context).colorScheme;

    return ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 92),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        final hasDiscount = product.discount > 0;
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _navigateToAddEdit(product: product),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 104),
              child: Row(
                children: [
                  SizedBox(
                    width: imageWidth,
                    height: 104,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Hero(
                          tag: 'product-img-${product.id}',
                          child: _ProductImageBox(imagePath: product.imagePath),
                        ),
                        if (hasDiscount)
                          Positioned(
                            top: 6,
                            left: 6,
                            child: _buildDiscountBadge(product.discount),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            product.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (product.categoryName != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              product.categoryName!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (hasDiscount)
                                      Text(
                                        'Rp ${_currency.format(product.price)}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: colorScheme.onSurfaceVariant,
                                          decoration:
                                              TextDecoration.lineThrough,
                                        ),
                                      ),
                                    Text(
                                      'Rp ${_currency.format(product.finalPrice)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: colorScheme.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Stok: ${product.stock}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: product.stock <= 10
                                      ? const Color(0xFFD97706)
                                      : colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.delete_outline, color: colorScheme.error),
                    tooltip: 'Hapus Produk',
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    onPressed: () => _deleteProduct(product),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ProductImageBox extends StatelessWidget {
  final String? imagePath;

  const _ProductImageBox({required this.imagePath});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final placeholderColor =
        isDark ? const Color(0xFF282D35) : Colors.grey.shade200;
    final iconColor = isDark ? Colors.grey.shade500 : Colors.grey.shade400;

    if (imagePath == null || imagePath!.isEmpty) {
      return Container(
        color: placeholderColor,
        child: Center(
          child: Icon(Icons.inventory_2_outlined, color: iconColor, size: 32),
        ),
      );
    }

    return Image.file(
      File(imagePath!),
      fit: BoxFit.cover,
      cacheWidth: 400,
      errorBuilder: (_, _, _) => Container(
        color: placeholderColor,
        child: Center(
          child: Icon(Icons.broken_image_outlined, color: iconColor, size: 32),
        ),
      ),
    );
  }
}
