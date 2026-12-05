import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../../../core/models/category.dart';
import '../../../core/models/product.dart';
import '../../../core/providers/dashboard_provider.dart';
import '../../../core/providers/inventory_provider.dart';
import '../../../core/providers/report_provider.dart';
import '../../../core/utils/responsive_helper.dart';
import '../../../core/utils/snackbar_utils.dart';
import '../../../core/widgets/barcode_scanner_view.dart';
import '../models/cart_item.dart';
import 'payment_screen.dart';

/// Cashier Screen - Layar POS adaptif penuh:
/// - HP (< 720dp): Grid/List produk + keranjang DraggableScrollableSheet (tanpa sliding_up_panel)
/// - Tablet 7"-12" (>= 720dp): Split-Pane permanen (Katalog kiri + Keranjang & Checkout kanan)
class CashierScreen extends StatefulWidget {
  const CashierScreen({super.key});

  @override
  State<CashierScreen> createState() => _CashierScreenState();
}

class _CashierScreenState extends State<CashierScreen>
    with
        AutomaticKeepAliveClientMixin,
        SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final List<CartItem> _cartItems = [];
  final NumberFormat _currency = NumberFormat('#,###', 'id_ID');

  String _searchQuery = '';
  String? _selectedCategoryId;
  bool _isGridView = true;
  bool _scanMode = false;

  late AnimationController _badgeAnimationController;
  late Animation<double> _badgeAnimation;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _badgeAnimationController = AnimationController(
      duration: const Duration(milliseconds: 360),
      vsync: this,
    );
    _badgeAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.25), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 1.25, end: 0.92), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 0.92, end: 1.0), weight: 1),
    ]).animate(
      CurvedAnimation(
        parent: _badgeAnimationController,
        curve: Curves.easeInOut,
      ),
    );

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
    _searchController.dispose();
    _badgeAnimationController.dispose();
    super.dispose();
  }

  double get _cartTotal =>
      _cartItems.fold<double>(0, (sum, item) => sum + item.totalPrice);

  int get _cartItemCount =>
      _cartItems.fold<int>(0, (sum, item) => sum + item.quantity);

  Future<void> _toggleScanMode(bool enable) async {
    if (enable) {
      final status = await Permission.camera.request();
      if (!status.isGranted) {
        if (!mounted) return;
        if (status.isPermanentlyDenied) {
          await _showCameraPermissionDialog();
        } else {
          SnackBarUtils.showWarning(
            context,
            'Izin kamera diperlukan untuk memindai barcode/QR',
          );
        }
        return;
      }
    }
    if (!mounted) return;
    setState(() => _scanMode = enable);
  }

  Future<void> _showCameraPermissionDialog() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Izin Kamera Diperlukan'),
        content: const Text(
          'Akses kamera ditolak secara permanen. Buka Pengaturan Aplikasi untuk mengaktifkan izin kamera.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              openAppSettings();
            },
            child: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );
  }

  Future<void> _onCodeDetected(String code) async {
    final inventory = context.read<InventoryProvider>();
    final product = await inventory.findByCode(code);
    if (!mounted) return;
    if (product == null) {
      SnackBarUtils.showWarning(
        context,
        'Produk dengan kode "$code" tidak ditemukan',
      );
      return;
    }
    _addToCart(product);
  }

  void _addToCart(Product product) {
    if (product.stock <= 0) {
      SnackBarUtils.showWarning(context, 'Stok produk "${product.name}" habis');
      return;
    }

    bool added = false;
    setState(() {
      final idx = _cartItems.indexWhere((i) => i.product.id == product.id);
      if (idx >= 0) {
        final currentQty = _cartItems[idx].quantity;
        if (currentQty < product.stock) {
          _cartItems[idx] = _cartItems[idx].copyWith(
            product: product,
            quantity: currentQty + 1,
          );
          added = true;
        } else {
          SnackBarUtils.showWarning(context, 'Stok tidak mencukupi');
        }
      } else {
        _cartItems.add(CartItem(product: product, quantity: 1));
        added = true;
      }
    });

    if (added && !MediaQuery.disableAnimationsOf(context)) {
      _badgeAnimationController.forward(from: 0);
    }
  }

  void _updateCartQuantity(int index, int delta) {
    final item = _cartItems[index];
    final nextQty = item.quantity + delta;
    if (nextQty <= 0) {
      setState(() => _cartItems.removeAt(index));
      return;
    }
    if (nextQty > item.product.stock) {
      SnackBarUtils.showWarning(context, 'Stok tidak mencukupi');
      return;
    }
    setState(() {
      _cartItems[index] = item.copyWith(quantity: nextQty);
    });
  }

  void _clearCart() {
    setState(() => _cartItems.clear());
  }

  Future<void> _proceedToPayment() async {
    if (_cartItems.isEmpty) return;

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PaymentScreen(cartItems: List.of(_cartItems)),
      ),
    );

    if (result == true && mounted) {
      _clearCart();
      // Sinkronkan seluruh provider domain setelah transaksi selesai
      context.read<InventoryProvider>().loadAll(silent: true);
      context.read<DashboardProvider>().loadDashboardData(silent: true);
      context.read<ReportProvider>().loadReport(silent: true);
    }
  }

  List<Product> _filterProducts(List<Product> allProducts) {
    final q = _searchQuery.trim().toLowerCase();
    return allProducts.where((p) {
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

    return Scaffold(
      body: SafeArea(
        child: Consumer<InventoryProvider>(
          builder: (context, inventory, _) {
            final filteredProducts = _filterProducts(inventory.products);

            return LayoutBuilder(
              builder: (context, constraints) {
                final useSplitPane =
                    ResponsiveHelper.useCashierSplitPane(constraints.maxWidth);

                if (useSplitPane) {
                  final cartWidth = ResponsiveHelper.cashierCartPaneWidth(
                    constraints.maxWidth,
                  );
                  return Row(
                    children: [
                      Expanded(
                        child: _buildCatalogArea(
                          context: context,
                          inventory: inventory,
                          filteredProducts: filteredProducts,
                          availableWidth: constraints.maxWidth - cartWidth - 1,
                          bottomPadding: 24,
                        ),
                      ),
                      const VerticalDivider(width: 1, thickness: 1),
                      SizedBox(
                        width: cartWidth,
                        child: _buildCartPanelContent(
                          context: context,
                          isPermanentPane: true,
                        ),
                      ),
                    ],
                  );
                }

                // Mode HP (< 720dp): Katalog + Sticky Bottom Cart Bar (100% bebas bottom overflow)
                // Ketuk bar keranjang untuk membuka Modal Bottom Sheet detail keranjang yang luas
                return Column(
                  children: [
                    Expanded(
                      child: _buildCatalogArea(
                        context: context,
                        inventory: inventory,
                        filteredProducts: filteredProducts,
                        availableWidth: constraints.maxWidth,
                        bottomPadding: 16,
                      ),
                    ),
                    if (_cartItems.isNotEmpty)
                      _buildMobileCartBar(context),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildCatalogArea({
    required BuildContext context,
    required InventoryProvider inventory,
    required List<Product> filteredProducts,
    required double availableWidth,
    required double bottomPadding,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hPad = ResponsiveHelper.horizontalPadding(availableWidth);

    return Column(
      children: [
        // Header & Toggle Mode Manual / Scan
        Padding(
          padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Kasir',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment<bool>(
                    value: false,
                    icon: Icon(Icons.touch_app_outlined, size: 18),
                    label: Text('Manual'),
                  ),
                  ButtonSegment<bool>(
                    value: true,
                    icon: Icon(Icons.qr_code_scanner, size: 18),
                    label: Text('Scan'),
                  ),
                ],
                selected: {_scanMode},
                showSelectedIcon: false,
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.padded,
                ),
                onSelectionChanged: (values) {
                  _toggleScanMode(values.first);
                },
              ),
            ],
          ),
        ),

        if (_scanMode)
          Expanded(
            child: Padding(
              padding: EdgeInsets.fromLTRB(hPad, 4, hPad, bottomPadding),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  children: [
                    BarcodeScannerView(onDetect: _onCodeDetected),
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Arahkan kamera ke barcode atau QR produk untuk menambahkan ke keranjang',
                          style: TextStyle(color: Colors.white, fontSize: 13),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else ...[
          // Bar pencarian (mencari nama DAN kode barcode) + toggle Grid/List
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Cari nama atau kode barcode...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              tooltip: 'Hapus pencarian',
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                    ),
                    onChanged: (value) => setState(() => _searchQuery = value),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  icon: Icon(
                    _isGridView ? Icons.view_list_rounded : Icons.grid_view_rounded,
                  ),
                  tooltip: _isGridView ? 'Tampilan Daftar' : 'Tampilan Grid',
                  onPressed: () => setState(() => _isGridView = !_isGridView),
                ),
              ],
            ),
          ),

          // Filter kategori produk di layar Kasir
          if (inventory.categories.isNotEmpty)
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: hPad),
                children: [
                  _buildCategoryChip(
                    label: 'Semua',
                    isSelected: _selectedCategoryId == null,
                    onTap: () => setState(() => _selectedCategoryId = null),
                  ),
                  ...inventory.categories.map(
                    (Category cat) => _buildCategoryChip(
                      label: cat.name,
                      isSelected: _selectedCategoryId == cat.id,
                      onTap: () => setState(() => _selectedCategoryId = cat.id),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 6),

          // Daftar / Grid produk
          Expanded(
            child: inventory.isLoading && !inventory.hasLoaded
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: () => inventory.loadAll(),
                    child: filteredProducts.isEmpty
                        ? LayoutBuilder(
                            builder: (context, emptyConstraints) =>
                                SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: emptyConstraints.maxHeight,
                                ),
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(24),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.inventory_2_outlined,
                                          size: 56,
                                          color: colorScheme.onSurfaceVariant
                                              .withValues(alpha: 0.5),
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          _searchQuery.isNotEmpty ||
                                                  _selectedCategoryId != null
                                              ? 'Produk tidak ditemukan'
                                              : 'Belum ada produk tersedia',
                                          style: TextStyle(
                                            fontSize: 16,
                                            color: colorScheme.onSurfaceVariant,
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
                            ? _buildProductGrid(
                                products: filteredProducts,
                                availableWidth: availableWidth,
                                hPad: hPad,
                                bottomPadding: bottomPadding,
                              )
                            : _buildProductList(
                                products: filteredProducts,
                                availableWidth: availableWidth,
                                hPad: hPad,
                                bottomPadding: bottomPadding,
                              ),
                  ),
          ),
        ],
      ],
    );
  }

  Widget _buildCategoryChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        showCheckmark: false,
        onSelected: (_) => onTap(),
      ),
    );
  }

  Widget _buildProductGrid({
    required List<Product> products,
    required double availableWidth,
    required double hPad,
    required double bottomPadding,
  }) {
    final columns = ResponsiveHelper.productGridColumns(availableWidth);

    return GridView.builder(
      padding: EdgeInsets.fromLTRB(hPad, 8, hPad, bottomPadding),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: availableWidth < 360 ? 228 : 242,
      ),
      itemCount: products.length,
      itemBuilder: (context, index) => _buildProductGridCard(products[index]),
    );
  }

  Widget _buildProductGridCard(Product product) {
    final colorScheme = Theme.of(context).colorScheme;
    final inCart = _cartItems
        .where((i) => i.product.id == product.id)
        .fold<int>(0, (s, i) => s + i.quantity);
    final isOutOfStock = product.stock <= 0;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isOutOfStock ? null : () => _addToCart(product),
        child: Opacity(
          opacity: isOutOfStock ? 0.55 : 1.0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Gambar produk tanpa File.existsSync() sinkron dan dengan cacheWidth hemat RAM
              Expanded(
                flex: 5,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _ProductThumbImage(imagePath: product.imagePath),
                    if (product.discount > 0)
                      Positioned(
                        top: 6,
                        left: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.red.shade600,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '-${product.discount.toStringAsFixed(0)}%',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    if (inCart > 0)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.primary,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '$inCart',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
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
                          height: 1.2,
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (product.discount > 0)
                            Text(
                              'Rp ${_currency.format(product.price)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                decoration: TextDecoration.lineThrough,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  'Rp ${_currency.format(product.finalPrice)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.primary,
                                  ),
                                ),
                              ),
                              Text(
                                'Stok ${product.stock}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: product.stock <= 10
                                      ? Colors.orange.shade700
                                      : colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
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
      ),
    );
  }

  Widget _buildProductList({
    required List<Product> products,
    required double availableWidth,
    required double hPad,
    required double bottomPadding,
  }) {
    final imageWidth = ResponsiveHelper.listItemImageWidth(availableWidth);
    final colorScheme = Theme.of(context).colorScheme;

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(hPad, 8, hPad, bottomPadding),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        final isOutOfStock = product.stock <= 0;
        final inCart = _cartItems
            .where((i) => i.product.id == product.id)
            .fold<int>(0, (s, i) => s + i.quantity);

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: isOutOfStock ? null : () => _addToCart(product),
            child: Opacity(
              opacity: isOutOfStock ? 0.55 : 1.0,
              child: SizedBox(
                height: 98,
                child: Row(
                  children: [
                    SizedBox(
                      width: imageWidth,
                      height: 98,
                      child: _ProductThumbImage(imagePath: product.imagePath),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    product.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (inCart > 0)
                                  Container(
                                    margin: const EdgeInsets.only(left: 6),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colorScheme.primary,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '$inCart',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (product.discount > 0)
                                        Text(
                                          'Rp ${_currency.format(product.price)} (-${product.discount.toStringAsFixed(0)}%)',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11,
                                            decoration:
                                                TextDecoration.lineThrough,
                                            color: colorScheme.onSurfaceVariant,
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
                                Text(
                                  'Stok: ${product.stock}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: product.stock <= 10
                                        ? Colors.orange.shade700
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
            ),
          ),
        );
      },
    );
  }

  /// Bar keranjang ringkas untuk layar HP (< 720dp) yang selalu muat tanpa bottom overflow.
  /// Ketuk area ringkasan untuk membuka Modal Bottom Sheet detail keranjang, atau ketuk Bayar langsung.
  Widget _buildMobileCartBar(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      elevation: 8,
      color: theme.cardColor,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: colorScheme.outlineVariant, width: 1),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: _showMobileCartSheet,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      ScaleTransition(
                        scale: _badgeAnimation,
                        child: Badge(
                          isLabelVisible: _cartItemCount > 0,
                          label: Text('$_cartItemCount'),
                          child: Icon(
                            Icons.shopping_cart_outlined,
                            color: colorScheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$_cartItemCount item • Lihat Keranjang',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              'Rp ${_currency.format(_cartTotal)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.keyboard_arrow_up_rounded,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: _proceedToPayment,
              style: FilledButton.styleFrom(
                minimumSize: const Size(88, 46),
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              child: const Text(
                'Bayar',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Modal Bottom Sheet detail keranjang untuk HP dengan ruang penuh & sinkron real-time
  Future<void> _showMobileCartSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            final maxHeight = MediaQuery.of(sheetCtx).size.height * 0.78;
            return ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: maxHeight,
                minHeight: maxHeight * 0.45,
              ),
              child: _buildCartPanelContent(
                context: sheetCtx,
                isPermanentPane: false,
                onQuantityChanged: (index, delta) {
                  _updateCartQuantity(index, delta);
                  if (_cartItems.isEmpty) {
                    if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                  } else {
                    setSheetState(() {});
                  }
                },
                onClear: () {
                  _clearCart();
                  if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                },
                onCheckout: () {
                  if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                  _proceedToPayment();
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCartPanelContent({
    required BuildContext context,
    required bool isPermanentPane,
    ScrollController? scrollController,
    void Function(int index, int delta)? onQuantityChanged,
    VoidCallback? onClear,
    VoidCallback? onCheckout,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final handleQty = onQuantityChanged ?? _updateCartQuantity;
    final handleClear = onClear ?? _clearCart;
    final handleCheckout = onCheckout ?? _proceedToPayment;

    return Column(
      children: [
        if (!isPermanentPane) ...[
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: colorScheme.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
          child: Row(
            children: [
              ScaleTransition(
                scale: _badgeAnimation,
                child: Badge(
                  isLabelVisible: _cartItemCount > 0,
                  label: Text('$_cartItemCount'),
                  child: Icon(
                    Icons.shopping_cart_outlined,
                    color: colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Keranjang',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Rp ${_currency.format(_cartTotal)}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              if (_cartItems.isNotEmpty)
                IconButton(
                  icon: Icon(Icons.delete_outline, color: colorScheme.error),
                  tooltip: 'Kosongkan Keranjang',
                  onPressed: handleClear,
                ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: _cartItems.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.shopping_bag_outlined,
                          size: 48,
                          color: colorScheme.onSurfaceVariant
                              .withValues(alpha: 0.45),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Keranjang masih kosong.\nKetuk produk di sebelah kiri untuk menambahkan.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  itemCount: _cartItems.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = _cartItems[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.product.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Rp ${_currency.format(item.product.finalPrice)} x ${item.quantity} = Rp ${_currency.format(item.totalPrice)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline),
                                tooltip: 'Kurangi jumlah',
                                onPressed: () => handleQty(index, -1),
                              ),
                              Text(
                                '${item.quantity}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.add_circle_outline),
                                tooltip: 'Tambah jumlah',
                                onPressed: () => handleQty(index, 1),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(14),
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton.icon(
              onPressed: _cartItems.isEmpty ? null : handleCheckout,
              icon: const Icon(Icons.payments_outlined),
              label: Text(
                _cartItems.isEmpty
                    ? 'Bayar'
                    : 'Bayar • Rp ${_currency.format(_cartTotal)}',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Thumbnail produk bebas File.existsSync() dengan cacheWidth untuk scroll 60/120fps
class _ProductThumbImage extends StatelessWidget {
  final String? imagePath;

  const _ProductThumbImage({required this.imagePath});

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
